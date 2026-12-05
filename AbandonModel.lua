-- Pure targeting rules for Abandon All (AD-05 section 3): which quests are
-- candidates, which of them are protected and why, and how they are titled and
-- grouped. No frames are created, and no quest is selected, requested, tracked
-- or abandoned here.

local _, core = ...

local Model = core.Model
local FM = core.FilterModel

local AM = {}
core.AbandonModel = AM

-- Every client access made here goes through this table. By default it reads the
-- WoW globals at call time; tests may replace it. Classification and the
-- snapshot use FM.api and Model.api.
AM.api = setmetatable({}, { __index = _G })

-- Context -----------------------------------------------------------------

-- A frozen copy of the filter state. Exclude Dungeons alone is manual mode.
function AM.Context(filters)
    local active = {}
    for _, key in ipairs(FM.KEYS) do
        if filters.active[key] then active[key] = true end
    end
    return {
        mode = filters:HasActive() and "filter" or "manual",
        active = active,
        filterMode = filters:Mode() == "and" and "and" or "or",
        exclude = filters.excludeDungeons == true,
        completedChecked = active.completed == true,
    }
end

-- "filter|or|completed,grey|1": equal exactly when the targeting inputs are.
function AM.Fingerprint(ctx)
    local keys = {}
    for key in pairs(ctx.active) do keys[#keys + 1] = key end
    table.sort(keys)
    return table.concat({
        ctx.mode,
        ctx.filterMode,
        table.concat(keys, ","),
        ctx.exclude and "1" or "0",
    }, "|")
end

-- Targeting ---------------------------------------------------------------

local function IsCandidate(quest, ctx)
    if ctx.mode == "filter" then
        return quest.valid
            and FM.MatchesCombined(quest, ctx.active, ctx.filterMode, ctx.exclude)
    end
    return quest.watched
end

-- Whether the data Exclude Dungeons depends on has arrived (BR-8).
local function Loaded(quest)
    local haveData = AM.api.HaveQuestData
    return quest.valid
        and (type(haveData) ~= "function" or haveData(quest.questID) == true)
end

-- The first protection that holds a classified candidate back, or nil.
local function Protection(quest, ctx)
    local questLog = AM.api.C_QuestLog
    local id = quest.questID
    if questLog.IsQuestDisabledForSession(id) then return "disabled" end
    if not questLog.CanAbandonQuest(id) then return "cannot" end
    if ctx.exclude and not Loaded(quest) then return "waiting" end
    -- Only reachable in manual mode: filter mode never matches an excluded quest.
    if ctx.exclude and quest.excluded then return "dungeon" end
    if quest.completed and not ctx.completedChecked then return "completed" end
    return nil
end

local function ByLogIndex(a, b)
    return a.questLogIndex < b.questLogIndex
end

-- The listed quests of a snapshot, session-disabled ones included, in log order.
local function ListedInLogOrder(snapshot)
    local quests = {}
    for _, list in ipairs({ snapshot.all, snapshot.disabled }) do
        for _, quest in ipairs(list) do quests[#quests + 1] = quest end
    end
    table.sort(quests, ByLogIndex)
    return quests
end

-- search may be nil. Classifies the quests of the snapshot; reads only.
function AM.Evaluate(snapshot, search, ctx, playerLevel)
    local result = {
        mode = ctx.mode,
        targets = {},
        leftOut = {},
        leftCounts = {},
        completedTargets = 0,
    }

    for _, quest in ipairs(ListedInLogOrder(snapshot)) do
        if not (search and search.active) or search:Matches(quest) then
            FM.Classify(quest, playerLevel)
            if IsCandidate(quest, ctx) then
                local reason = Protection(quest, ctx)
                if reason then
                    result.leftOut[#result.leftOut + 1] = { quest = quest, reason = reason }
                    result.leftCounts[reason] = (result.leftCounts[reason] or 0) + 1
                else
                    result.targets[#result.targets + 1] = quest
                    if quest.completed then
                        result.completedTargets = result.completedTargets + 1
                    end
                end
            end
        end
    end

    return result
end

-- nil if the quest is still a target under ctx, else "gone", "notTargeted" or a
-- protection key. Reads a fresh snapshot and ignores the search box.
function AM.Recheck(questID, ctx, playerLevel)
    if not AM.api.C_QuestLog.IsOnQuest(questID) then return "gone" end

    for _, quest in ipairs(ListedInLogOrder(Model:Build())) do
        if quest.questID == questID then
            FM.Classify(quest, playerLevel)
            if not IsCandidate(quest, ctx) then return "notTargeted" end
            return Protection(quest, ctx)
        end
    end
    return "notTargeted" -- still on the quest, but the log no longer lists it
end

-- Presentation ------------------------------------------------------------

-- "[26] Title"; the title alone while the level is not valid. A level the client
-- title already carries is not repeated.
function AM.DisplayTitle(quest)
    local title = (quest.title or ""):gsub("^%[%d+%]%s*", "")
    local level = quest.difficultyLevel
    if type(level) ~= "number" or level <= 0 then return title end
    local pattern = core.L.ABANDON_LEVEL_TITLE or "[%d] %s"
    return pattern:format(level, title)
end

-- Quests in log order, gathered by zone. Quests above the first header form a
-- group without a zoneTitle, listed first.
function AM.Group(entries)
    local orphans, groups = {}, {}
    local current
    for _, quest in ipairs(entries) do
        if quest.zoneTitle == nil then
            orphans[#orphans + 1] = quest
        else
            if not current or current.zoneTitle ~= quest.zoneTitle then
                current = { zoneTitle = quest.zoneTitle, entries = {} }
                groups[#groups + 1] = current
            end
            current.entries[#current.entries + 1] = quest
        end
    end
    if #orphans > 0 then table.insert(groups, 1, { entries = orphans }) end
    return groups
end

-- Pure tracking logic (AD-02 sections 3 to 6): enumerates the quest log into
-- zones and computes eligibility, search matching, scope, state and click
-- plans. No frames are created, nothing is tracked or untracked here, and
-- collapse states are never touched.

local _, core = ...

local DEFAULT_CAP = 25

local Model = {}
core.Model = Model

-- Every client access goes through this table. By default it reads the WoW
-- globals at call time; tests may replace it.
Model.api = setmetatable({}, { __index = _G })

function Model:Cap()
    local constants = self.api.Constants
    return constants and constants.QuestWatchConsts
        and constants.QuestWatchConsts.MAX_QUEST_WATCHES or DEFAULT_CAP
end

-- Snapshot ----------------------------------------------------------------

-- Mirrors what the log can display. Eligibility (what a row checkbox can toggle)
-- additionally requires the quest not to be disabled for the session.
local function IsListed(questLog, info)
    return not info.isHeader
        and not info.isHidden
        and not info.isTask
        and (not info.isBounty or questLog.IsComplete(info.questID))
end

-- One pass over the log. Quests under collapsed headers are enumerated by the
-- client, so no header is ever expanded. The result is also kept as
-- self.snapshot, which is the global scope for scopeQuests. Listed quests that
-- are disabled for the session go only into snapshot.disabled (AD-05 section 4).
function Model:Build()
    local questLog = self.api.C_QuestLog
    local snapshot = { zones = {}, zonesByHeaderIndex = {}, orphans = {}, all = {}, disabled = {} }
    local zone

    for index = 1, (questLog.GetNumQuestLogEntries()) do
        local info = questLog.GetInfo(index)
        if info and info.isHeader then
            zone = { headerIndex = index, title = info.title, quests = {} }
            snapshot.zones[#snapshot.zones + 1] = zone
            snapshot.zonesByHeaderIndex[index] = zone
        elseif info and IsListed(questLog, info) then
            local disabled = questLog.IsQuestDisabledForSession(info.questID)
            local quest = {
                questID = info.questID,
                questLogIndex = index,
                title = info.title or "",
                difficultyLevel = info.difficultyLevel,
                watched = questLog.GetQuestWatchType(info.questID) ~= nil,
                zoneTitle = zone and zone.title or nil,
            }
            if disabled then
                quest.disabled = true
                snapshot.disabled[#snapshot.disabled + 1] = quest
            else
                local list = zone and zone.quests or snapshot.orphans
                list[#list + 1] = quest
                snapshot.all[#snapshot.all + 1] = quest
            end
        end
    end

    self.snapshot = snapshot
    return snapshot
end

-- Search ------------------------------------------------------------------

-- Lowercased plain find, as Blizzard's searcher does (no patterns).
local function Contains(haystack, needle)
    return haystack ~= nil and haystack:lower():find(needle, 1, true) ~= nil
end

local function MatchesText(api, quest, text)
    if Contains(quest.title, text) then return true end

    local _, logText = api.GetQuestLogQuestText(quest.questLogIndex)
    if Contains(logText, text) then return true end

    for i = 1, api.GetNumQuestLeaderBoards(quest.questLogIndex) or 0 do
        if Contains((api.GetQuestLogLeaderBoard(i, quest.questLogIndex)), text) then
            return true
        end
    end
    return false
end

-- A search object describes the search box at the time of the call. Results are
-- cached on it, so make a new one for every refresh or click.
function Model:Search()
    local api = self.api
    local scrollFrame = api.QuestScrollFrame
    local box = scrollFrame and scrollFrame.SearchBox
    local text = (box and box:GetText() or ""):lower()

    local search = { text = text, active = text ~= "" }
    local displayed, matched = {}, {}

    -- Blizzard expands every header while searching, so each of its matches has
    -- an active title row. This covers matches the replica below cannot see
    -- (cumulative objectives of sequenced quests).
    if search.active and scrollFrame.titleFramePool then
        for row in scrollFrame.titleFramePool:EnumerateActive() do
            if row.questID then displayed[row.questID] = true end
        end
    end

    function search:Matches(quest)
        if not self.active then return true end
        local result = matched[quest.questID]
        if result == nil then
            result = displayed[quest.questID] or MatchesText(api, quest, self.text)
            matched[quest.questID] = result
        end
        return result
    end

    return search
end

-- Scope, state and plan ---------------------------------------------------

-- The quests a click would affect: one zone, or with nil every eligible quest
-- of the last Build(), narrowed to the matches while a search is active.
function Model.scopeQuests(zone, search)
    local quests
    if zone then
        quests = zone.quests
    else
        quests = Model.snapshot and Model.snapshot.all or {}
    end
    if not (search and search.active) then return quests end

    local matches = {}
    for _, quest in ipairs(quests) do
        if search:Matches(quest) then matches[#matches + 1] = quest end
    end
    return matches
end

-- Returns state, tracked, total.
function Model.state(scope)
    local total, tracked = #scope, 0
    for _, quest in ipairs(scope) do
        if quest.watched then tracked = tracked + 1 end
    end

    local state = "partial"
    if total == 0 then
        state = "disabled"
    elseif tracked == 0 then
        state = "none"
    elseif tracked == total then
        state = "all"
    end
    return state, tracked, total
end

local function ByLogIndex(a, b)
    return a.questLogIndex < b.questLogIndex
end

-- What one click does. Any watched quest in scope: untrack those. Otherwise
-- track in log order while the watch list has room. numWatched counts every
-- watch, including those outside the scope.
function Model.plan(scope, numWatched, cap)
    cap = cap or Model:Cap()

    local ordered = {}
    for i, quest in ipairs(scope) do ordered[i] = quest end
    table.sort(ordered, ByLogIndex)

    local watched, unwatched = {}, {}
    for _, quest in ipairs(ordered) do
        local list = quest.watched and watched or unwatched
        list[#list + 1] = quest.questID
    end

    if #watched > 0 then
        return { op = "untrack", ids = watched }
    end

    local room = math.max(0, cap - numWatched)
    local ids = {}
    for i = 1, math.min(room, #unwatched) do ids[i] = unwatched[i] end
    return { op = "track", ids = ids, skipped = #unwatched - #ids, cap = cap }
end

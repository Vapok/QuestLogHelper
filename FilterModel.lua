-- Pure filter logic (AD-03 section 3): classifies the quests of a TrackingModel
-- snapshot, combines the checked filters and computes what a filter click or a
-- reactive update would change. No frames are created, nothing is tracked or
-- untracked here, and no input table is modified (Classify excepted, which
-- annotates the quest records).

local _, core = ...

local FM = {}
core.FilterModel = FM

-- Every client access goes through this table. By default it reads the WoW
-- globals at call time; tests may replace it.
FM.api = setmetatable({}, { __index = _G })

FM.KEYS = { "completed", "green", "yellow", "orange", "red", "below" } -- menu order
-- Colour filter key to its QuestDifficultyColors entry.
FM.COLORS = { green = "standard", yellow = "difficult", orange = "verydifficult", red = "impossible" }

-- Classification ----------------------------------------------------------

-- Adds quest.valid, quest.completed, quest.color and quest.below. Call once per
-- snapshot. An invalid quest (level not loaded yet) is skipped by every plan.
function FM.Classify(quest, playerLevel)
    local api = FM.api
    local questLog = api.C_QuestLog
    local id = quest.questID
    local level = quest.difficultyLevel -- the [NN] shown in the title

    quest.valid = type(level) == "number" and level > 0
    quest.completed = not questLog.IsFailed(id)
        and (questLog.IsComplete(id) or questLog.ReadyForTurnIn(id) == true)

    -- The same call as the log row, mapped by identity against the entries.
    local color = api.GetDifficultyColor(api.C_PlayerInfo.GetContentDifficultyQuestForPlayer(id))
    local colors = api.QuestDifficultyColors
    quest.color = (color == colors.standard and "green")
        or (color == colors.difficult and "yellow")
        or (color == colors.verydifficult and "orange")
        or (color == colors.impossible and "red")
        or "grey"

    quest.below = quest.valid and level < playerLevel
end

-- Matching ----------------------------------------------------------------

-- One filter against a classified quest.
function FM.Matches(quest, key)
    if key == "completed" then return quest.completed == true end
    if key == "below" then return quest.below == true end
    return quest.color == key
end

-- active is a set { [key] = true }. At least one checked filter matches.
function FM.MatchesAny(quest, active)
    for _, key in ipairs(FM.KEYS) do
        if active[key] and FM.Matches(quest, key) then return true end
    end
    return false
end

-- Every checked filter matches; false when no filter is checked.
function FM.MatchesAll(quest, active)
    local any = false
    for _, key in ipairs(FM.KEYS) do
        if active[key] then
            if not FM.Matches(quest, key) then return false end
            any = true
        end
    end
    return any
end

-- mode is "or" or "and"; anything else is treated as "or".
function FM.MatchesCombined(quest, active, mode)
    if mode == "and" then return FM.MatchesAll(quest, active) end
    return FM.MatchesAny(quest, active)
end

-- Number of colour keys in a filter set.
function FM.ColorCount(set)
    local n = 0
    for key in pairs(FM.COLORS) do
        if set[key] then n = n + 1 end
    end
    return n
end

-- Plans -------------------------------------------------------------------

local function ByLogIndex(a, b)
    return a.questLogIndex < b.questLogIndex
end

-- The valid quests of a list, as a new list in log order.
local function ValidInLogOrder(quests)
    local out = {}
    for _, quest in ipairs(quests) do
        if quest.valid then out[#out + 1] = quest end
    end
    table.sort(out, ByLogIndex)
    return out
end

local function CopyMap(map)
    local out = {}
    for k, v in pairs(map or {}) do out[k] = v end
    return out
end

-- Shared cap arithmetic. untrack and wanted are id lists in log order. Untracks
-- free their slots first; a tracked quest is never swapped out for a match.
local function ApplyCap(untrack, wanted, args)
    local blocked = 0
    if args.canRemove == false then
        untrack, blocked = {}, #untrack
    end

    local cap = args.cap or core.Model:Cap()
    local room = math.max(0, cap - (args.numWatched - #untrack))

    local track, left = {}, {}
    for i, id in ipairs(wanted) do
        local list = i <= room and track or left
        list[#list + 1] = id
    end
    return untrack, track, left, blocked
end

-- What a click on one filter does. Tracking is always Replace.
-- args: scope (classified quests: the whole log, or the search matches),
--       active (set before the click), key, mode, numWatched, cap, canRemove
-- returns { after = set, untrack = {ids}, track = {ids}, waiting = {ids},
--           untrackBlocked = n }
function FM.ActionPlan(args)
    local after = {}
    for _, key in ipairs(FM.KEYS) do
        local checked = args.active[key] and true or false
        if key == args.key then checked = not checked end
        if checked then after[key] = true end
    end
    local remaining = next(after) ~= nil

    local untrack, wanted = {}, {}
    for _, quest in ipairs(ValidInLogOrder(args.scope)) do
        if remaining then
            local match = FM.MatchesCombined(quest, after, args.mode)
            if quest.watched and not match then
                untrack[#untrack + 1] = quest.questID
            elseif match and not quest.watched then
                wanted[#wanted + 1] = quest.questID
            end
        elseif quest.watched and FM.Matches(quest, args.key) then
            -- Unchecking the last filter: only its own matches are untracked.
            untrack[#untrack + 1] = quest.questID
        end
    end

    local track, waiting, blocked
    untrack, track, waiting, blocked = ApplyCap(untrack, wanted, args)
    return {
        after = after,
        untrack = untrack,
        track = track,
        waiting = waiting,
        untrackBlocked = blocked,
    }
end

-- The model-derived description of a click, from a dry run of ActionPlan. Takes
-- the ActionPlan args; the field names are those of AD-03 section 7.5.
function FM.DescribePlan(args)
    local plan = FM.ActionPlan(args)
    local mode = args.mode == "and" and "and" or "or"
    local checked = args.active[args.key] and true or false
    -- The resulting set for a check, the current set for a checked filter.
    local set = checked and args.active or plan.after

    local others = false
    for _, key in ipairs(FM.KEYS) do
        if key ~= args.key and args.active[key] then others = true end
    end

    local scopeMatches, combinedMatches = 0, 0
    for _, quest in ipairs(args.scope) do
        if quest.valid then
            if FM.Matches(quest, args.key) then scopeMatches = scopeMatches + 1 end
            if FM.MatchesCombined(quest, set, mode) then combinedMatches = combinedMatches + 1 end
        end
    end

    return {
        mode = mode,
        checked = checked,
        others = others,
        scopeMatches = scopeMatches,
        combinedMatches = combinedMatches,
        colorClash = mode == "and" and FM.ColorCount(set) >= 2,
        capLimited = #plan.waiting > 0,
        noUntrack = plan.untrackBlocked > 0,
    }
end

-- What a quest log change does while at least one filter is active. Only new
-- quests, quests whose match result changed and waiting matches are touched.
-- args: all (classified quests of the whole log), active, mode, memory, waiting,
--       newQuests, automaticAdds, numWatched, cap, canRemove
-- returns { untrack = {ids}, track = {ids}, waiting = {[id]=true},
--           memory = {[id]=bool}, consumed = {[id]=true}, capMiss = bool,
--           untrackBlocked = n }
function FM.ReactivePlan(args)
    local newQuests = args.newQuests or {}
    local automaticAdds = args.automaticAdds or {}
    local oldMemory, oldWaiting = args.memory or {}, args.waiting or {}

    -- Quests that left the log are forgotten.
    local inLog = {}
    for _, quest in ipairs(args.all) do inLog[quest.questID] = true end
    local memory = CopyMap(oldMemory)
    for id in pairs(oldMemory) do
        if not inLog[id] then memory[id] = nil end
    end

    local untrack, wanted, consumed = {}, {}, {}
    for _, quest in ipairs(ValidInLogOrder(args.all)) do
        local id = quest.questID
        local match = FM.MatchesCombined(quest, args.active, args.mode)
        local want, drop = false, false

        -- The first step that fits applies.
        if newQuests[id] then
            want, drop = match, not match
            consumed[id] = true
        elseif automaticAdds[id] then
            drop = not match
        elseif oldMemory[id] ~= nil and oldMemory[id] ~= match then
            want, drop = match, not match
        end -- otherwise unchanged, or first sight: baseline only

        if match and oldWaiting[id] then want = true end

        if drop and quest.watched then
            untrack[#untrack + 1] = id
        elseif want and not quest.watched then
            wanted[#wanted + 1] = id
        end
        memory[id] = match
    end

    local track, left, blocked
    untrack, track, left, blocked = ApplyCap(untrack, wanted, args)

    local waiting = {}
    for _, id in ipairs(left) do waiting[id] = true end

    return {
        untrack = untrack,
        track = track,
        waiting = waiting,
        memory = memory,
        consumed = consumed,
        capMiss = #left > 0,
        untrackBlocked = blocked,
    }
end

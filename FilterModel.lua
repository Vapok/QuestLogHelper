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

FM.EXCLUDE = "excludeDungeons" -- the modifier; never in an active set
-- Positive filters, menu order.
FM.KEYS = { "completed", "grey", "green", "yellow", "orange", "red", "at", "below" }
FM.MENU_KEYS = { "excludeDungeons", "completed", "grey", "green", "yellow", "orange", "red", "at", "below" }
-- The level pair (QLH-010, AD-07): key -> its sibling. The checked members are
-- one group, OR-ed together in both modes.
FM.LEVEL_KEYS = { at = "below", below = "at" }
-- Colour filter key to its QuestDifficultyColors entry.
FM.COLORS = { grey = "trivial", green = "standard", yellow = "difficult",
              orange = "verydifficult", red = "impossible" }
-- Dungeon 81, Raid 62, Raid10 88, Raid25 89 (Constants.QuestConsts and
-- Enum.QuestTag; Blizzard's QUEST_TAG_DUNGEON_TYPES). Elite/Group 1, PvP 41 and
-- Heroic 85 are not excluded. AD-04 section 0.1.
FM.EXCLUDED_TAGS = { [81] = true, [62] = true, [88] = true, [89] = true }

-- Classification ----------------------------------------------------------

-- Adds quest.valid, quest.completed, quest.color, quest.excluded, quest.at and quest.below.
-- Call once per snapshot. An invalid quest (level not loaded yet) is skipped by
-- every plan.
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
    quest.color = (color == colors.trivial and "grey")
        or (color == colors.standard and "green")
        or (color == colors.difficult and "yellow")
        or (color == colors.verydifficult and "orange")
        or (color == colors.impossible and "red")
        or nil -- matches no colour filter

    -- The same call as the log row's tag text. nil (untagged or not loaded yet)
    -- is not excluded.
    local getTag = questLog.GetQuestTagInfo
    local tag = type(getTag) == "function" and getTag(id) or nil
    quest.excluded = type(tag) == "table" and FM.EXCLUDED_TAGS[tag.tagID] == true

    quest.below = quest.valid and level < playerLevel
    quest.at = quest.valid and level == playerLevel
end

-- Matching ----------------------------------------------------------------

-- One filter against a classified quest.
function FM.Matches(quest, key)
    if key == "completed" then return quest.completed == true end
    if key == "below" then return quest.below == true end
    if key == "at" then return quest.at == true end
    return quest.color == key
end

-- active is a set { [key] = true }. At least one checked filter matches.
-- OR over the pair members is the level group, so this needs no level case.
function FM.MatchesAny(quest, active)
    for _, key in ipairs(FM.KEYS) do
        if active[key] and FM.Matches(quest, key) then return true end
    end
    return false
end

-- Every checked filter matches; the checked level-pair members count as one
-- filter that matches when any of them does (AD-07). False when none is checked.
function FM.MatchesAll(quest, active)
    local any, level, levelHit = false, false, false
    for _, key in ipairs(FM.KEYS) do
        if active[key] then
            any = true
            if FM.LEVEL_KEYS[key] then
                level = true
                levelHit = levelHit or FM.Matches(quest, key)
            elseif not FM.Matches(quest, key) then
                return false
            end
        end
    end
    return any and (levelHit or not level)
end

-- mode is "or" or "and"; anything else is treated as "or".
-- exclude: Exclude Dungeons is checked. It only ever narrows a match.
function FM.MatchesCombined(quest, active, mode, exclude)
    if exclude and quest.excluded then return false end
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

-- Number of filter groups in a set: each non-level key, plus one for the
-- level pair if any member is checked (AD-07 F-1).
function FM.GroupCount(set)
    local n, level = 0, false
    for _, key in ipairs(FM.KEYS) do
        if set[key] then
            if FM.LEVEL_KEYS[key] then level = true else n = n + 1 end
        end
    end
    return n + (level and 1 or 0)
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
--       active (positive filters before the click), key (may be FM.EXCLUDE),
--       exclude (Exclude Dungeons before the click), mode, numWatched, cap,
--       canRemove
-- returns { after = set, exclude = bool, untrack = {ids}, track = {ids},
--           waiting = {ids}, untrackBlocked = n, replaces = colour key or nil }
-- replaces: the colour an AND check unchecks; AND keeps one colour (QLH-012).
function FM.ActionPlan(args)
    local isExclude = args.key == FM.EXCLUDE
    local exclude = args.exclude == true
    if isExclude then exclude = not exclude end -- the state after the click

    local after = {} -- positive keys only
    for _, key in ipairs(FM.KEYS) do
        local checked = args.active[key] and true or false
        if key == args.key then checked = not checked end
        if checked then after[key] = true end
    end

    -- AND keeps one difficulty colour: checking one replaces the others (QLH-012).
    local replaces
    if args.mode == "and" and FM.COLORS[args.key] and after[args.key] then
        for _, key in ipairs(FM.KEYS) do
            if key ~= args.key and FM.COLORS[key] and after[key] then
                after[key] = nil
                replaces = replaces or key
            end
        end
    end
    local remaining = next(after) ~= nil

    local untrack, wanted = {}, {}
    for _, quest in ipairs(ValidInLogOrder(args.scope)) do
        if remaining then
            local match = FM.MatchesCombined(quest, after, args.mode, exclude)
            if quest.watched and not match then
                untrack[#untrack + 1] = quest.questID
            elseif match and not quest.watched then
                wanted[#wanted + 1] = quest.questID
            end
        elseif not isExclude and quest.watched and FM.Matches(quest, args.key)
            and not (exclude and quest.excluded) then
            -- Unchecking the last filter: only its own matches are untracked.
            untrack[#untrack + 1] = quest.questID
        end
        -- Exclude Dungeons without a positive filter is inactive: no changes.
    end

    local track, waiting, blocked
    untrack, track, waiting, blocked = ApplyCap(untrack, wanted, args)
    return {
        after = after,
        replaces = replaces,
        exclude = exclude,
        untrack = untrack,
        track = track,
        waiting = waiting,
        untrackBlocked = blocked,
    }
end

-- The description of an Exclude Dungeons click (AD-04 section 3.5).
local function DescribeExclude(args, plan, mode)
    local excludedMatches = 0
    for _, quest in ipairs(args.scope) do
        if quest.valid and quest.excluded and FM.MatchesCombined(quest, args.active, mode) then
            excludedMatches = excludedMatches + 1
        end
    end

    return {
        isExclude = true,
        mode = mode,
        checked = args.exclude == true,
        positive = next(args.active) ~= nil,
        excludedMatches = excludedMatches,
        capLimited = #plan.waiting > 0,
        noUntrack = plan.untrackBlocked > 0,
    }
end

-- The model-derived description of a click, from a dry run of ActionPlan. Takes
-- the ActionPlan args; the field names are those of AD-03 section 7.5 and AD-04
-- section 3.5. Match counts apply the exclusion; the raw ones ignore it.
function FM.DescribePlan(args)
    local plan = FM.ActionPlan(args)
    local mode = args.mode == "and" and "and" or "or"
    if args.key == FM.EXCLUDE then return DescribeExclude(args, plan, mode) end

    local checked = args.active[args.key] and true or false
    local exclude = args.exclude == true
    -- The resulting set for a check, the current set for a checked filter.
    local set = checked and args.active or plan.after

    local siblingKey = FM.LEVEL_KEYS[args.key] -- nil for a non-level key
    local sibling = siblingKey ~= nil and args.active[siblingKey] == true

    -- checked positive filters outside this key's group, besides a colour it replaces
    local others = false
    for _, key in ipairs(FM.KEYS) do
        if key ~= args.key and key ~= siblingKey and key ~= plan.replaces
            and args.active[key] then others = true end
    end

    local scopeMatches, combinedMatches = 0, 0
    local rawScopeMatches, rawCombinedMatches = 0, 0
    for _, quest in ipairs(args.scope) do
        if quest.valid then
            if FM.Matches(quest, args.key) then
                rawScopeMatches = rawScopeMatches + 1
                if not (exclude and quest.excluded) then scopeMatches = scopeMatches + 1 end
            end
            if FM.MatchesCombined(quest, set, mode) then
                rawCombinedMatches = rawCombinedMatches + 1
            end
            if FM.MatchesCombined(quest, set, mode, exclude) then
                combinedMatches = combinedMatches + 1
            end
        end
    end

    return {
        key = args.key,
        sibling = sibling,
        mode = mode,
        checked = checked,
        others = others,
        replaces = plan.replaces, -- the colour an AND check would uncheck (QLH-012)
        scopeMatches = scopeMatches,
        combinedMatches = combinedMatches,
        rawScopeMatches = rawScopeMatches,
        rawCombinedMatches = rawCombinedMatches,
        excluding = exclude,
        capLimited = #plan.waiting > 0,
        noUntrack = plan.untrackBlocked > 0,
    }
end

-- What a quest log change does while at least one filter is active. Only new
-- quests, quests whose match result changed and waiting matches are touched.
-- args: all (classified quests of the whole log), active, mode, exclude, memory,
--       waiting, newQuests, automaticAdds, numWatched, cap, canRemove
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
        local match = FM.MatchesCombined(quest, args.active, args.mode, args.exclude)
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

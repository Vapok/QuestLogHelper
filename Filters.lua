local _, core = ...

-- Filter engine (AD-03 sections 4 and 6): the session's checked filters, the
-- filter action, the watch writes, the tracked quest limit, clearing, reactive
-- updates and manual change detection. Nothing here is saved, and every notice
-- goes to the chat window.

-- Kill switch (AD-03 section 9). A code constant, not a user option.
local FILTERS_IN_COMBAT = true -- false: filter actions are disabled in combat

local L = core.L
local Model = core.Model
local FM = core.FilterModel

local Filters = {
    filtersInCombat = FILTERS_IN_COMBAT,
    active = {},        -- { [key] = true }, positive filters only
    excludeDungeons = false, -- the Exclude Dungeons modifier (AD-04 section 2)
    memory = {},        -- [questID] = last evaluated match result
    waiting = {},       -- [questID] = true: matches the cap kept untracked
    newQuests = {},
    progressed = {},
    automaticAdds = {},
    pending = {},       -- hooked watch calls not yet classified
    capLatched = false, -- a cap notice was printed since all filters were off
    onChange = nil,     -- set by the filter menu
}
core.Filters = Filters

local LEVEL_RETRY_DELAY = 0.2
local LEVEL_RETRY_LIMIT = 10

local writing = 0              -- depth counter for QLH filter writes
local flushQueued = false      -- one flush per frame
local levelRetries = 0
local levelRetryQueued = false

-- State -------------------------------------------------------------------

function Filters:HasActive()
    return next(self.active) ~= nil
end

function Filters:IsActive(key)
    return self.active[key] == true
end

-- Whether the box is checked: a positive filter or Exclude Dungeons.
function Filters:IsChecked(key)
    if key == FM.EXCLUDE then return self.excludeDungeons end
    return self:IsActive(key)
end

-- Exclude Dungeons is in effect only beside a positive filter.
function Filters:IsExcluding()
    return self.excludeDungeons and self:HasActive()
end

function Filters:Mode()
    return core.db.filterMode
end

-- Localised names of the checked filters, in menu order.
function Filters:ActiveNames()
    local names = {}
    for _, key in ipairs(FM.KEYS) do
        if self.active[key] then
            names[#names + 1] = L["FILTER_NAME_" .. key:upper()]
        end
    end
    return table.concat(names, ", ")
end

local function ClassifiedSnapshot()
    local snapshot = Model:Build()
    local playerLevel = UnitLevel("player")
    for _, quest in ipairs(snapshot.all) do
        FM.Classify(quest, playerLevel)
    end
    return snapshot, playerLevel
end

local function AnyWaiting(quests, key)
    for _, quest in ipairs(quests) do
        if quest.valid and Filters.waiting[quest.questID] and FM.Matches(quest, key) then
            return true
        end
    end
    return false
end

-- Whether any match is waiting for a free slot; with a key, one of that filter.
function Filters:HasWaiting(key)
    if not key then return next(self.waiting) ~= nil end
    if not next(self.waiting) then return false end
    return AnyWaiting(ClassifiedSnapshot().all, key)
end

local function NotifyChange()
    if Filters.onChange then Filters.onChange() end
    -- QLH-007: resolved at call time, as it loads later
    if core.Abandon then core.Abandon:OnFiltersChanged() end
end

local function ApplyAutoTrack()
    if core.AutoTrack then core.AutoTrack:Apply() end
end

-- Writes ------------------------------------------------------------------

local function CanRemoveWatch()
    if QuestUtil and QuestUtil.CanRemoveQuestWatch then
        return QuestUtil.CanRemoveQuestWatch()
    end
    return true
end

-- One watch call, marked as ours for the whole of its synchronous events.
local function Write(fn, questID)
    writing = writing + 1
    local ok, result = pcall(fn, questID)
    writing = writing - 1
    if not ok then error(result, 0) end
    return result
end

-- Untracks first, so their slots are free for the adds. Returns the ids added
-- and the ids the limit or the client refused, both in the order given.
local function ApplyWrites(untrack, track, cap)
    for _, questID in ipairs(untrack) do
        Write(C_QuestLog.RemoveQuestWatch, questID)
    end

    local added, refused = {}, {}
    for _, questID in ipairs(track) do
        -- checked before each add so the client emits no error per quest
        local list = refused
        if C_QuestLog.GetNumQuestWatches() < cap
            and Write(C_QuestLog.AddQuestWatch, questID) then
            list = added
        end
        list[#list + 1] = questID
    end
    return added, refused
end

-- Updates -----------------------------------------------------------------

-- Classifies the hooked watch calls since the last flush, in call order. The
-- client's own accept or progress watch can only arrive while autoQuestWatch is
-- still "1"; any other call that changed tracking is the player's, and clears
-- the filters without touching a watch. Returns true if it did.
function Filters:ClassifyPending()
    local pending = self.pending
    self.pending = {}
    for _, call in ipairs(pending) do
        if call.changed then
            local id = call.id
            if call.add and call.cvarOn and (self.newQuests[id] or self.progressed[id]) then
                self.automaticAdds[id] = true -- the reactive pass decides
            else
                self:Clear("manual")
                return true
            end
        end
    end
    return false
end

local function WipeTransient()
    Filters.newQuests, Filters.progressed, Filters.automaticAdds = {}, {}, {}
    Filters.pending = {}
    Filters.levelTarget, Filters.deferred = nil, nil
    levelRetries = 0
end

-- True while UnitLevel still lags PLAYER_LEVEL_UP and a retry is left.
local function AwaitingLevel()
    local target = Filters.levelTarget
    if not target then return false end

    if UnitLevel("player") < target then
        if levelRetryQueued then return true end
        if levelRetries < LEVEL_RETRY_LIMIT then
            levelRetries = levelRetries + 1
            levelRetryQueued = true
            C_Timer.After(LEVEL_RETRY_DELAY, function()
                levelRetryQueued = false
                Filters:Schedule()
            end)
            return true
        end
    end

    Filters.levelTarget = nil
    levelRetries = 0
    return false
end

-- Acts on what changed in the whole log since the last evaluation. The search
-- box is ignored and no header is expanded.
local function Reevaluate()
    local snapshot = ClassifiedSnapshot()
    -- The log can be empty for a moment during zone and instance transitions.
    if #snapshot.all == 0 and next(Filters.memory) then return end

    local cap = Model:Cap()
    local plan = FM.ReactivePlan({
        all = snapshot.all,
        active = Filters.active,
        mode = Filters:Mode(),
        exclude = Filters.excludeDungeons,
        memory = Filters.memory,
        waiting = Filters.waiting,
        newQuests = Filters.newQuests,
        automaticAdds = Filters.automaticAdds,
        numWatched = C_QuestLog.GetNumQuestWatches(),
        cap = cap,
        canRemove = CanRemoveWatch(),
    })
    local _, refused = ApplyWrites(plan.untrack, plan.track, cap)

    local waiting = plan.waiting
    for _, questID in ipairs(refused) do waiting[questID] = true end
    Filters.memory, Filters.waiting = plan.memory, waiting

    -- A new quest stays new until its level has loaded.
    for questID in pairs(plan.consumed) do Filters.newQuests[questID] = nil end
    Filters.progressed, Filters.automaticAdds = {}, {}

    if (plan.capMiss or #refused > 0) and not Filters.capLatched then
        core:Print(L.FILTER_REACTIVE_CAP_MSG:format(cap))
        Filters.capLatched = true
    end
    NotifyChange()
end

local function Flush()
    flushQueued = false

    -- First, in or out of combat: a manual change is never "repaired".
    if Filters:ClassifyPending() then return end

    if not Filters:HasActive() then
        WipeTransient()
        return
    end

    if not Filters.filtersInCombat and InCombatLockdown() then
        Filters.deferred = true
        return
    end

    if AwaitingLevel() then return end

    Reevaluate()
end

-- Queues one flush for the next frame, however many changes ask for it.
function Filters:Schedule()
    if flushQueued then return end
    flushQueued = true
    C_Timer.After(0, Flush)
end

-- Clear -------------------------------------------------------------------

local CLEAR_NOTICES = { manual = "FILTERS_CLEARED_MANUAL", mode = "FILTERS_CLEARED_MODE" }

-- reason: "manual", "mode" or "silent". Tracked quests are never changed.
-- Exclude Dungeons is unchecked only when a manual or mode clear turns off a
-- positive filter; on its own it stays checked (AD-04 section 4.4).
function Filters:Clear(reason)
    local wasActive = self:HasActive() -- positive filters only

    self.active, self.memory, self.waiting = {}, {}, {}
    self.newQuests, self.progressed, self.automaticAdds = {}, {}, {}
    self.pending = {}
    self.levelTarget, self.deferred = nil, nil
    levelRetries = 0
    self.capLatched = false
    if wasActive and reason ~= "silent" then
        self.excludeDungeons = false
    end

    -- Always: a click may have emptied the set already, and the CVar hold must
    -- still be released.
    ApplyAutoTrack()

    local notice = CLEAR_NOTICES[reason]
    if wasActive and notice then
        core:Print(L[notice])
    end
    NotifyChange()
end

-- Filter action -----------------------------------------------------------

-- The FM.ActionPlan arguments for a click on one filter or on Exclude Dungeons.
-- The snapshot must have just been built.
local function ActionArgs(key, search)
    return {
        scope = Model.scopeQuests(nil, search),
        active = Filters.active,
        key = key,
        exclude = Filters.excludeDungeons,
        mode = Filters:Mode(),
        numWatched = C_QuestLog.GetNumQuestWatches(),
        cap = Model:Cap(),
        canRemove = CanRemoveWatch(),
    }
end

-- What a click on one filter would do, for its tooltip (AD-03 section 7.5).
-- A dry run: no watch is written, and no filter state or pending call changes.
function Filters:Describe(key)
    local snapshot, playerLevel = ClassifiedSnapshot()
    local search = Model:Search()
    local info = FM.DescribePlan(ActionArgs(key, search))

    info.searchActive = search.active
    if key == FM.EXCLUDE then
        -- Waiting ids are matches of the checked filters, so any of them counts.
        info.waiting = info.positive and next(self.waiting) ~= nil
    else
        info.waiting = info.checked and AnyWaiting(snapshot.all, key)
    end
    info.playerLevel = playerLevel
    return info
end

-- Remembers the match result of every valid quest in the log, so that only
-- later changes are acted on, and rebuilds the waiting set. A quest that was
-- already waiting keeps waiting while it still matches.
local function Baseline(snapshot, plan, added, refused)
    local tracked = {}
    for _, questID in ipairs(added) do tracked[questID] = true end

    local mode = Filters:Mode()
    local memory, waiting = {}, {}
    for _, quest in ipairs(snapshot.all) do
        if quest.valid then
            local id = quest.questID
            local match = FM.MatchesCombined(quest, Filters.active, mode,
                Filters.excludeDungeons)
            memory[id] = match
            if match and Filters.waiting[id] and not quest.watched and not tracked[id] then
                waiting[id] = true
            end
        end
    end
    for _, list in ipairs({ plan.waiting, refused }) do
        for _, questID in ipairs(list) do waiting[questID] = true end
    end

    Filters.memory, Filters.waiting = memory, waiting
end

-- A click on one filter or on Exclude Dungeons (key FM.EXCLUDE).
function Filters:Toggle(key)
    if not self.filtersInCombat and InCombatLockdown() then return end

    -- A manual change made in this frame is honoured before the click.
    if #self.pending > 0 then self:ClassifyPending() end

    local snapshot = ClassifiedSnapshot()
    local args = ActionArgs(key, Model:Search())
    local cap = args.cap
    local plan = FM.ActionPlan(args)
    local added, refused = ApplyWrites(plan.untrack, plan.track, cap)

    local wasEmpty = not self:HasActive()
    self.active, self.excludeDungeons = plan.after, plan.exclude
    local checked = self:IsChecked(key)

    if not self:HasActive() then
        self:Clear("silent")
    else
        if wasEmpty then ApplyAutoTrack() end -- holds the autoQuestWatch CVar
        Baseline(snapshot, plan, added, refused)

        local left = #plan.waiting + #refused
        if left > 0 then
            core:Print(L.FILTER_CAP_MSG:format(cap, #added, left))
            self.capLatched = true
        end
        self:Schedule()
    end

    PlaySound(checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON
        or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
    NotifyChange()
end

-- Manual changes ----------------------------------------------------------

-- Post-hooks on the watch writers (AD-03 section 6). They only record what
-- happened; the next flush decides who made the call. Our own filter writes are
-- skipped. The bulk controls are not: their clicks are the player's change.
local function InstallHooks()
    if Filters.hooksInstalled then return end
    if type(C_QuestLog.AddQuestWatch) ~= "function"
        or type(C_QuestLog.RemoveQuestWatch) ~= "function" then
        return
    end

    local function Record(add, questID)
        if writing > 0 or not Filters:HasActive() then return end
        local watched = C_QuestLog.GetQuestWatchType(questID) ~= nil
        Filters.pending[#Filters.pending + 1] = {
            add = add,
            id = questID,
            changed = watched == add, -- false: refused add, or a remove that left the quest tracked (AD-03 §6.3)
            cvarOn = add and C_CVar.GetCVar("autoQuestWatch") == "1",
        }
        Filters:Schedule()
    end

    hooksecurefunc(C_QuestLog, "AddQuestWatch", function(questID) Record(true, questID) end)
    hooksecurefunc(C_QuestLog, "RemoveQuestWatch", function(questID) Record(false, questID) end)
    Filters.hooksInstalled = true
end

-- Events ------------------------------------------------------------------

local function Chain(event, fn)
    local previous = core.events[event]
    core.events[event] = function(...)
        if previous then previous(...) end
        fn(...)
    end
    core.eventFrame:RegisterEvent(event)
end

-- Quest events do nothing while no filter is active. Otherwise they record
-- their payload, if any, and ask for a flush unless record returns false.
local function Watch(event, record)
    Chain(event, function(...)
        if not Filters:HasActive() then return end
        if record and record(...) == false then return end
        Filters:Schedule()
    end)
end

Chain("PLAYER_LOGIN", InstallHooks)

Watch("QUEST_LOG_UPDATE")
Watch("QUEST_TURNED_IN")
-- Quest data that loads late can change a tag or level (AD-04 section 0.2).
Watch("QUEST_DATA_LOAD_RESULT")

Watch("QUEST_ACCEPTED", function(questID)
    Filters.newQuests[questID] = true
end)

-- Fires for abandon and turn-in, never for the momentary empty log of a zone
-- transition, so an emptied log is not mistaken for one (AD-05 section 6.1).
Watch("QUEST_REMOVED", function(questID)
    Filters.newQuests[questID] = nil
    Filters.memory[questID] = nil -- QLH-007: the quest left the log
    Filters.waiting[questID] = nil
end)

-- Remembered only to recognise the client's own watch on objective progress.
Watch("QUEST_WATCH_UPDATE", function(questID)
    local index = C_QuestLog.GetLogIndexForQuestID(questID)
    if index and (GetNumQuestLeaderBoards(index) or 0) > 0 then
        Filters.progressed[questID] = true
    end
end)

Watch("UNIT_QUEST_LOG_CHANGED", function(unit)
    return unit == "player"
end)

-- Also fires inside our own writes, which must not schedule anything.
Watch("QUEST_WATCH_LIST_CHANGED", function()
    return writing == 0
end)

Watch("PLAYER_LEVEL_UP", function(level)
    Filters.levelTarget = level
    levelRetries = 0
end)

-- With the kill switch off, combat changes what the filter menu shows.
Chain("PLAYER_REGEN_DISABLED", function()
    if not Filters.filtersInCombat then NotifyChange() end
end)

Chain("PLAYER_REGEN_ENABLED", function()
    if Filters.deferred then
        Filters.deferred = nil
        Filters:Schedule()
    end
    if not Filters.filtersInCombat then NotifyChange() end
end)

local _, core = ...

-- Filter engine (AD-03 section 4): the session's checked filters, the filter
-- action, the watch writes, the tracked quest limit and clearing. Nothing here
-- is saved, and every notice goes to the chat window.

-- Kill switch (AD-03 section 9). A code constant, not a user option.
local FILTERS_IN_COMBAT = true -- false: filter actions are disabled in combat

local L = core.L
local Model = core.Model
local FM = core.FilterModel

local Filters = {
    filtersInCombat = FILTERS_IN_COMBAT,
    active = {},        -- { [key] = true }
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

local writing = 0 -- depth counter for QLH filter writes

-- State -------------------------------------------------------------------

function Filters:HasActive()
    return next(self.active) ~= nil
end

function Filters:IsActive(key)
    return self.active[key] == true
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
    return snapshot
end

-- Whether any match is waiting for a free slot; with a key, one of that filter.
function Filters:HasWaiting(key)
    if not key then return next(self.waiting) ~= nil end
    if not next(self.waiting) then return false end
    for _, quest in ipairs(ClassifiedSnapshot().all) do
        if quest.valid and self.waiting[quest.questID] and FM.Matches(quest, key) then
            return true
        end
    end
    return false
end

local function NotifyChange()
    if Filters.onChange then Filters.onChange() end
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

-- The coalesced flush and the classification of hooked watch calls (AD-03
-- sections 4.2 and 6) are not implemented yet.
function Filters:Schedule() end

function Filters:ClassifyPending() end

-- Clear -------------------------------------------------------------------

local CLEAR_NOTICES = { manual = "FILTERS_CLEARED_MANUAL", mode = "FILTERS_CLEARED_MODE" }

-- reason: "manual", "mode" or "silent". Tracked quests are never changed.
function Filters:Clear(reason)
    local wasActive = self:HasActive()

    self.active, self.memory, self.waiting = {}, {}, {}
    self.newQuests, self.progressed, self.automaticAdds = {}, {}, {}
    self.pending = {}
    self.levelTarget, self.deferred = nil, nil
    self.capLatched = false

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
            local match = FM.MatchesCombined(quest, Filters.active, mode)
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

-- A click on one filter.
function Filters:Toggle(key)
    if not self.filtersInCombat and InCombatLockdown() then return end

    -- A manual change made in this frame is honoured before the click.
    if #self.pending > 0 then self:ClassifyPending() end

    local snapshot = ClassifiedSnapshot()
    local cap = Model:Cap()
    local plan = FM.ActionPlan({
        scope = Model.scopeQuests(nil, Model:Search()),
        active = self.active,
        key = key,
        mode = self:Mode(),
        numWatched = C_QuestLog.GetNumQuestWatches(),
        cap = cap,
        canRemove = CanRemoveWatch(),
    })
    local added, refused = ApplyWrites(plan.untrack, plan.track, cap)

    local wasEmpty = not self:HasActive()
    self.active = plan.after
    local checked = self:IsActive(key)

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

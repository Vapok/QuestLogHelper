-- The Abandon All run controller (AD-05 section 9): one run at a time, from the
-- frozen summary through the batch, the item-destroying quests one by one and
-- the verified result in chat. This is the only file that selects a quest, sets
-- the pending abandon or abandons. No quest is touched in combat or while a
-- Blizzard abandon popup is open, and no dialog is shown in combat. The run is
-- session state only.

local _, core = ...

local L = core.L
local Model = core.Model
local AM = core.AbandonModel
local Dialogs = core.AbandonDialogs

local Run = {}
core.AbandonRun = Run

local VERIFY_TIMEOUT = 5 -- seconds after the last attempt
local NATIVE_POPUPS = { "ABANDON_QUEST", "ABANDON_QUEST_WITH_ITEMS" }
local ITEM_EVENTS = { "ITEM_DATA_LOAD_RESULT", "GET_ITEM_INFO_RECEIVED" }
local DUNGEON_TAG = 81 -- every other excluded tag is a raid
local SHORT_KEYS = {
    completed = "COMPLETED", cannot = "CANNOT", disabled = "DISABLED",
    dungeon = "DUNGEON", waiting = "WAITING", skip = "SKIP",
    notTargeted = "NOT_TARGETED", gone = "GONE", noItems = "NO_ITEMS",
}

--[[ The open run, nil while idle.
  phase       "summary", "items" (the batch included) or "settling"
  ctx, fingerprint, searchText   the frozen targeting inputs
  targets     frozen entries { id, order, title, color, zoneTitle, completed, tag }
  batch       entries the summary click still has to attempt
  items       item-destroying entries; itemIndex is the last one started
  current     the item quest on screen: { entry, ids, matched, changed, failed }
  leftOut     { { entry, reason } } fixed at the start
  skipped     { { entry, reason } } added by the run
  notAttempted  entries
  attempted, removed   { [questID] = true }
]]
local run

local inspecting = false -- true while a quest is selected to read or abandon it
local inCombat = false   -- InCombatLockdown() lags PLAYER_REGEN_DISABLED

local function InCombat()
    return (inCombat or InCombatLockdown()) and true or false
end

local function NativePopupOpen()
    if type(StaticPopup_Visible) ~= "function" then return false end
    for _, which in ipairs(NATIVE_POPUPS) do
        if StaticPopup_Visible(which) then return true end
    end
    return false
end

function Run:IsActive()
    return run ~= nil
end

-- "idle", "summary", "items" or "settling".
function Run:Phase()
    return run and run.phase or "idle"
end

-- Selecting quests redraws the log; the button ignores those redraws.
function Run:IsInspecting()
    return inspecting
end

-- Quest access ------------------------------------------------------------

local function SafeEquals(a, b)
    if issecretvalue and (issecretvalue(a) or issecretvalue(b)) then return false end
    local ok, eq = pcall(function() return a == b end)
    return ok and eq
end

local function SortedCopy(list)
    local out = {}
    for i, value in ipairs(list or {}) do out[i] = value end
    table.sort(out)
    return out
end

local function SameList(a, b)
    if #a ~= #b then return false end
    for i = 1, #a do
        if a[i] ~= b[i] then return false end
    end
    return true
end

-- Selects the quest, makes it the pending abandon and reads back whether the
-- client agrees and which items it would destroy. act(matched, itemIDs) runs
-- while the quest is still selected. The selection is restored in every case,
-- and any error counts as "not matched".
local function Inspect(questID, act)
    inspecting = true
    local questLog = C_QuestLog
    local previous = questLog.GetSelectedQuest()
    local ok, matched, items = pcall(function()
        questLog.SetSelectedQuest(questID)
        questLog.SetAbandonQuest()
        local m = SafeEquals(questLog.GetAbandonQuest(), questID)
        local ids = SortedCopy(m and questLog.GetAbandonQuestItems() or nil)
        if act then act(m, ids) end
        return m, ids
    end)
    questLog.SetSelectedQuest(previous)
    inspecting = false
    if not ok then return false, {} end
    return matched, items
end

-- Re-checks one frozen quest and abandons it only if the client's pending
-- abandon is that quest and its items are what the player accepted: none for
-- the batch (shown == nil), the displayed list for an item quest. Returns
-- "attempted", "skipped" with a reason, "unknown", or "items" / "changed" with
-- the item ids found.
local function Attempt(r, entry, shown)
    local id = entry.id
    local reason = AM.Recheck(id, r.ctx, UnitLevel("player"))
    if reason then return "skipped", reason end

    local outcome, found = "unknown", nil
    Inspect(id, function(matched, items)
        if not matched then return end
        if not SameList(items, shown or {}) then
            outcome, found = shown and "changed" or "items", items
            return
        end
        -- Recorded first: the removal may be reported inside the call.
        outcome = "attempted"
        r.attempted[id] = true
        r.lastAttempt = GetTime()
        -- Looked up now, so post-hooks installed by other addons run.
        C_QuestLog.AbandonQuest()
    end)
    return outcome, found
end

local function AddSkip(r, entry, reason)
    r.skipped[#r.skipped + 1] = { entry = entry, reason = reason }
end

-- Item names --------------------------------------------------------------

local function ListenForItems(listen)
    for _, event in ipairs(ITEM_EVENTS) do
        if listen then
            core.eventFrame:RegisterEvent(event)
        else
            core.eventFrame:UnregisterEvent(event)
        end
    end
end

local function ItemState(current)
    if current.failed or not current.matched then return "unknown" end
    if #current.ids == 0 then return "none" end
    for _, itemID in ipairs(current.ids) do
        if not C_Item.GetItemNameByID(itemID) then return "loading" end
    end
    return current.changed and "changed" or "ok"
end

-- Every item has its row, named or not.
local function ItemView(r, rearm)
    local current = r.current
    local items = {}
    for i, itemID in ipairs(current.ids) do
        items[i] = {
            itemID = itemID,
            name = C_Item.GetItemNameByID(itemID),
            quality = C_Item.GetItemQualityByID(itemID),
        }
    end
    return {
        position = r.itemIndex,
        total = r.itemTotal,
        title = current.entry.title,
        color = current.entry.color,
        zoneTitle = current.entry.zoneTitle,
        state = ItemState(current),
        items = items,
        rearm = rearm,
    }
end

-- Called after the dialog shows the list, so an immediate answer redraws it.
local function RequestNames(ids)
    for _, itemID in ipairs(ids) do
        if not C_Item.GetItemNameByID(itemID) then
            C_Item.RequestLoadItemDataByID(itemID)
        end
    end
end

local function OnItemData(itemID, success)
    local r = run
    local current = r and r.current
    if not current then return end
    for _, id in ipairs(current.ids) do
        if id == itemID then
            if success == false then current.failed = true end
            Dialogs:UpdateItem(ItemView(r))
            return
        end
    end
end

-- Result ------------------------------------------------------------------

local function CloseDialogs(r)
    r.current = nil
    ListenForItems(false)
    Dialogs:HideAll()
end

local function ByOrder(a, b)
    return a.entry.order < b.entry.order
end

local function Finish(r)
    run = nil

    local abandoned, failed = 0, {}
    for _, entry in ipairs(r.targets) do
        local id = entry.id
        if r.attempted[id] then
            if r.removed[id] or not C_QuestLog.IsOnQuest(id) then
                abandoned = abandoned + 1
            else
                failed[#failed + 1] = entry
            end
        end
    end

    -- Left out at the start first, then the run's own skips, each in log order.
    table.sort(r.skipped, ByOrder)
    local skipped = {}
    for _, list in ipairs({ r.leftOut, r.skipped }) do
        for _, skip in ipairs(list) do skipped[#skipped + 1] = skip end
    end
    table.sort(r.notAttempted, function(a, b) return a.order < b.order end)

    core:Print(L.ABANDON_RESULT:format(abandoned, #skipped, #failed, #r.notAttempted))
    for _, skip in ipairs(skipped) do
        core:Print(L.ABANDON_RESULT_SKIPPED:format(skip.entry.title,
            L["ABANDON_SHORT_" .. SHORT_KEYS[skip.reason]]))
    end
    for _, entry in ipairs(failed) do
        core:Print(L.ABANDON_RESULT_FAILED:format(entry.title))
    end
    for _, entry in ipairs(r.notAttempted) do
        core:Print(L.ABANDON_RESULT_NOT_ATTEMPTED:format(entry.title))
    end

    if core.Abandon then core.Abandon:RequestRefresh() end
end

local function AllRemoved(r)
    for id in pairs(r.attempted) do
        if not r.removed[id] then return false end
    end
    return true
end

-- No step remains: report once every removal is seen, or at the timeout.
local function Settle(r)
    r.phase = "settling"
    CloseDialogs(r)
    if AllRemoved(r) then
        Finish(r)
        return
    end
    local wait = math.max(0, r.lastAttempt + VERIFY_TIMEOUT - GetTime())
    C_Timer.After(wait, function()
        if run == r then Finish(r) end
    end)
end

-- Everything not yet attempted or skipped is kept, then the run settles.
local function StopRemaining(r)
    local kept = r.notAttempted
    for _, entry in ipairs(r.batch) do kept[#kept + 1] = entry end
    if r.current then kept[#kept + 1] = r.current.entry end
    for i = r.itemIndex + 1, #r.items do kept[#kept + 1] = r.items[i] end
    r.batch = {}
    r.itemIndex = #r.items
    Settle(r)
end

-- Interruptions -----------------------------------------------------------

-- why: "filters", "mode", "closed", "combat" or "native".
function Run:Interrupt(why)
    local r = run
    if not r or r.phase == "settling" then return end

    if r.phase == "summary" then
        if why == "native" then
            core:Print(L.ABANDON_NATIVE_REFUSED) -- nothing was started
        else
            core:Print(L.ABANDON_CLOSED:format(L["ABANDON_WHY_" .. why:upper()]))
        end
        CloseDialogs(r)
        run = nil
    else
        if why == "native" then
            core:Print(L.ABANDON_NATIVE_STOPPED)
        else
            core:Print(L.ABANDON_INTERRUPTED:format(L["ABANDON_WHY_" .. why:upper()]))
        end
        StopRemaining(r)
    end
end

-- Ends the run if the boxes or the Filter Mode no longer match the frozen ones.
-- Returns true if it did.
function Run:CheckFilters()
    local r = run
    if not r or r.phase == "settling" then return false end
    local ctx = AM.Context(core.Filters)
    if AM.Fingerprint(ctx) == r.fingerprint then return false end
    self:Interrupt(ctx.filterMode ~= r.ctx.filterMode and "mode" or "filters")
    return true
end

-- False, with the run interrupted, when no quest may be touched or shown now.
local function MayContinue()
    if InCombat() then
        Run:Interrupt("combat")
        return false
    end
    if NativePopupOpen() then
        Run:Interrupt("native")
        return false
    end
    return true
end

-- Item steps --------------------------------------------------------------

local NextItem

local function OnAbandon(r, current)
    if run ~= r or r.current ~= current then return end
    if not MayContinue() or Run:CheckFilters() then return end
    local state = ItemState(current)
    if state == "loading" or state == "unknown" then return end

    local outcome, detail = Attempt(r, current.entry, current.ids)
    if run ~= r or r.current ~= current then return end

    if outcome == "changed" then
        current.ids, current.changed, current.failed = detail, true, false
        Dialogs:UpdateItem(ItemView(r, true))
        RequestNames(current.ids)
    elseif outcome == "unknown" then
        current.matched = false
        Dialogs:UpdateItem(ItemView(r, true))
    else
        if outcome == "skipped" then
            AddSkip(r, current.entry, detail)
        else
            PlaySound(SOUNDKIT.IG_QUEST_LOG_ABANDON_QUEST)
        end
        r.current = nil
        NextItem(r)
    end
end

local function OnSkip(r, current)
    if run ~= r or r.current ~= current then return end
    AddSkip(r, current.entry, "skip")
    r.current = nil
    NextItem(r)
end

local function OnStop(r, current)
    if run ~= r or r.current ~= current then return end
    StopRemaining(r)
end

local function ShowItem(r, entry, matched, ids)
    local current = { entry = entry, matched = matched, ids = ids }
    r.current = current
    ListenForItems(true)
    Dialogs:ShowItem(ItemView(r), {
        onAbandon = function() OnAbandon(r, current) end,
        onSkip = function() OnSkip(r, current) end,
        onStop = function() OnStop(r, current) end,
    })
    RequestNames(ids)
end

-- Shows the next item quest that still is a target; settles after the last.
function NextItem(r)
    while r.itemIndex < #r.items do
        if not MayContinue() then return end
        r.itemIndex = r.itemIndex + 1
        local entry = r.items[r.itemIndex]
        local reason = AM.Recheck(entry.id, r.ctx, UnitLevel("player"))
        if reason then
            AddSkip(r, entry, reason)
        else
            local matched, ids = Inspect(entry.id)
            ShowItem(r, entry, matched, ids)
            return
        end
    end
    Settle(r)
end

-- Summary -----------------------------------------------------------------

local function OnAccept(r)
    if run ~= r or r.phase ~= "summary" then return end
    if not MayContinue() or Run:CheckFilters() then return end

    r.phase = "items"
    Dialogs:HideAll()

    -- Synchronous, inside the confirming click.
    local attempted = false
    while #r.batch > 0 do
        if not MayContinue() then break end
        local entry = table.remove(r.batch, 1)
        local outcome, detail = Attempt(r, entry)
        if outcome == "attempted" then
            attempted = true
        elseif outcome == "items" then
            r.items[#r.items + 1] = entry -- asked individually instead
        else
            AddSkip(r, entry, outcome == "skipped" and detail or "noItems")
        end
    end
    if attempted then PlaySound(SOUNDKIT.IG_QUEST_LOG_ABANDON_QUEST) end
    if run ~= r or r.phase ~= "items" then return end -- interrupted

    r.itemTotal = #r.items
    NextItem(r)
end

local function OnCancel(r)
    if run ~= r or r.phase ~= "summary" then return end
    CloseDialogs(r)
    run = nil
end

-- The list of checked filters, with the mode when it matters: two or more
-- filter groups, the level pair counting as one (AD-07 F-1).
function Run:FilterList(ctx)
    local list = core.Filters:ActiveNames()
    if core.FilterModel.GroupCount(ctx.active) >= 2 then
        list = list .. (ctx.filterMode == "and" and L.ABANDON_MODE_AND or L.ABANDON_MODE_OR)
    end
    return list
end

-- What the run keeps of a quest: it may be gone by the time it is named.
local function Freeze(quest)
    local id = quest.questID
    local color
    if quest.valid then
        color = GetDifficultyColor(C_PlayerInfo.GetContentDifficultyQuestForPlayer(id))
    end
    local tag
    if quest.excluded then
        tag = C_QuestLog.GetQuestTagInfo(id).tagID == DUNGEON_TAG and "dungeon" or "raid"
    end
    return {
        id = id,
        order = quest.questLogIndex,
        title = AM.DisplayTitle(quest),
        color = color,
        zoneTitle = quest.zoneTitle,
        completed = quest.completed,
        tag = tag,
    }
end

local function SummaryView(r, completedTargets)
    local itemQuest = {}
    for _, entry in ipairs(r.items) do itemQuest[entry.id] = true end

    local groups = {}
    for i, group in ipairs(AM.Group(r.targets)) do
        local rows = {}
        for j, entry in ipairs(group.entries) do
            rows[j] = {
                title = entry.title,
                color = entry.color,
                items = itemQuest[entry.id] == true,
                complete = entry.completed,
                tag = entry.tag,
            }
        end
        groups[i] = { zoneTitle = group.zoneTitle, rows = rows }
    end

    local leftOut = {}
    for i, skip in ipairs(r.leftOut) do
        leftOut[i] = { title = skip.entry.title, reason = skip.reason }
    end

    local filtered = r.ctx.mode == "filter"
    return {
        count = #r.targets,
        items = #r.items,
        complete = completedTargets,
        mode = r.ctx.mode,
        filterNames = filtered and Run:FilterList(r.ctx) or nil,
        exclude = r.ctx.exclude,
        searchText = r.searchText,
        groups = groups,
        leftOut = leftOut,
    }
end

-- The button's click: freezes the targets and opens the summary.
function Run:Start()
    if run then
        Dialogs:Raise()
        return
    end
    if InCombat() then return end
    if NativePopupOpen() then
        core:Print(L.ABANDON_NATIVE_REFUSED)
        return
    end

    local snapshot = Model:Build()
    local search = Model:Search()
    local ctx = AM.Context(core.Filters)
    local result = AM.Evaluate(snapshot, search, ctx, UnitLevel("player"))
    if #result.targets == 0 then
        core.Bulk:Refresh()
        return
    end

    local r = {
        phase = "summary",
        ctx = ctx,
        fingerprint = AM.Fingerprint(ctx),
        searchText = search.active and QuestScrollFrame.SearchBox:GetText() or "",
        targets = {}, batch = {}, items = {}, itemIndex = 0,
        leftOut = {}, skipped = {}, notAttempted = {},
        attempted = {}, removed = {},
    }
    -- Frozen before any quest is selected.
    for i, quest in ipairs(result.targets) do r.targets[i] = Freeze(quest) end
    for i, left in ipairs(result.leftOut) do
        r.leftOut[i] = { entry = Freeze(left.quest), reason = left.reason }
    end

    -- A quest whose items cannot be read is never batched.
    for _, entry in ipairs(r.targets) do
        local matched, ids = Inspect(entry.id)
        local list = (matched and #ids == 0) and r.batch or r.items
        list[#list + 1] = entry
    end

    run = r
    if not MayContinue() then return end
    Dialogs:ShowSummary(SummaryView(r, result.completedTargets), {
        onAccept = function() OnAccept(r) end,
        onCancel = function() OnCancel(r) end,
    })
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

Chain("QUEST_REMOVED", function(questID)
    local r = run
    if not (r and r.attempted[questID]) then return end
    r.removed[questID] = true
    if r.phase == "settling" and AllRemoved(r) then Finish(r) end
end)

Chain("PLAYER_REGEN_DISABLED", function() inCombat = true end)
Chain("PLAYER_REGEN_ENABLED", function() inCombat = false end)

-- Registered only while an item quest is on screen.
for _, event in ipairs(ITEM_EVENTS) do
    core.events[event] = OnItemData
end

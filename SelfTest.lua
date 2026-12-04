local _, core = ...

-- /qlh test (AD-01 section 8). Strictly read-only: no CVar writes, no tracking
-- or quest log setters.

local L = core.L

local ST = {}
core.SelfTest = ST

local CVAR = "autoQuestWatch"
local EXPECTED_WATCH_CAP = 25

-- AD-02 section 8: strip size and the vertical shift applied to the quest log.
local STRIP_WIDTH, STRIP_HEIGHT, SHIFT = 303, 24, 28

-- QLH-002 labels, added to the shared locale table.
L.TEST_SKIP = "SKIP"
L.TEST_BULK_HOOKS = "Bulk tracking hooks are installed"
L.TEST_STRIP = "Header strip and global control are built as designed"
L.TEST_LAYOUT = "Quest log layout offsets are applied exactly once"
L.TEST_GEOMETRY = "Header strip fits and the checkboxes form one column"
L.TEST_STRIP_TEXT = "Header strip text matches the quest log"
L.TEST_ZONE_PARITY = "One zone control per visible zone header (%s headers, %s controls)"
L.TEST_QUEST_COUNT = "Enumerated quests match the quest log (%s enumerated, %s reported)"
L.TEST_COLLAPSED = "Collapsed zones are enumerated (%s collapsed)"
L.TEST_COLLAPSED_ZONE = "Collapsed zone %s: %d trackable quests enumerated"
L.TEST_MODEL = "Tracking model self-check"

local PASS, WARN, FAIL, SKIP = L.TEST_PASS, L.TEST_WARN, L.TEST_FAIL, L.TEST_SKIP

-- The shared string carries its own "FAIL: " for /qlh; the runner adds one too.
local UNAVAILABLE_LABEL = (L.UNAVAILABLE_FAIL:gsub("^" .. FAIL .. ": ", ""))

local function SnapshotWatches()
    local ids = {}
    for i = 1, C_QuestLog.GetNumQuestWatches() do
        ids[#ids + 1] = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
    end
    table.sort(ids)
    return table.concat(ids, ",")
end

-- Checks -----------------------------------------------------------------
-- Each returns a status and, optionally, a label overriding the default.

local function CheckDB()
    local db = core.db
    if type(db) ~= "table" or db ~= QuestLogHelperDB then return FAIL end
    if db.schemaVersion ~= 1 or type(db.suppressAutoTrack) ~= "boolean" then return FAIL end

    local c = db.cvar
    if type(c) ~= "table" or type(c.owned) ~= "boolean" then return FAIL end
    if c.prior ~= nil and c.prior ~= "0" and c.prior ~= "1" then return FAIL end
    if c.owned and c.prior == nil then return FAIL end
    return PASS
end

local function CheckCVarExists()
    local value, _, account, character = C_CVar.GetCVarInfo(CVAR)
    if value == nil then return FAIL, UNAVAILABLE_LABEL end
    core:Print(L.TEST_CVAR_SCOPE:format(tostring(account), tostring(character)))
    return PASS
end

local function CheckCVarConsistent()
    if core.autoTrackUnavailable then return FAIL end

    local db = core.db
    local consistent
    if db.suppressAutoTrack then
        consistent = db.cvar.owned and C_CVar.GetCVar(CVAR) == "0"
    else
        consistent = not db.cvar.owned
    end

    if consistent then return PASS end
    -- A write deferred by combat is expected to be out of step until it ends.
    return core.applyPending and WARN or FAIL
end

local function CheckGearMenu()
    return (core.GearMenu and core.GearMenu.handle) and PASS or WARN
end

local function CheckWatchCap()
    local cap = Constants and Constants.QuestWatchConsts
        and Constants.QuestWatchConsts.MAX_QUEST_WATCHES
    local label = L.TEST_WATCH_CAP:format(tostring(cap))
    if type(cap) ~= "number" then return FAIL, label end
    return cap == EXPECTED_WATCH_CAP and PASS or WARN, label
end

local function CheckGlobals()
    local ok = rawget(_G, "QuestLogHelper") == nil
        and type(QuestLogHelperDB) == "table"
        and SLASH_QUESTLOGHELPER1 == "/qlh"
        and type(SlashCmdList["QUESTLOGHELPER"]) == "function"
    return ok and PASS or FAIL
end

-- Bulk tracking (QLH-002, AD-02 section 11) -------------------------------
-- Widget getters and the model only: nothing is refreshed, moved or tracked.

local function Near(a, b)
    return a ~= nil and b ~= nil and math.abs(a - b) <= 0.5
end

local function LogOpen()
    return QuestScrollFrame ~= nil and QuestScrollFrame:IsVisible() and true or false
end

local function Bulk()
    local bulk = core.Bulk
    return bulk and bulk.enabled and bulk or nil
end

-- y offset of the named anchor, or of the first anchor.
local function OffsetY(region, wantPoint)
    for i = 1, region:GetNumPoints() do
        local point, _, _, _, y = region:GetPoint(i)
        if not wantPoint or point == wantPoint then return y end
    end
end

-- The status to report when there is no strip to inspect: switched off on
-- purpose, or waiting for combat to end, is not a failure.
local function NoStripStatus(bulk)
    if not bulk.globalStripEnabled or bulk.layoutPending then return WARN end
    return FAIL
end

local function CheckBulkHooks()
    local bulk = Bulk()
    return (bulk and bulk.hooksInstalled) and PASS or FAIL
end

local function CheckStrip()
    local bulk = Bulk()
    if not bulk then return SKIP end
    local strip, control = bulk.strip, bulk.globalControl
    if not strip then return NoStripStatus(bulk) end

    local width, height = strip:GetSize()
    local ok = strip:GetParent() == QuestScrollFrame
        and Near(width, STRIP_WIDTH) and Near(height, STRIP_HEIGHT)
        and not strip:IsMouseEnabled()
        and control ~= nil and control:GetParent() == strip
    return ok and PASS or FAIL
end

local function CheckLayout()
    local bulk = Bulk()
    if not bulk then return SKIP end
    if not bulk.layoutApplied then return NoStripStatus(bulk) end

    local stock, scroll = bulk.stockOffsets, QuestScrollFrame
    if not Near(OffsetY(scroll, "TOPLEFT"), stock.scroll - SHIFT)
        or not Near(OffsetY(scroll.SettingsDropdown, "TOPRIGHT"), stock.gear + SHIFT) then
        return FAIL
    end

    local search = OffsetY(scroll.SearchBox)
    if Near(search, stock.search + SHIFT) then return PASS end
    -- A gamepad reset is only re-compensated when the log is next drawn.
    return (not LogOpen() and Near(search, stock.search)) and WARN or FAIL
end

local function CheckGeometry()
    local bulk = Bulk()
    if not (bulk and bulk.strip and LogOpen()) then return SKIP end

    local strip, scroll = bulk.strip, QuestScrollFrame
    local ornament = scroll.BorderFrame and scroll.BorderFrame.TopDetail
    local searchBottom, stripTop = scroll.SearchBox:GetBottom(), strip:GetTop()
    local stripBottom, ornamentTop = strip:GetBottom(), ornament and ornament:GetTop()
    local globalX = bulk.globalControl:GetCenter()
    if not (searchBottom and stripTop and stripBottom and ornamentTop and globalX) then
        return WARN
    end
    if searchBottom < stripTop - 0.1 or stripBottom < ornamentTop - 0.1 then return FAIL end

    for header in scroll.headerFramePool:EnumerateActive() do
        local control = bulk.zoneControls[header]
        local x = control and control:GetCenter()
        if not x or math.abs(x - globalX) >= 1 then return FAIL end
    end
    return PASS
end

local function CheckStripText()
    local bulk = Bulk()
    if not (bulk and bulk.strip and LogOpen()) then return SKIP end

    core.Model:Build()
    local search = core.Model:Search()
    local _, tracked, total = core.Model.state(core.Model.scopeQuests(nil, search))
    local label = search.active and L.STRIP_TITLE_SEARCH or L.STRIP_TITLE
    local count = (search.active and L.STRIP_COUNT_SEARCH or L.STRIP_COUNT):format(tracked, total)
    local ok = bulk.strip.Label:GetText() == label and bulk.strip.Count:GetText() == count
    return ok and PASS or FAIL
end

local function CheckZoneParity()
    local bulk = Bulk()
    if not (bulk and LogOpen()) then return SKIP, L.TEST_ZONE_PARITY:format("?", "?") end

    local headers, shown, missing = 0, 0, false
    for header in QuestScrollFrame.headerFramePool:EnumerateActive() do
        headers = headers + 1
        local control = bulk.zoneControls[header]
        if not (control and control:IsVisible()) then missing = true end
    end
    for _, control in pairs(bulk.zoneControls) do
        if control:IsVisible() then shown = shown + 1 end
    end
    local ok = not missing and headers == shown
    return ok and PASS or FAIL, L.TEST_ZONE_PARITY:format(headers, shown)
end

local function CheckQuestCount()
    local enumerated = #core.Model:Build().all
    local reported = select(2, C_QuestLog.GetNumQuestLogEntries())
    return enumerated == reported and PASS or WARN,
        L.TEST_QUEST_COUNT:format(enumerated, tostring(reported))
end

local function CheckCollapsed()
    local collapsed = 0
    for _, zone in ipairs(core.Model:Build().zones) do
        local info = C_QuestLog.GetInfo(zone.headerIndex)
        if info and info.isCollapsed then
            collapsed = collapsed + 1
            core:Print(L.TEST_COLLAPSED_ZONE:format(tostring(zone.title), #zone.quests))
        end
    end
    return PASS, L.TEST_COLLAPSED:format(collapsed)
end

-- Synthetic quests only; the real log is not read.
local function CheckModel()
    local Model = core.Model
    local function Quest(index)
        return { questID = index, questLogIndex = index, title = "", watched = false }
    end
    local zone = { quests = { Quest(1), Quest(2), Quest(3) } }
    local quests = zone.quests

    local function Expect(scope, numWatched, state, op, count, skipped)
        local plan = Model.plan(scope, numWatched, EXPECTED_WATCH_CAP)
        assert(Model.state(scope) == state, "state " .. state)
        assert(plan.op == op and #plan.ids == count, "plan " .. state)
        assert(plan.skipped == skipped, "skipped " .. state)
    end

    Expect({}, 0, "disabled", "track", 0, 0)
    Expect(quests, 0, "none", "track", 3, 0)
    Expect(quests, EXPECTED_WATCH_CAP - 1, "none", "track", 1, 2) -- cap
    quests[2].watched = true
    Expect(quests, 1, "partial", "untrack", 1, nil)

    local search = { active = true, Matches = function(_, q) return q.questID ~= 2 end }
    Expect(Model.scopeQuests(zone, search), 1, "none", "track", 2, 0)

    quests[1].watched, quests[3].watched = true, true
    Expect(quests, 3, "all", "untrack", 3, nil)
    return PASS
end

local CHECKS = {
    { L.TEST_DB_SHAPE, CheckDB },
    { L.TEST_CVAR_EXISTS, CheckCVarExists },
    { L.TEST_CVAR_CONSISTENT, CheckCVarConsistent },
    { L.TEST_GEAR_MENU, CheckGearMenu },
    { L.TEST_WATCH_CAP:format("?"), CheckWatchCap },
    { L.TEST_GLOBALS, CheckGlobals },
    { L.TEST_BULK_HOOKS, CheckBulkHooks },
    { L.TEST_STRIP, CheckStrip },
    { L.TEST_LAYOUT, CheckLayout },
    { L.TEST_GEOMETRY, CheckGeometry },
    { L.TEST_STRIP_TEXT, CheckStripText },
    { L.TEST_ZONE_PARITY:format("?", "?"), CheckZoneParity },
    { L.TEST_QUEST_COUNT:format("?", "?"), CheckQuestCount },
    { L.TEST_COLLAPSED:format("?"), CheckCollapsed },
    { L.TEST_MODEL, CheckModel },
}

-- Runner -----------------------------------------------------------------

function ST:Run()
    local counts = { [PASS] = 0, [WARN] = 0, [FAIL] = 0, [SKIP] = 0 }

    local function Report(status, label)
        counts[status] = counts[status] + 1
        core:Print(L.TEST_RESULT:format(status, label))
    end

    local function RunCheck(label, check)
        local ok, status, override = pcall(check)
        if not ok then
            Report(FAIL, label .. " (" .. tostring(status) .. ")")
        else
            Report(status, override or label)
        end
    end

    local okBefore, before = pcall(SnapshotWatches)

    for _, entry in ipairs(CHECKS) do
        RunCheck(entry[1], entry[2])
    end

    -- Must stay last: proves the run left tracked quests alone.
    RunCheck(L.TEST_WATCHES_UNCHANGED, function()
        if not okBefore then error(before, 0) end
        return SnapshotWatches() == before and PASS or FAIL
    end)

    core:Print(L.TEST_SUMMARY:format(counts[PASS], counts[WARN], counts[FAIL]))
    return counts[FAIL] == 0
end

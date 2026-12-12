local _, core = ...

-- /qlh test (AD-01 section 8). Strictly read-only: no CVar writes, no tracking
-- or quest log setters, and nothing is selected, requested or abandoned.

local L = core.L

local ST = {}
core.SelfTest = ST

local CVAR = "autoQuestWatch"
local EXPECTED_WATCH_CAP = 25

-- AD-02 section 8: strip size and the vertical shift applied to the quest log.
local STRIP_WIDTH, STRIP_HEIGHT, SHIFT = 303, 24, 28

-- AD-05 section 8: the Abandon All button's gap under the strip.
local BUTTON_GAP = 2

-- AD-03 section 10: filter icon centre from the strip's left edge, and the
-- least room between it and the global control's hit rect.
local FILTER_ICON_X, FILTER_ICON_GAP = 281, 4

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

-- A stable text form of a value, for before and after comparisons.
local function Serialize(value)
    if type(value) ~= "table" then
        return type(value) .. ":" .. tostring(value)
    end
    local parts = {}
    for k, v in pairs(value) do
        parts[#parts + 1] = Serialize(k) .. "=" .. Serialize(v)
    end
    table.sort(parts)
    return "{" .. table.concat(parts, ",") .. "}"
end

-- The checked filters, Exclude Dungeons and the whole of the saved settings.
local function SnapshotFilterState()
    local filters = core.Filters
    return Serialize({ active = filters.active, exclude = filters.excludeDungeons, db = QuestLogHelperDB })
end

-- The selected quest and the client's pending abandon.
local function SnapshotSelection()
    return Serialize({ selected = C_QuestLog.GetSelectedQuest(),
        pending = C_QuestLog.GetAbandonQuest() })
end

-- Checks -----------------------------------------------------------------
-- Each returns a status and, optionally, a label overriding the default.

local function CheckDB()
    local db = core.db
    if type(db) ~= "table" or db ~= QuestLogHelperDB then return FAIL end
    if db.schemaVersion ~= 2 or type(db.suppressAutoTrack) ~= "boolean" then return FAIL end
    if db.filterMode ~= "or" and db.filterMode ~= "and" then return FAIL end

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
    if core.AutoTrack:IsSuppressing() then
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

-- Builds the gear rows on a stand-in menu. Only the getters run: nothing is
-- clicked, shown or saved.
local function CheckGearRows()
    local gm = core.GearMenu
    if not (gm and gm.handle) then return SKIP end -- CheckGearMenu already warns

    local rows, root = {}, {}
    function root:CreateCheckbox(text, isSelected)
        local row = { text = text, isSelected = isSelected }
        function row:SetTooltip() end
        function row:SetEnabled() end
        rows[#rows + 1] = row
        return row
    end
    gm.AddRows(nil, root)

    if #rows ~= 2 or rows[1].text ~= L.GEAR_LABEL or rows[2].text ~= L.GEAR_MODE_LABEL then
        return FAIL
    end
    if rows[1].isSelected() ~= not core.db.suppressAutoTrack then return FAIL end
    if rows[2].isSelected() ~= (core.db.filterMode == "and") then return FAIL end
    return PASS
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
    local shift = SHIFT + bulk.extraApplied -- QLH-007: the Abandon All row
    if not Near(OffsetY(scroll, "TOPLEFT"), stock.scroll - shift)
        or not Near(OffsetY(scroll.SettingsDropdown, "TOPRIGHT"), stock.gear + shift) then
        return FAIL
    end

    local search = OffsetY(scroll.SearchBox)
    if Near(search, stock.search + shift) then return PASS end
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

-- Quest filters (QLH-003, AD-03 section 10) -------------------------------
-- No filter is toggled, no watch is written and no setting is changed.

local function CheckFilterAPI()
    local playerInfo, questLog = C_PlayerInfo or {}, C_QuestLog or {}
    local functions = {
        playerInfo.GetContentDifficultyQuestForPlayer or false,
        GetDifficultyColor or false,
        questLog.IsComplete or false,
        questLog.IsFailed or false,
        questLog.ReadyForTurnIn or false,
        questLog.GetQuestTagInfo or false,
    }
    for _, fn in ipairs(functions) do
        if type(fn) ~= "function" then return FAIL end
    end

    local colors = QuestDifficultyColors
    if type(colors) ~= "table" then return FAIL end
    for _, entry in pairs(core.FilterModel.COLORS) do
        if type(colors[entry]) ~= "table" then return FAIL end
    end
    return PASS
end

local function CheckFilterHooks()
    return (core.Filters and core.Filters.hooksInstalled) and PASS or FAIL
end

-- Pre-classified synthetic quests only; no client data is read.
local function CheckFilterModel()
    local FM = core.FilterModel

    -- watched: a set of quest ids
    local function Quests(watched)
        local function Quest(id, completed, color, below)
            return { questID = id, questLogIndex = id, valid = true, completed = completed,
                color = color, below = below, watched = watched[id] == true }
        end
        return {
            Quest(1, false, "green", true),
            Quest(2, true, "red", false),
            Quest(3, true, "green", true),
            Quest(4, false, "yellow", false),
        }
    end

    local function Matching(active, mode)
        local ids = {}
        for _, quest in ipairs(Quests({})) do
            if FM.MatchesCombined(quest, active, mode) then ids[#ids + 1] = quest.questID end
        end
        return table.concat(ids, ",")
    end

    local both, clash = { completed = true, green = true }, { green = true, red = true }
    assert(Matching({}, "or") == "" and Matching({}, "and") == "", "no filter")
    assert(Matching(both, "or") == "1,2,3", "or")
    assert(Matching(both, "and") == "3", "and")
    assert(Matching(clash, "and") == "", "two colours under and")

    local function Action(active, key, mode, watched, numWatched, track, untrack)
        local plan = FM.ActionPlan({ scope = Quests(watched), active = active, key = key,
            mode = mode, numWatched = numWatched, cap = EXPECTED_WATCH_CAP, canRemove = true })
        local what = mode .. " " .. key
        assert(table.concat(plan.track, ",") == track, "track " .. what)
        assert(table.concat(plan.untrack, ",") == untrack, "untrack " .. what)
        assert((plan.after[key] == true) == not active[key], "after " .. what)
    end

    -- check; uncheck one of two in each mode; uncheck the last
    Action({}, "completed", "or", { [4] = true }, 1, "2,3", "4")
    Action(both, "green", "or", { [1] = true, [2] = true, [3] = true }, 3, "", "1")
    Action(both, "green", "and", { [3] = true }, 1, "2", "")
    Action({ completed = true }, "completed", "or",
        { [2] = true, [3] = true, [4] = true }, 3, "", "2,3")

    -- AND keeps one colour: Red replaces Green, Completed stays (QLH-012).
    local replace = FM.ActionPlan({ scope = Quests({ [3] = true }), active = both, key = "red",
        mode = "and", numWatched = 1, cap = EXPECTED_WATCH_CAP, canRemove = true })
    assert(replace.replaces == "green", "replaces")
    assert(replace.after.completed and replace.after.red and not replace.after.green, "replaced set")
    assert(table.concat(replace.track, ",") == "2" and table.concat(replace.untrack, ",") == "3",
        "replace tracking")
    assert(both.green and not both.red, "input untouched")
    local multi = FM.ActionPlan({ scope = Quests({}), active = both, key = "red", mode = "or",
        numWatched = 0, cap = EXPECTED_WATCH_CAP, canRemove = true })
    assert(multi.after.green and multi.after.red and multi.replaces == nil, "OR keeps both")

    -- Quest 2 gains the match, quest 4 loses it, quests 1 and 3 do not change.
    local plan = FM.ReactivePlan({ all = Quests({ [4] = true }), active = { completed = true },
        mode = "or", memory = { false, false, true, true }, waiting = {}, numWatched = 1,
        cap = EXPECTED_WATCH_CAP, canRemove = true })
    assert(table.concat(plan.track, ",") == "2", "match gained")
    assert(table.concat(plan.untrack, ",") == "4", "match lost")
    return PASS
end

-- Grey and Exclude Dungeons (QLH-006, AD-04 section 10). Pre-classified
-- synthetic quests only; the one client read is the dungeon and raid tag ids.
local function CheckFilterExclude()
    local FM = core.FilterModel

    local function Quest(id, completed, color, excluded, watched)
        return { questID = id, questLogIndex = id, valid = true, completed = completed,
            color = color, below = false, excluded = excluded, watched = watched }
    end

    -- (a) the exclusion drops excluded quests in both modes
    local active = { completed = true, grey = true }
    local dungeon, plain = Quest(1, true, "grey", true), Quest(2, true, "grey", false)
    for _, mode in ipairs({ "or", "and" }) do
        assert(FM.MatchesCombined(dungeon, active, mode), "match " .. mode)
        assert(not FM.MatchesCombined(dungeon, active, mode, true), "excluded " .. mode)
        assert(FM.MatchesCombined(plain, active, mode, true), "not excluded " .. mode)
        assert(not FM.MatchesCombined(plain, {}, mode, true), "no filter " .. mode)
    end

    -- Quests: completed and excluded, completed only, excluded only. With a
    -- positive filter the two completed ones are tracked.
    local function Action(filters, key, exclude)
        local watched = next(filters) ~= nil
        return FM.ActionPlan({
            scope = {
                Quest(1, true, "green", true, watched),
                Quest(2, true, "green", false, watched),
                Quest(3, false, "green", true, false),
            },
            active = filters, key = key, exclude = exclude, mode = "or",
            numWatched = watched and 2 or 0, cap = EXPECTED_WATCH_CAP, canRemove = true,
        })
    end

    -- (b) without a positive filter the box only toggles
    for _, before in ipairs({ false, true }) do
        local plan = Action({}, FM.EXCLUDE, before)
        assert(#plan.track == 0 and #plan.untrack == 0, "inactive writes")
        assert(plan.exclude == not before, "inactive toggle")
    end

    -- (c) checking it untracks the tracked excluded match only
    local plan = Action({ completed = true }, FM.EXCLUDE, false)
    assert(plan.exclude == true, "checked")
    assert(table.concat(plan.untrack, ",") == "1" and #plan.track == 0, "check")

    -- (d) the last uncheck leaves excluded quests and the box alone
    plan = Action({ completed = true }, "completed", true)
    assert(next(plan.after) == nil and plan.exclude == true, "last uncheck state")
    assert(table.concat(plan.untrack, ",") == "2" and #plan.track == 0, "last uncheck")

    -- (e) Grey is a colour filter
    assert(FM.Matches(Quest(1, false, "grey"), "grey"), "grey")
    for _, color in ipairs({ "green", "yellow", "orange", "red" }) do
        assert(not FM.Matches(Quest(1, false, color), "grey"), "grey " .. color)
    end
    assert(not FM.Matches(Quest(1, false, nil), "grey"), "grey without a colour")
    assert(FM.COLORS.grey == "trivial", "grey is a colour")

    -- The client's tag ids against the ones the model excludes.
    local consts = Constants and Constants.QuestConsts or {}
    local tags = Enum and Enum.QuestTag or {}
    if consts.QUEST_INFO_DUNGEON_ID ~= 81 or consts.QUEST_INFO_RAID_ID ~= 62
        or (tags.Raid10 ~= nil and tags.Raid10 ~= 88)
        or (tags.Raid25 ~= nil and tags.Raid25 ~= 89) then
        return WARN
    end
    return PASS
end

-- At Level above Below Level (QLH-010, AD-07 section 6.3). Pre-classified
-- synthetic quests only; no client data is read.
local function CheckFilterLevel()
    local FM = core.FilterModel

    -- (1) key order and the level pair
    local menu = FM.MENU_KEYS
    assert(menu[#menu - 1] == "at" and menu[#menu] == "below", "menu order")
    local atAt
    for i, key in ipairs(FM.KEYS) do
        if key == "at" then atAt = i end
    end
    assert(atAt and FM.KEYS[atAt + 1] == "below", "key order")
    assert(FM.LEVEL_KEYS.at == "below", "level pair")

    -- (2) A = P-2 green, B = P green, C = P red, D = P+2 green, E = P-1 red
    local function Quest(id, color, at, below)
        return { questID = id, questLogIndex = id, valid = true, completed = false,
            color = color, at = at, below = below, watched = false }
    end
    local quests = {
        Quest(1, "green", false, true), Quest(2, "green", true, false),
        Quest(3, "red", true, false), Quest(4, "green", false, false),
        Quest(5, "red", false, true),
    }
    local function Matching(keys, mode)
        local active, ids = {}, {}
        for _, key in ipairs(keys) do active[key] = true end
        for _, quest in ipairs(quests) do
            if FM.MatchesCombined(quest, active, mode) then ids[#ids + 1] = quest.questID end
        end
        return table.concat(ids, ",")
    end
    local table2 = {
        { { "at" }, "2,3", "2,3" },
        { { "below" }, "1,5", "1,5" },
        { { "at", "below" }, "1,2,3,5", "1,2,3,5" },
        { { "green", "at", "below" }, "1,2,3,4,5", "1,2" },
        { { "green", "at" }, "1,2,3,4", "2" },
    }
    for _, row in ipairs(table2) do
        local name = table.concat(row[1], "+")
        assert(Matching(row[1], "or") == row[2], "or " .. name)
        assert(Matching(row[1], "and") == row[3], "and " .. name)
    end

    -- (3) colour and group counts
    local swap = FM.ActionPlan({ scope = quests, active = { green = true, at = true, below = true },
        key = "red", mode = "and", numWatched = 0, cap = EXPECTED_WATCH_CAP, canRemove = true })
    assert(swap.replaces == "green" and swap.after.at and swap.after.below and swap.after.red
        and not swap.after.green, "colour replace keeps the pair")
    assert(FM.GroupCount({ at = true, below = true }) == 1, "pair group")
    assert(FM.GroupCount({ green = true, at = true, below = true }) == 2, "green and pair")
    assert(FM.GroupCount({ grey = true, below = true }) == 2, "grey and below")

    -- (4) unchecking At Level from the pair in AND untracks the watched at-level quest only
    local scope = {}
    for i, quest in ipairs(quests) do
        scope[i] = Quest(quest.questID, quest.color, quest.at, quest.below)
    end
    for _, i in ipairs({ 1, 2, 3, 5 }) do scope[i].watched = true end
    local plan = FM.ActionPlan({ scope = scope, active = { at = true, below = true },
        key = "at", mode = "and", numWatched = 4, cap = EXPECTED_WATCH_CAP, canRemove = true })
    assert(table.concat(plan.untrack, ",") == "2,3" and #plan.track == 0, "uncheck at")

    -- (5) the click tooltip knows the sibling and the other filters
    local info = FM.DescribePlan({ scope = scope, active = { green = true, below = true },
        key = "at", mode = "or", numWatched = 1, cap = EXPECTED_WATCH_CAP, canRemove = true })
    assert(info.sibling == true and info.others == true, "sibling and others")
    info = FM.DescribePlan({ scope = scope, active = { below = true },
        key = "at", mode = "or", numWatched = 1, cap = EXPECTED_WATCH_CAP, canRemove = true })
    assert(info.sibling == true and info.others == false, "pair alone")
    return PASS
end

local function CheckFilterIcon()
    local strip = core.Bulk and core.Bulk.strip
    if not strip then return SKIP end
    local button = core.FilterMenu and core.FilterMenu.button
    if not button then return FAIL end

    local control = core.Bulk.globalControl
    local x, stripLeft = button:GetCenter(), strip:GetLeft()
    local iconLeft, controlRight = button:GetLeft(), control:GetRight()
    -- No rects until the log has been laid out.
    if not (x and stripLeft and iconLeft and controlRight) then return SKIP end

    -- A negative inset extends the hit rect beyond the control.
    local _, rightInset = control:GetHitRectInsets()
    local ok = Near(x - stripLeft, FILTER_ICON_X)
        and iconLeft - (controlRight - rightInset) >= FILTER_ICON_GAP
    return ok and PASS or FAIL
end

-- Informational: the matches of each filter in the whole log right now.
local function CheckFilterCounts()
    local FM = core.FilterModel
    local quests = core.Model:Build().all
    local playerLevel = UnitLevel("player")
    for _, quest in ipairs(quests) do FM.Classify(quest, playerLevel) end

    local counts = {}
    for _, key in ipairs(FM.KEYS) do
        local n = 0
        for _, quest in ipairs(quests) do
            if quest.valid and FM.Matches(quest, key) then n = n + 1 end
        end
        counts[#counts + 1] = L["FILTER_NAME_" .. key:upper()] .. " " .. n
    end

    local excluded = 0
    for _, quest in ipairs(quests) do
        if quest.valid and quest.excluded then excluded = excluded + 1 end
    end
    counts[#counts + 1] = L.TEST_FILTER_EXCLUDED:format(excluded)
    return PASS, L.TEST_FILTER_COUNTS:format(table.concat(counts, ", "))
end

local function CheckOptions()
    local options = core.Options
    if options and options.category ~= nil then return PASS end
    return (options and options.unavailable) and WARN or FAIL
end

-- Abandon All (QLH-007, AD-05 section 11) ---------------------------------
-- Looks functions up and reads state only: no quest is selected or abandoned,
-- no data is requested and the list is neither moved nor redrawn.

local function CheckAbandonAPI()
    local questLog, item = C_QuestLog or {}, C_Item or {}
    local functions = {
        questLog.AbandonQuest or false,
        questLog.SetAbandonQuest or false,
        questLog.GetAbandonQuest or false,
        questLog.GetAbandonQuestItems or false,
        questLog.CanAbandonQuest or false,
        questLog.GetSelectedQuest or false,
        questLog.SetSelectedQuest or false,
        questLog.IsOnQuest or false,
        questLog.RequestLoadQuestByID or false,
        item.GetItemNameByID or false,
        item.GetItemIconByID or false,
        item.GetItemQualityByID or false,
        item.RequestLoadItemDataByID or false,
        StaticPopup_Visible or false,
    }
    for _, fn in ipairs(functions) do
        if type(fn) ~= "function" then return FAIL end
    end
    -- Without it Exclude Dungeons cannot wait for late quest data.
    return type(HaveQuestData) == "function" and PASS or WARN
end

-- Stand-ins for every client read that AM.Evaluate and FM.Classify make,
-- answering from synthetic facts. Returns the AM.api and FM.api stubs.
local function AbandonStubs(facts)
    local colors = { trivial = {}, standard = {}, difficult = {},
        verydifficult = {}, impossible = {} }
    local questLog = {
        IsQuestDisabledForSession = function(id) return facts[id].disabled == true end,
        CanAbandonQuest = function(id) return not facts[id].cannot end,
        IsFailed = function() return false end,
        IsComplete = function(id) return facts[id].completed == true end,
        ReadyForTurnIn = function() return false end,
        GetQuestTagInfo = function(id)
            if facts[id].tag then return { tagID = facts[id].tag } end
        end,
    }
    local abandon = {
        C_QuestLog = questLog,
        HaveQuestData = function(id) return not facts[id].unloaded end,
    }
    local filter = {
        C_QuestLog = questLog,
        C_PlayerInfo = { GetContentDifficultyQuestForPlayer = function(id) return id end },
        GetDifficultyColor = function(id) return colors[facts[id].color] end,
        QuestDifficultyColors = colors,
    }
    return abandon, filter
end

local function EvaluateSynthetic()
    local AM = core.AbandonModel
    local DUNGEON = 81

    local facts = {
        { watched = true, color = "difficult" },
        { color = "standard" },
        { watched = true, color = "standard", completed = true },
        { watched = true, color = "standard", tag = DUNGEON },
        { watched = true, color = "difficult", unloaded = true },
        { watched = true, color = "difficult", disabled = true },
        { watched = true, color = "difficult", cannot = true },
        { color = "standard", tag = DUNGEON },
    }
    -- More unwatched matches than the tracked quest limit allows.
    local beyond = EXPECTED_WATCH_CAP + 5
    for _ = 1, beyond do facts[#facts + 1] = { color = "trivial" } end

    AM.api, core.FilterModel.api = AbandonStubs(facts)

    local function Evaluate(active, filterMode, exclude, search)
        local snapshot = { all = {}, disabled = {} }
        for id, fact in ipairs(facts) do
            local list = fact.disabled and snapshot.disabled or snapshot.all
            list[#list + 1] = { questID = id, questLogIndex = id, title = "",
                difficultyLevel = 1, watched = fact.watched == true }
        end
        local ctx = AM.Context({
            active = active,
            excludeDungeons = exclude,
            HasActive = function() return next(active) ~= nil end,
            Mode = function() return filterMode end,
        })
        return AM.Evaluate(snapshot, search, ctx, 10)
    end

    local function Expect(what, result, targets, leftOut)
        local ids, left = {}, {}
        for _, quest in ipairs(result.targets) do ids[#ids + 1] = quest.questID end
        for _, entry in ipairs(result.leftOut) do
            left[#left + 1] = entry.quest.questID .. " " .. entry.reason
        end
        assert(table.concat(ids, ",") == targets, "targets " .. what)
        assert(table.concat(left, ",") == leftOut, "left out " .. what)
    end

    -- Manual mode: the checkboxes decide; completed quests are protected.
    Expect("manual", Evaluate({}, "or", false),
        "1,4,5", "3 completed,6 disabled,7 cannot")
    Expect("manual exclude", Evaluate({}, "or", true),
        "1", "3 completed,4 dungeon,5 waiting,6 disabled,7 cannot")

    -- Filter mode: the matches decide, tracked or not.
    local either = { green = true, yellow = true }
    Expect("or", Evaluate(either, "or", false),
        "1,2,4,5,8", "3 completed,6 disabled,7 cannot")
    Expect("or exclude", Evaluate(either, "or", true),
        "1,2", "3 completed,5 waiting,6 disabled,7 cannot")
    local done = { green = true, completed = true }
    Expect("or completed", Evaluate(done, "or", false), "2,3,4,8", "")
    Expect("and completed", Evaluate(done, "and", false), "3", "")
    Expect("and completed exclude", Evaluate(done, "and", true), "3", "")
    assert(#Evaluate({ grey = true }, "or", false).targets == beyond, "beyond the cap")

    local search = { active = true, Matches = function(_, q) return q.questID == 1 end }
    Expect("search", Evaluate({}, "or", false, search), "1", "")
end

-- Synthetic quests only. Both client tables are stubbed for the duration and
-- restored whatever happens.
local function CheckAbandonModel()
    local AM, FM = core.AbandonModel, core.FilterModel
    local abandonAPI, filterAPI = AM.api, FM.api
    local ok, err = pcall(EvaluateSynthetic)
    AM.api, FM.api = abandonAPI, filterAPI
    if not ok then error(err, 0) end
    return PASS
end

-- The live targets under the current filters and search. Reads only.
local function EvaluateLive()
    local AM = core.AbandonModel
    local snapshot, search = core.Model:Build(), core.Model:Search()
    local ctx = AM.Context(core.Filters)
    return AM.Evaluate(snapshot, search, ctx, UnitLevel("player"))
end

-- The targets line with its three values still open, for when there are none.
local TARGETS_UNKNOWN = (L.TEST_ABANDON_TARGETS:gsub("%%d", "%%s")):format("?", "?", "?")

-- Informational.
local function CheckAbandonTargets()
    local result = EvaluateLive()
    return PASS, L.TEST_ABANDON_TARGETS:format(result.mode, #result.targets, #result.leftOut)
end

local function CheckAbandonButton()
    local bulk, abandon = core.Bulk, core.Abandon
    -- enabled is false only with the kill switch: there is no button on purpose.
    if not (abandon.enabled and bulk and bulk.strip and LogOpen()) then return SKIP end

    local button, strip = abandon.button, bulk.strip
    if not button then return FAIL end

    local want = #EvaluateLive().targets >= 1 and bulk.extraApplied == bulk.abandonRow
    if button:IsShown() ~= want then return FAIL end

    local point, rel, relPoint, x, y = button:GetPoint(1)
    if not (point == "TOP" and rel == strip and relPoint == "BOTTOM"
        and Near(x, 0) and Near(y, -BUTTON_GAP)) then
        return FAIL
    end
    if not want then return PASS end -- a hidden button has no row to fit in

    local ornament = QuestScrollFrame.BorderFrame and QuestScrollFrame.BorderFrame.TopDetail
    local top, bottom = button:GetTop(), button:GetBottom()
    local stripBottom, ornamentTop = strip:GetBottom(), ornament and ornament:GetTop()
    if not (top and bottom and stripBottom and ornamentTop) then return WARN end
    if top > stripBottom - BUTTON_GAP + 0.5 or bottom < ornamentTop - 0.1 then return FAIL end
    return PASS
end

local function CheckAbandonRun()
    return core.AbandonRun:IsActive() and WARN or PASS
end

local CHECKS = {
    { L.TEST_DB_SHAPE, CheckDB },
    { L.TEST_CVAR_EXISTS, CheckCVarExists },
    { L.TEST_CVAR_CONSISTENT, CheckCVarConsistent },
    { L.TEST_GEAR_MENU, CheckGearMenu },
    { L.TEST_GEAR_ROWS, CheckGearRows },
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
    { L.TEST_FILTER_API, CheckFilterAPI },
    { L.TEST_FILTER_HOOKS, CheckFilterHooks },
    { L.TEST_FILTER_MODEL, CheckFilterModel },
    { L.TEST_FILTER_EXCLUDE, CheckFilterExclude },
    { L.TEST_FILTER_LEVEL, CheckFilterLevel },
    { L.TEST_FILTER_ICON, CheckFilterIcon },
    { L.TEST_FILTER_COUNTS:format("?"), CheckFilterCounts },
    { L.TEST_OPTIONS, CheckOptions },
    { L.TEST_ABANDON_API, CheckAbandonAPI },
    { L.TEST_ABANDON_MODEL, CheckAbandonModel },
    { TARGETS_UNKNOWN, CheckAbandonTargets },
    { L.TEST_ABANDON_BUTTON, CheckAbandonButton },
    { L.TEST_ABANDON_RUN, CheckAbandonRun },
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
    local okState, stateBefore = pcall(SnapshotFilterState)
    local okSelection, selectionBefore = pcall(SnapshotSelection)

    for _, entry in ipairs(CHECKS) do
        RunCheck(entry[1], entry[2])
    end

    -- After every other check: filters and saved settings were left alone.
    RunCheck(L.TEST_FILTER_STATE_UNCHANGED, function()
        if not okState then error(stateBefore, 0) end
        return SnapshotFilterState() == stateBefore and PASS or FAIL
    end)

    RunCheck(L.TEST_ABANDON_SELECTION, function()
        if not okSelection then error(selectionBefore, 0) end
        return SnapshotSelection() == selectionBefore and PASS or FAIL
    end)

    -- Must stay last: proves the run left tracked quests alone.
    RunCheck(L.TEST_WATCHES_UNCHANGED, function()
        if not okBefore then error(before, 0) end
        return SnapshotWatches() == before and PASS or FAIL
    end)

    core:Print(L.TEST_SUMMARY:format(counts[PASS], counts[WARN], counts[FAIL]))
    return counts[FAIL] == 0
end

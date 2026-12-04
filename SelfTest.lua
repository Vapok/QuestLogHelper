local _, core = ...

-- /qlh test (AD-01 section 8). Strictly read-only: no CVar writes, no tracking
-- or quest log setters.

local L = core.L

local ST = {}
core.SelfTest = ST

local CVAR = "autoQuestWatch"
local EXPECTED_WATCH_CAP = 25

local PASS, WARN, FAIL = L.TEST_PASS, L.TEST_WARN, L.TEST_FAIL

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

local CHECKS = {
    { L.TEST_DB_SHAPE, CheckDB },
    { L.TEST_CVAR_EXISTS, CheckCVarExists },
    { L.TEST_CVAR_CONSISTENT, CheckCVarConsistent },
    { L.TEST_GEAR_MENU, CheckGearMenu },
    { L.TEST_WATCH_CAP:format("?"), CheckWatchCap },
    { L.TEST_GLOBALS, CheckGlobals },
}

-- Runner -----------------------------------------------------------------

function ST:Run()
    local counts = { [PASS] = 0, [WARN] = 0, [FAIL] = 0 }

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

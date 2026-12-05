local addonName, core = ...

local L = core.L
local SCHEMA_VERSION = 2

local db

-- SavedVariables ---------------------------------------------------------

-- Rebuilds QuestLogHelperDB from validated fields only; unknown keys are dropped.
-- The filter mode is saved, but active filters last for the session only.
function core:ValidateDB()
    local old = type(QuestLogHelperDB) == "table" and QuestLogHelperDB or {}
    local oldCVar = type(old.cvar) == "table" and old.cvar or {}

    local new = {
        schemaVersion = SCHEMA_VERSION,
        suppressAutoTrack = false, -- Auto-Track ON by default (QLH-009); a saved boolean always wins
        cvar = { owned = false },
        filterMode = "or",
    }

    if type(old.suppressAutoTrack) == "boolean" then
        new.suppressAutoTrack = old.suppressAutoTrack
    end
    if type(oldCVar.owned) == "boolean" then
        new.cvar.owned = oldCVar.owned
    end
    if oldCVar.prior == "0" or oldCVar.prior == "1" then
        new.cvar.prior = oldCVar.prior
    else
        new.cvar.owned = false -- nothing safe to restore
    end
    if old.filterMode == "or" or old.filterMode == "and" then
        new.filterMode = old.filterMode
    end

    QuestLogHelperDB = new
    db = new
    core.db = new
end

-- Output -----------------------------------------------------------------

function core:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(L.CHAT_PREFIX .. tostring(msg))
end

local function PrintLine(text)
    if core.autoTrackUnavailable then
        text = text .. L.UNAVAILABLE_SUFFIX
    end
    core:Print(text)
end

local function PrintUsage()
    core:Print(L.USAGE)
end

local function PrintStatus()
    PrintLine(db.suppressAutoTrack and L.STATUS_OFF or L.STATUS_ON)
    if core.autoTrackUnavailable then
        core:Print(L.UNAVAILABLE_FAIL)
    end
    PrintUsage()
end

-- Slash command ----------------------------------------------------------

local function SetSuppressed(on)
    if core.AutoTrack then
        core.AutoTrack:SetSuppressed(on)
    end
    PrintLine(db.suppressAutoTrack and L.SET_OFF or L.SET_ON)
end

local function HandleSlash(msg)
    local command, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")

    if command == "" or command == "help" then
        PrintStatus()
    elseif command == "autotrack" and arg == "off" then
        SetSuppressed(true)
    elseif command == "autotrack" and arg == "on" then
        SetSuppressed(false)
    elseif command == "autotrack" and arg == "" then
        SetSuppressed(not db.suppressAutoTrack)
    elseif command == "test" then
        if core.SelfTest then
            core.SelfTest:Run()
        else
            core:Print(L.TEST_NOT_LOADED)
        end
    else
        PrintUsage()
    end
end

SLASH_QUESTLOGHELPER1 = "/qlh"
SlashCmdList["QUESTLOGHELPER"] = HandleSlash

-- Events -----------------------------------------------------------------

core.events = {}

function core.events.ADDON_LOADED(name)
    if name ~= addonName then return end
    core:ValidateDB()
    core.eventFrame:UnregisterEvent("ADDON_LOADED")
end

function core.events.PLAYER_LOGIN()
    if core.AutoTrack then
        core.AutoTrack:Apply()
    end
    if core.GearMenu then
        core.GearMenu:Init()
    end
end

function core.events.PLAYER_LOGOUT()
    if core.AutoTrack then
        core.AutoTrack:OnLogout()
    end
end

function core.events.CVAR_UPDATE(name, value)
    if core.AutoTrack and db then
        core.AutoTrack:OnCVarUpdate(name, value)
    end
end

-- AutoTrack sets core.applyPending when a CVar write fails in combat.
function core.events.PLAYER_REGEN_ENABLED()
    if core.applyPending and core.AutoTrack then
        core.applyPending = nil
        core.AutoTrack:Apply()
    end
end

core.eventFrame = CreateFrame("Frame")
core.eventFrame:SetScript("OnEvent", function(_, event, ...)
    local handler = core.events[event]
    if handler then
        handler(...)
    end
end)
for event in pairs(core.events) do
    core.eventFrame:RegisterEvent(event)
end

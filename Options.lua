local _, core = ...

-- Native Options > AddOns panel (AD-03 section 8). Both controls are proxy
-- settings: the values stay in QuestLogHelperDB, and the panel only reads and
-- writes them through the getters and setters below.

local L = core.L

local Options = {}
core.Options = Options

local VAR_AUTO, VAR_MODE = "QLH_AUTO_TRACK_QUESTS", "QLH_FILTER_MODE"

local WHITE, ORANGE, RED = "ffffffff", "ffff8c40", "ffff4040"

local function Colored(color, text)
    return "|c" .. color .. text .. "|r"
end

-- Built each time the tooltip is shown, so it follows CVar availability.
local function AutoTooltip()
    local lines = {
        Colored(WHITE, L.OPT_AUTOTRACK_TIP),
        Colored(ORANGE, L.OPT_AUTOTRACK_TIP_FILTERS),
    }
    if core.autoTrackUnavailable then
        lines[#lines + 1] = Colored(RED, L.GEAR_TOOLTIP_UNAVAILABLE)
    end
    return table.concat(lines, "\n")
end

-- Checked means Auto-Track is ON, the inverse of the stored setting.
local function GetAutoTrack()
    return not core.db.suppressAutoTrack
end

local function SetAutoTrack(value)
    Options.inSetter = true -- the panel already shows this value
    local done, err = pcall(core.AutoTrack.SetSuppressed, core.AutoTrack, not value)
    Options.inSetter = false
    if not done then error(err, 0) end
end

local function GetMode()
    return core.db.filterMode
end

local function SetMode(value)
    Options.inSetter = true -- the panel already shows this value
    local done, err = pcall(Options.SetMode, Options, value)
    Options.inSetter = false
    if not done then error(err, 0) end
end

local function ModeOptions()
    local container = Settings.CreateControlTextContainer()
    container:Add("or", L.MODE_OR, L.OPT_OR_TIP)
    container:Add("and", L.MODE_AND, L.OPT_AND_TIP)
    return container:GetData()
end

-- Refreshes the panel after the gear menu or /qlh changed a setting. Skipped
-- inside the panel's own setters, which already show the value.
local function Notify(variable)
    if not Options.inSetter and Options.category then
        Settings.NotifyUpdate(variable)
    end
end

-- A changed mode turns all filters off; no watch is changed. Used by the panel
-- and the gear menu (QLH-011).
function Options:SetMode(value)
    if value ~= "or" and value ~= "and" then return end
    if core.db.filterMode == value then return end
    core.db.filterMode = value
    if core.Filters then core.Filters:Clear("mode") end
    Notify(VAR_MODE)
end

function Options:NotifyAutoTrack()
    Notify(VAR_AUTO)
end

local function Build()
    assert(type(Settings.NotifyUpdate) == "function")

    local category = Settings.RegisterVerticalLayoutCategory(L.OPTIONS_CATEGORY)

    local auto = Settings.RegisterProxySetting(category, VAR_AUTO, Settings.VarType.Boolean,
        L.GEAR_LABEL, true, GetAutoTrack, SetAutoTrack)
    local autoControl = Settings.CreateCheckbox(category, auto, AutoTooltip)
    autoControl:AddModifyPredicate(function() return not core.autoTrackUnavailable end)

    local mode = Settings.RegisterProxySetting(category, VAR_MODE, Settings.VarType.String,
        L.OPT_MODE_LABEL, "or", GetMode, SetMode)
    Settings.CreateDropdown(category, mode, ModeOptions, L.OPT_MODE_TOOLTIP)

    Settings.RegisterAddOnCategory(category)
    return category
end

-- Registers once per session. Without the Settings API the rest of the addon
-- keeps working.
function Options:Register()
    if self.registered then return end
    self.registered = true

    local done, category = pcall(Build)
    if done then
        self.category = category
    else
        self.unavailable = true
        core:Print(L.OPTIONS_UNAVAILABLE)
    end
end

-- PLAYER_LOGIN runs after ADDON_LOADED has validated the saved settings.
local previous = core.events.PLAYER_LOGIN
core.events.PLAYER_LOGIN = function(...)
    if previous then previous(...) end
    Options:Register()
end
core.eventFrame:RegisterEvent("PLAYER_LOGIN")

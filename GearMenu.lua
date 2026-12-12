local _, core = ...

-- Adds "Auto-Track Quests" and "AND Filter Mode" to the quest log gear menu,
-- below the native "Show Quest Objectives" row (AD-01 section 6,
-- ux_design_spec.md section 6; AD-08 for the Filter Mode row).

local L = core.L

local GM = {}
core.GearMenu = GM

local TAG = "MENU_QUEST_MAP_FRAME_SETTINGS"

-- Checked means Auto-Track is ON, the inverse of the stored setting.
local function IsSelected()
    return not core.db.suppressAutoTrack
end

local function SetSelected()
    core.AutoTrack:SetSuppressed(not core.db.suppressAutoTrack)
end

-- Checked means Filter Mode AND (QLH-011). Read live on every init and redraw.
local function IsModeSelected()
    return core.db.filterMode == "and"
end

-- Same rule as the Options panel: a changed mode clears active filters.
local function SetModeSelected()
    core.Options:SetMode(IsModeSelected() and "or" or "and")
end

-- Reads the live state every time the tooltip is shown.
function GM.BuildTooltip(tooltip)
    GameTooltip_SetTitle(tooltip, L.GEAR_TOOLTIP_TITLE)

    if core.autoTrackUnavailable then
        GameTooltip_AddErrorLine(tooltip, L.GEAR_TOOLTIP_UNAVAILABLE, true)
    elseif IsSelected() then
        GameTooltip_AddNormalLine(tooltip, L.GEAR_TOOLTIP_CHECKED_STATE, true)
        GameTooltip_AddInstructionLine(tooltip, L.GEAR_TOOLTIP_CHECKED_ACTION, true)
    else
        GameTooltip_AddNormalLine(tooltip, L.GEAR_TOOLTIP_UNCHECKED_STATE, true)
        GameTooltip_AddInstructionLine(tooltip, L.GEAR_TOOLTIP_UNCHECKED_ACTION, true)
    end
end

-- Reads the live mode and filters every time the tooltip is shown.
function GM.BuildModeTooltip(tooltip)
    GameTooltip_SetTitle(tooltip, L.GEAR_MODE_LABEL)
    if IsModeSelected() then
        GameTooltip_AddNormalLine(tooltip, L.GEAR_MODE_AND_STATE, true)
        GameTooltip_AddInstructionLine(tooltip, L.GEAR_MODE_AND_ACTION, true)
    else
        GameTooltip_AddNormalLine(tooltip, L.GEAR_MODE_OR_STATE, true)
        GameTooltip_AddInstructionLine(tooltip, L.GEAR_MODE_OR_ACTION, true)
    end
    if core.Filters and core.Filters:HasActive() then
        GameTooltip_AddNormalLine(tooltip, L.GEAR_MODE_CLEARS, true)
    end
end

-- Runs on every generation of the menu; Blizzard rebuilds it from scratch each time.
function GM.AddRows(_, rootDescription)
    local checkbox = rootDescription:CreateCheckbox(L.GEAR_LABEL, IsSelected, SetSelected)
    checkbox:SetTooltip(GM.BuildTooltip)
    if core.autoTrackUnavailable then
        checkbox:SetEnabled(false)
    end

    -- Always enabled: no CVar dependency (QLH-011 R4).
    local mode = rootDescription:CreateCheckbox(L.GEAR_MODE_LABEL, IsModeSelected, SetModeSelected)
    mode:SetTooltip(GM.BuildModeTooltip)
end

-- Registers once. Without Menu.ModifyMenu, /qlh still works and /qlh test warns.
function GM:Init()
    if self.handle or not (Menu and Menu.ModifyMenu) then return end
    self.handle = Menu.ModifyMenu(TAG, GM.AddRows)
end

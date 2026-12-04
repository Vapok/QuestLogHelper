local _, core = ...

-- Adds "Auto-Track Quests" to the quest log gear menu, below the native
-- "Show Quest Objectives" row (AD-01 section 6, ux_design_spec.md section 6).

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

-- Reads the live state every time the tooltip is shown.
function GM.BuildTooltip(tooltip)
    GameTooltip_SetTitle(tooltip, L.GEAR_TOOLTIP_TITLE)

    if core.autoTrackUnavailable then
        GameTooltip_AddErrorLine(tooltip, L.GEAR_TOOLTIP_UNAVAILABLE, true)
    elseif IsSelected() then
        GameTooltip_AddNormalLine(tooltip, L.GEAR_TOOLTIP_CHECKED_STATE, true)
        GameTooltip_AddNormalLine(tooltip, L.GEAR_TOOLTIP_CHECKED_NOTE, true)
        GameTooltip_AddInstructionLine(tooltip, L.GEAR_TOOLTIP_CHECKED_ACTION, true)
    else
        GameTooltip_AddNormalLine(tooltip, L.GEAR_TOOLTIP_UNCHECKED_STATE, true)
        GameTooltip_AddNormalLine(tooltip, L.GEAR_TOOLTIP_UNCHECKED_NOTE, true)
        GameTooltip_AddInstructionLine(tooltip, L.GEAR_TOOLTIP_UNCHECKED_ACTION, true)
    end

    GameTooltip_AddDisabledLine(tooltip, L.GEAR_TOOLTIP_FOOTER, true)
end

-- Runs on every generation of the menu; Blizzard rebuilds it from scratch each time.
local function AddRow(_, rootDescription)
    local checkbox = rootDescription:CreateCheckbox(L.GEAR_LABEL, IsSelected, SetSelected)
    checkbox:SetTooltip(GM.BuildTooltip)
    if core.autoTrackUnavailable then
        checkbox:SetEnabled(false)
    end
end

-- Registers once. Without Menu.ModifyMenu, /qlh still works and /qlh test warns.
function GM:Init()
    if self.handle or not (Menu and Menu.ModifyMenu) then return end
    self.handle = Menu.ModifyMenu(TAG, AddRow)
end

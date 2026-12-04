local _, core = ...

-- Filter icon on the header strip and its hover menu (AD-03 sections 7.1 to
-- 7.4). Every frame here is addon-owned and unnamed. Hovering only opens and
-- closes frames and shows tooltips; only a row click changes a filter. The
-- shared menu manager is read, never driven.

local L = core.L
local FM = core.FilterModel
local Filters = core.Filters
local Bulk = core.Bulk

local TEX = "Interface\\AddOns\\QuestLogHelper\\Media\\Textures\\"
local TURNIN_ICON = "Interface\\GossipFrame\\ActiveQuestIcon"
local ROW_HIGHLIGHT = "Interface\\QuestFrame\\UI-QuestTitleHighlight"

local ICON_SIZE, ICON_X = 20, 281        -- CENTER from the strip's LEFT
local PRESSED_SHADE = 0.68

local MIN_WIDTH, MAX_WIDTH, MENU_HEIGHT = 160, 240, 150
local LABEL_X, LABEL_GAP, CUE_SPACE = 28, 8, 32
local ROW_INSET, ROW_HEIGHT = 4, 20
local ROW_Y = { completed = 18, green = 45, yellow = 65, orange = 85, red = 105, below = 132 }
local SEPARATOR_Y = { 31.5, 118.5 }
local SCREEN_ROOM = 14 + 320             -- item tooltip gap and width

local OPEN_DELAY, CLOSE_DELAY = 0.10, 0.20
local ICON_OVER = { 1, -1, -1, 1 }       -- IsMouseOver offsets: the hit rect
local MENU_OVER = { 3, -3, -16, 10 }     -- the art, plus the 16 u pointer bridge

local COLOR_TITLE = { 1, 1, 1 }                            -- #FFFFFF
local COLOR_REASON = { 1, 64 / 255, 64 / 255 }             -- #FF4040
local COLOR_DISABLED = { 150 / 255, 150 / 255, 150 / 255 } -- #969696
local COLOR_ROW_DISABLED = { 118 / 255, 118 / 255, 118 / 255 } -- #767676
local COLOR_SEPARATOR = { 78 / 255, 63 / 255, 45 / 255 }   -- #4E3F2D

local FilterMenu = { rows = {} }
core.FilterMenu = FilterMenu

local inCombat = false        -- InCombatLockdown() lags PLAYER_REGEN_DISABLED
local openAt, closeAt         -- pending hover timers, in GetTime() seconds
local hoveredRow              -- the row whose tooltip is wanted

-- Whether the dormant combat fallback (AD-03 section 9) applies right now.
local function Blocked()
    return not Filters.filtersInCombat and (inCombat or InCombatLockdown()) and true or false
end

local function NativeMenuOpen()
    local manager = Menu and Menu.GetManager and Menu.GetManager()
    return manager and manager:IsAnyMenuOpen() and true or false
end

local function IsOver(region, offsets)
    return region:IsMouseOver(unpack(offsets))
end

local function Name(key)
    return L["FILTER_NAME_" .. key:upper()]
end

-- Tooltips ----------------------------------------------------------------

local function AddLine(text, color)
    GameTooltip:AddLine(text, color[1], color[2], color[3], true)
end

local function OwnsTooltip(owner)
    return owner ~= nil and GameTooltip:IsOwned(owner)
end

local function HideOwnTooltips()
    hoveredRow = nil
    if OwnsTooltip(FilterMenu.button) or OwnsTooltip(FilterMenu.menu) then
        GameTooltip:Hide()
    end
end

local function ShowIconTooltip()
    local button = FilterMenu.button
    local blocked = Blocked()
    local color = blocked and COLOR_DISABLED or COLOR_TITLE

    GameTooltip:SetOwner(button, "ANCHOR_NONE")
    GameTooltip:SetPoint("TOPRIGHT", button, "BOTTOMLEFT")
    GameTooltip:SetText(L.FILTER_TITLE, color[1], color[2], color[3])
    if blocked then
        AddLine(L.FILTER_COMBAT_1, COLOR_REASON)
        AddLine(L.FILTER_COMBAT_2, COLOR_TITLE)
    end
    GameTooltip:Show()
end

local function ShowRowTooltip(row)
    local menu = FilterMenu.menu

    GameTooltip:SetOwner(menu, "ANCHOR_NONE")
    local right = menu:GetRight()
    local scale = menu:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if right and (right + SCREEN_ROOM) * scale > UIParent:GetRight() then
        GameTooltip:SetPoint("TOPRIGHT", menu, "TOPLEFT", -14, 0)
    else
        GameTooltip:SetPoint("TOPLEFT", menu, "TOPRIGHT", 14, 0)
    end
    GameTooltip:SetText(Name(row.key), COLOR_TITLE[1], COLOR_TITLE[2], COLOR_TITLE[3])

    local definition = L["FILTER_DEF_" .. row.key:upper()]
    if row.key == "below" then
        definition = definition:format(UnitLevel("player"))
    end
    AddLine(definition, COLOR_TITLE)
    if Blocked() then
        AddLine(L.FILTER_COMBAT_1, COLOR_REASON)
        AddLine(L.FILTER_COMBAT_2, COLOR_TITLE)
    end
    GameTooltip:Show()
end

-- Icon and rows -----------------------------------------------------------

local function PlaceIcon(button, dx, dy)
    button.Icon:SetPoint("TOPLEFT", button, "TOPLEFT", dx, dy)
    button.Icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", dx, dy)
end

local function SetPressed(button, pressed)
    local shade = pressed and PRESSED_SHADE or 1
    button.Icon:SetVertexColor(shade, shade, shade)
    PlaceIcon(button, pressed and 1 or 0, pressed and -1 or 0)
end

local function RefreshIcon(blocked)
    local button = FilterMenu.button
    local art = Filters:HasActive() and "qlh_filter_active" or "qlh_filter"
    button.Icon:SetTexture(TEX .. art)
    if blocked then
        SetPressed(button, false)
        button:Disable()
    else
        button:Enable()
    end
    button.Icon:SetDesaturated(blocked)
    button.Icon:SetAlpha(blocked and 0.5 or 1)
    button.Glow:SetAlpha(blocked and 0 or 1)
end

-- Two states only: the box, plus the check mark while the filter is on.
-- Difficulty colours are read from the client's table every time.
local function RefreshRow(row, blocked)
    local difficulty = FM.COLORS[row.key]
    local r, g, b = 1, 1, 1
    if difficulty then
        local color = QuestDifficultyColors[difficulty]
        r, g, b = color.r, color.g, color.b
    end
    if blocked then
        r, g, b = unpack(COLOR_ROW_DISABLED)
    end

    row.Check:SetShown(Filters:IsActive(row.key))
    row.Box:SetDesaturated(blocked)
    row.Label:SetTextColor(r, g, b)
    if row.Swatch then
        row.Swatch:SetColorTexture(r, g, b)
    end
    if row.Cue then
        local shade = blocked and COLOR_ROW_DISABLED[1] or 1
        row.Cue:SetDesaturated(blocked)
        row.Cue:SetVertexColor(shade, shade, shade)
    end
    if row.CueText then
        if blocked then
            row.CueText:SetTextColor(unpack(COLOR_ROW_DISABLED))
        else
            row.CueText:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
        end
    end
end

-- Redraws the icon, the checks and any visible tooltip of ours in place.
function FilterMenu:Refresh()
    if not self.button then return end
    local blocked = Blocked()
    RefreshIcon(blocked)
    for _, row in ipairs(self.rows) do
        RefreshRow(row, blocked)
    end

    if OwnsTooltip(self.button) then
        ShowIconTooltip()
    elseif hoveredRow and OwnsTooltip(self.menu) then
        ShowRowTooltip(hoveredRow)
    end
end

-- Hover lifecycle ---------------------------------------------------------

local OnUpdate

local function StartDriver()
    FilterMenu.driver:SetScript("OnUpdate", OnUpdate)
end

local function StopDriver()
    openAt, closeAt = nil, nil
    FilterMenu.driver:SetScript("OnUpdate", nil)
end

function FilterMenu:Close()
    if not self.menu then return end
    StopDriver()
    self.menu:Hide()
    self.button:UnlockHighlight()
    HideOwnTooltips()
end

-- Width follows the longest label; beyond the maximum, labels are truncated.
local function LayoutWidth()
    local longest = 0
    for _, row in ipairs(FilterMenu.rows) do
        longest = math.max(longest, row.Label:GetUnboundedStringWidth())
    end
    local width = math.ceil(LABEL_X + longest + LABEL_GAP + CUE_SPACE)
    width = math.min(math.max(width, MIN_WIDTH), MAX_WIDTH)

    FilterMenu.menu:SetSize(width, MENU_HEIGHT)
    for _, row in ipairs(FilterMenu.rows) do
        row:SetWidth(width - 2 * ROW_INSET)
        row.Label:SetWidth(width - LABEL_X - CUE_SPACE)
    end
    return width
end

-- Beside the log; below the icon if that would pass the right screen edge.
local function AnchorMenu(width)
    local button, menu = FilterMenu.button, FilterMenu.menu
    local right = button:GetRight()
    local scale = button:GetEffectiveScale() / UIParent:GetEffectiveScale()

    menu:ClearAllPoints()
    if right and (right + 16 + width + 10) * scale > UIParent:GetRight() then
        menu:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", -10, -5)
    else
        menu:SetPoint("TOPLEFT", button, "TOPRIGHT", 16, -1)
    end
end

function FilterMenu:Open()
    local menu = self.menu
    if not menu or menu:IsShown() or not self.button:IsVisible() or NativeMenuOpen() then
        return
    end
    openAt, closeAt = nil, nil
    AnchorMenu(LayoutWidth())
    menu:Show()
    self.button:LockHighlight()
    self:Refresh()
    StartDriver()
end

-- Runs only while an open is pending or the menu is shown.
function OnUpdate()
    local button, menu = FilterMenu.button, FilterMenu.menu

    if menu:IsShown() then
        if NativeMenuOpen() then
            FilterMenu:Close()
        elseif IsOver(button, ICON_OVER) or IsOver(menu, MENU_OVER) then
            closeAt = nil
        else
            closeAt = closeAt or GetTime() + CLOSE_DELAY
            if GetTime() >= closeAt then FilterMenu:Close() end
        end
    elseif not openAt or NativeMenuOpen() or not IsOver(button, ICON_OVER) then
        StopDriver()
    elseif GetTime() >= openAt then
        FilterMenu:Open()
    end
end

local function OnIconEnter()
    ShowIconTooltip()
    if FilterMenu.menu:IsShown() or NativeMenuOpen() then return end
    openAt = GetTime() + OPEN_DELAY
    StartDriver()
end

local function OnIconLeave(button)
    if OwnsTooltip(button) then GameTooltip:Hide() end
end

-- A left click skips the open delay. It never closes and never changes tracking.
local function OnIconClick(_, mouseButton)
    if mouseButton == "LeftButton" then FilterMenu:Open() end
end

local function OnIconMouseDown(button, mouseButton)
    if mouseButton == "LeftButton" and button:IsEnabled() then
        SetPressed(button, true)
    end
end

local function OnIconHide(button)
    SetPressed(button, false)
    FilterMenu:Close()
end

local function OnRowEnter(row)
    hoveredRow = row
    ShowRowTooltip(row)
end

local function OnRowLeave(row)
    if hoveredRow ~= row then return end
    hoveredRow = nil
    if OwnsTooltip(FilterMenu.menu) then GameTooltip:Hide() end
end

-- The menu stays open.
local function OnRowClick(row, mouseButton)
    if mouseButton ~= "LeftButton" or Blocked() then return end
    Filters:Toggle(row.key)
    FilterMenu:Refresh()
end

-- Construction ------------------------------------------------------------

local function CreateIcon(strip)
    local b = CreateFrame("Button", nil, strip)
    b:SetSize(ICON_SIZE, ICON_SIZE)
    b:SetPoint("CENTER", strip, "LEFT", ICON_X, 0)
    b:SetHitRectInsets(-1, -1, -1, -1)
    b:SetFrameLevel(strip:GetFrameLevel() + 2)
    b:RegisterForClicks("AnyUp")
    b:SetMotionScriptsWhileDisabled(true)

    b.Icon = b:CreateTexture(nil, "ARTWORK")
    PlaceIcon(b, 0, 0)

    b.Glow = b:CreateTexture(nil, "HIGHLIGHT")
    b.Glow:SetAllPoints()
    b.Glow:SetTexture(TEX .. "qlh_filter_hover")
    b.Glow:SetBlendMode("ADD")

    b:SetScript("OnEnter", OnIconEnter)
    b:SetScript("OnLeave", OnIconLeave)
    b:SetScript("OnClick", OnIconClick)
    b:SetScript("OnMouseDown", OnIconMouseDown)
    b:SetScript("OnMouseUp", function(self) SetPressed(self, false) end)
    b:SetScript("OnHide", OnIconHide)
    return b
end

local function CreateMenu(strip)
    local m = CreateFrame("Frame", nil, strip) -- hides with the list
    m:SetFrameStrata("FULLSCREEN_DIALOG")
    m:SetToplevel(true)
    m:EnableMouse(true) -- gaps never click through to the map
    m:SetClampedToScreen(true)
    m:SetClampRectInsets(-10, 10, 3, -3)
    m:SetSize(MIN_WIDTH, MENU_HEIGHT)
    m:Hide()

    m.Bg = m:CreateTexture(nil, "BACKGROUND")
    m.Bg:SetAtlas("common-dropdown-bg")
    m.Bg:SetPoint("TOPLEFT", m, "TOPLEFT", -10, 3)
    m.Bg:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", 10, -3)
    m.Bg:SetAlpha(0.925)

    m.Separators = {}
    for i, y in ipairs(SEPARATOR_Y) do
        local line = m:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(unpack(COLOR_SEPARATOR))
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", m, "TOPLEFT", 12, -(y - 0.5))
        line:SetPoint("TOPRIGHT", m, "TOPRIGHT", -12, -(y - 0.5))
        m.Separators[i] = line
    end

    m:SetScript("OnHide", function() FilterMenu:Close() end)
    return m
end

-- The turn-in icon, or a gold "?" if the client cannot load it.
local function CreateTurnInCue(row)
    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("CENTER", row, "RIGHT", -12, 0)
    if icon:SetTexture(TURNIN_ICON) ~= false then
        row.Cue = icon
        return
    end
    icon:Hide()
    row.CueText = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.CueText:SetPoint("CENTER", row, "RIGHT", -12, 0)
    row.CueText:SetText("?")
end

local function CreateRow(menu, key)
    local row = CreateFrame("Button", nil, menu)
    row.key = key
    row:SetSize(MIN_WIDTH - 2 * ROW_INSET, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", menu, "TOPLEFT", ROW_INSET, -(ROW_Y[key] - ROW_HEIGHT / 2))
    row:RegisterForClicks("AnyUp")

    row.Box = row:CreateTexture(nil, "ARTWORK")
    row.Box:SetAtlas("common-dropdown-ticksquare")
    row.Box:SetSize(17, 17)
    row.Box:SetPoint("CENTER", row, "LEFT", 16 - ROW_INSET, 0)

    row.Check = row:CreateTexture(nil, "OVERLAY")
    row.Check:SetAtlas("common-dropdown-icon-checkmark-yellow", true)
    row.Check:SetPoint("CENTER", row.Box, "CENTER", 2, 1)

    row.Label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.Label:SetPoint("LEFT", row, "LEFT", LABEL_X - ROW_INSET, 0)
    row.Label:SetJustifyH("LEFT")
    row.Label:SetWordWrap(false)
    row.Label:SetMaxLines(1)
    row.Label:SetText(Name(key))

    if key == "completed" then
        CreateTurnInCue(row)
    elseif FM.COLORS[key] then
        row.Swatch = row:CreateTexture(nil, "ARTWORK")
        row.Swatch:SetSize(10, 10)
        row.Swatch:SetPoint("CENTER", row, "RIGHT", -12, 0)
    end

    row.Highlight = row:CreateTexture(nil, "HIGHLIGHT")
    row.Highlight:SetTexture(ROW_HIGHLIGHT)
    row.Highlight:SetBlendMode("ADD")
    row.Highlight:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -2)
    row.Highlight:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 2)

    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", OnRowLeave)
    row:SetScript("OnClick", OnRowClick)
    return row
end

-- Builds the icon and menu once the header strip exists. Without a strip there
-- is no filter menu.
function FilterMenu:Ensure()
    local strip = Bulk.strip
    if self.button or not strip then return end

    -- The icon is a child of the strip, so its OnHide covers the strip and the
    -- whole quest list going away.
    self.button = CreateIcon(strip)
    self.driver = CreateFrame("Frame", nil, self.button) -- stops when it hides
    self.menu = CreateMenu(strip)
    for i, key in ipairs(FM.KEYS) do
        self.rows[i] = CreateRow(self.menu, key)
    end

    Filters.onChange = function() FilterMenu:Refresh() end
    self:Refresh()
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

Chain("PLAYER_LOGIN", function() FilterMenu:Ensure() end)

Chain("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    if not Filters.filtersInCombat then FilterMenu:Refresh() end
end)

-- Also builds the icon after a strip layout that combat deferred.
Chain("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    FilterMenu:Ensure()
    if not Filters.filtersInCombat then FilterMenu:Refresh() end
end)

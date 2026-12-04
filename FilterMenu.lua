local _, core = ...

-- Filter icon on the header strip and its hover menu (AD-03 sections 7.1 to
-- 7.4). Every frame here is addon-owned and unnamed. Hovering only opens and
-- closes frames and shows tooltips; only a row click changes a filter. The
-- shared menu manager is read, never driven.

local L = core.L
local FM = core.FilterModel
local Filters = core.Filters
local Bulk = core.Bulk
local Model = core.Model

local TEX = "Interface\\AddOns\\QuestLogHelper\\Media\\Textures\\"
local TURNIN_ICON = "Interface\\GossipFrame\\ActiveQuestIcon"
local ROW_HIGHLIGHT = "Interface\\QuestFrame\\UI-QuestTitleHighlight"

local ICON_SIZE, ICON_X = 20, 281        -- CENTER from the strip's LEFT
local PRESSED_SHADE = 0.68

local MIN_WIDTH, MAX_WIDTH, MENU_HEIGHT = 160, 240, 204 -- insets 8 top / 15 bottom: uneven backdrop art (AD-03 §17, AD-04 §7.2)
local LABEL_X, LABEL_GAP, CUE_SPACE, TEXT_SPACE = 28, 8, 32, 12
local ROW_INSET, ROW_HEIGHT = 4, 20
local ROW_Y = { excludeDungeons = 18, completed = 45, grey = 72, green = 92,
                yellow = 112, orange = 132, red = 152, below = 179 }
local SEPARATOR_Y = { 31.5, 58.5, 165.5 }
local SCREEN_ROOM = 14 + 320             -- item tooltip gap and width

local OPEN_DELAY, CLOSE_DELAY = 0.10, 0.20
local ICON_OVER = { 1, -1, -1, 1 }       -- IsMouseOver offsets: the hit rect
local MENU_OVER = { 3, -3, -16, 10 }     -- the art, plus the 16 u pointer bridge

local COLOR_TITLE = { 1, 1, 1 }                            -- #FFFFFF
local COLOR_STATE = { 1, 0.82, 0 }                         -- #FFD100
local COLOR_ACTION = { 30 / 255, 235 / 255, 30 / 255 }     -- #1EEB1E
local COLOR_NOTE = { 1, 140 / 255, 64 / 255 }              -- #FF8C40
local COLOR_REASON = { 1, 64 / 255, 64 / 255 }             -- #FF4040
local COLOR_DISABLED = { 150 / 255, 150 / 255, 150 / 255 } -- #969696
local COLOR_ROW_DISABLED = { 118 / 255, 118 / 255, 118 / 255 } -- #767676
local COLOR_SEPARATOR = { 78 / 255, 63 / 255, 45 / 255 }   -- #4E3F2D
local COLOR_HOLE = { 11 / 255, 8 / 255, 6 / 255 }          -- #0B0806
local DISABLED_ROW_ALPHA = 0.6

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

local function ModeLine(mode)
    return mode == "and" and L.FILTER_MODE_AND or L.FILTER_MODE_OR
end

local function AddCombatLines()
    AddLine(L.FILTER_COMBAT_1, COLOR_REASON)
    AddLine(L.FILTER_COMBAT_2, COLOR_TITLE)
end

local function AddInactiveLines()
    AddLine(L.FILTER_NONE, COLOR_STATE)
    if Filters.excludeDungeons then
        AddLine(L.FILTER_EXCLUDE_WAITING, COLOR_NOTE)
    end
    AddLine(ModeLine(Filters:Mode()), COLOR_TITLE)
    AddLine(L.FILTER_HOVER_HINT, COLOR_ACTION)
    AddLine(L.FILTER_REPLACE_HINT, COLOR_TITLE)
    AddLine(L.FILTER_OPTIONS_HINT, COLOR_DISABLED)
end

local function AddActiveLines()
    local mode = Filters:Mode()
    local excluding = Filters:IsExcluding()
    AddLine(L.FILTER_ACTIVE:format(Filters:ActiveNames()), COLOR_STATE)
    if excluding then
        AddLine(L.FILTER_EXCLUDING, COLOR_STATE)
    end
    AddLine(ModeLine(mode), COLOR_TITLE)
    AddLine(L.FILTER_FOLLOW, COLOR_TITLE)
    if mode == "and" and FM.ColorCount(Filters.active) >= 2 then
        AddLine(L.FILTER_AND_COLORS, COLOR_NOTE)
    end
    if Filters:HasWaiting() then
        AddLine(L.FILTER_ICON_WAITING:format(Model:Cap()), COLOR_NOTE)
    end
    AddLine(excluding and L.FILTER_HINT_UNCHECK_EXCL or L.FILTER_HINT_UNCHECK, COLOR_ACTION)
    AddLine(excluding and L.FILTER_HINT_MANUAL_EXCL or L.FILTER_HINT_MANUAL, COLOR_ACTION)
    AddLine(L.FILTER_OPTIONS_HINT_ACTIVE, COLOR_DISABLED)
end

local function ShowIconTooltip()
    local button = FilterMenu.button
    local blocked = Blocked()
    local color = blocked and COLOR_DISABLED or COLOR_TITLE

    GameTooltip:SetOwner(button, "ANCHOR_NONE")
    GameTooltip:SetPoint("TOPRIGHT", button, "BOTTOMLEFT")
    GameTooltip:SetText(L.FILTER_TITLE, color[1], color[2], color[3])
    if blocked then
        AddCombatLines()
    elseif Filters:HasActive() then
        AddActiveLines()
    else
        AddInactiveLines()
    end
    GameTooltip:Show()
end

-- The action line for a click on a positive filter, then its explanation (AD-03
-- section 11.3). info comes from Filters:Describe.
local function ActionKeys(info)
    local isAnd = info.mode == "and"
    if not info.checked then
        if not info.others then return "FILTER_TIP_CHECK_FIRST", "FILTER_TIP_WHILE" end
        if isAnd then return "FILTER_TIP_AND_CHECK", "FILTER_TIP_AND_RESULT" end
        return "FILTER_TIP_OR_CHECK", "FILTER_TIP_OR_RESULT"
    end
    if not info.others then
        return "FILTER_TIP_UNCHECK_LAST", "FILTER_TIP_LAST_NOTE", "FILTER_TIP_INCLUDES_PRIOR"
    end
    if isAnd then return "FILTER_TIP_AND_UNCHECK", "FILTER_TIP_AND_REMAIN" end
    return "FILTER_TIP_OR_UNCHECK", "FILTER_TIP_OR_REMAIN"
end

-- While Exclude Dungeons is checked, says so; unchecking the last filter has its
-- own note for it instead (AD-04 section 8.2).
local function AddActionLines(info)
    local action, first, second = ActionKeys(info)
    local last = info.checked and not info.others
    if info.excluding and last then first = "FILTER_TIP_LAST_NOTE_EXCL" end
    AddLine(L[action], COLOR_ACTION)
    AddLine(L[first], COLOR_TITLE)
    if second then AddLine(L[second], COLOR_TITLE) end
    if info.excluding and not last then
        AddLine(L.FILTER_TIP_EXCLUDING, COLOR_STATE)
    end
end

local function NoMatchKey(info)
    if info.scopeMatches == 0 then
        if info.excluding and info.rawScopeMatches > 0 then return "FILTER_TIP_ONLY_EXCLUDED" end
        if info.searchActive then return "FILTER_TIP_NO_MATCH_SEARCH" end
        return info.checked and "FILTER_TIP_NO_MATCH_CHECKED" or "FILTER_TIP_NO_MATCH_UNCHECKED"
    end
    -- With another filter active, the resulting or current set has two or more.
    if info.mode == "and" and info.others and not info.colorClash and info.combinedMatches == 0 then
        if info.excluding and info.rawCombinedMatches > 0 then return "FILTER_TIP_ONLY_EXCLUDED" end
        return "FILTER_TIP_AND_NO_MATCH"
    end
end

-- The search, tracked quest limit and untracking notes, then the mode footer.
-- willLimit: this click would leave matches over the limit.
local function AddClosingNotes(info, willLimit)
    if info.searchActive then
        AddLine(L.FILTER_TIP_SEARCH_1, COLOR_NOTE)
        AddLine(L.FILTER_TIP_SEARCH_2, COLOR_NOTE)
    end
    if info.waiting then
        AddLine(L.FILTER_TIP_CAP_WAITING:format(Model:Cap()), COLOR_NOTE)
    elseif willLimit then
        AddLine(L.FILTER_TIP_CAP_WILL_LIMIT:format(Model:Cap()), COLOR_NOTE)
    end
    if info.noUntrack then
        AddLine(L.NO_UNTRACK, COLOR_REASON)
    end
    AddLine(ModeLine(info.mode), COLOR_DISABLED)
end

-- The conditional notes of a positive filter, in their fixed order.
local function AddNotes(info)
    if info.colorClash then
        AddLine(L.FILTER_AND_COLORS, COLOR_NOTE)
    end
    local noMatch = NoMatchKey(info)
    if noMatch then
        AddLine(L[noMatch], COLOR_NOTE)
    end
    -- only a check, or an uncheck that widens AND, tracks more quests
    AddClosingNotes(info, info.capLimited
        and (not info.checked or (info.mode == "and" and info.others)))
end

-- Exclude Dungeons (AD-04 section 8.3): state, action and explanation, then the
-- notes. Without a positive filter the click changes nothing, so there are none.
local function AddExcludeLines(info)
    local action, following
    if not info.positive then
        if info.checked then AddLine(L.EXCLUDE_TIP_WAITING, COLOR_NOTE) end
        action = info.checked and "EXCLUDE_TIP_UNCHECK_IDLE" or "EXCLUDE_TIP_CHECK_IDLE"
        following = "EXCLUDE_TIP_ALONE"
    elseif info.checked then
        AddLine(L.EXCLUDE_TIP_IN_EFFECT, COLOR_STATE)
        action, following = "EXCLUDE_TIP_UNCHECK", "EXCLUDE_TIP_UNCHECK_RESULT"
    else
        action, following = "EXCLUDE_TIP_CHECK", "EXCLUDE_TIP_CHECK_RESULT"
    end
    AddLine(L[action], COLOR_ACTION)
    AddLine(L[following], COLOR_TITLE)

    if not info.positive then
        AddLine(ModeLine(info.mode), COLOR_DISABLED)
        return
    end
    if info.excludedMatches == 0 then
        AddLine(info.searchActive and L.EXCLUDE_TIP_NO_MATCH_SEARCH or L.EXCLUDE_TIP_NO_MATCH,
            COLOR_NOTE)
    end
    -- only an uncheck tracks more quests
    AddClosingNotes(info, info.checked and info.capLimited)
end

local function ShowRowTooltip(row)
    local menu = FilterMenu.menu
    local info = not Blocked() and Filters:Describe(row.key)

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
        definition = definition:format(info and info.playerLevel or UnitLevel("player"))
    end
    AddLine(definition, COLOR_TITLE)
    if not info then
        AddCombatLines()
    elseif row.key == FM.EXCLUDE then
        AddExcludeLines(info)
    else
        AddActionLines(info)
        AddNotes(info)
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

-- Two states only: the box, plus the check mark while the box is checked.
-- Difficulty colours are read from the client's table every time. A disabled
-- row also fades and hollows its swatch, since grey alone is too close to the
-- Grey filter's colour (AD-04 section 7.6).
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

    row:SetAlpha(blocked and DISABLED_ROW_ALPHA or 1)
    row.Check:SetShown(Filters:IsChecked(row.key))
    row.Box:SetDesaturated(blocked)
    row.Label:SetTextColor(r, g, b)
    if row.Swatch then
        row.Swatch:SetColorTexture(r, g, b)
        row.SwatchHole:SetShown(blocked)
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

-- Width follows the widest row, reserving cue space only on rows with a cue;
-- beyond the maximum, labels are truncated.
local function LayoutWidth()
    local needed = 0
    for _, row in ipairs(FilterMenu.rows) do
        local reserve = row.hasCue and (LABEL_GAP + CUE_SPACE) or TEXT_SPACE
        needed = math.max(needed, LABEL_X + row.Label:GetUnboundedStringWidth() + reserve)
    end
    local width = math.min(math.max(math.ceil(needed), MIN_WIDTH), MAX_WIDTH)

    FilterMenu.menu:SetSize(width, MENU_HEIGHT)
    for _, row in ipairs(FilterMenu.rows) do
        row:SetWidth(width - 2 * ROW_INSET)
        row.Label:SetWidth(width - LABEL_X - (row.hasCue and CUE_SPACE or TEXT_SPACE))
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
    row.hasCue = key == "completed" or FM.COLORS[key] ~= nil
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
        row.SwatchHole = row:CreateTexture(nil, "ARTWORK", nil, 1)
        row.SwatchHole:SetSize(6, 6)
        row.SwatchHole:SetPoint("CENTER", row.Swatch, "CENTER", 0, 0)
        row.SwatchHole:SetColorTexture(unpack(COLOR_HOLE))
        row.SwatchHole:Hide()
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
    for i, key in ipairs(FM.MENU_KEYS) do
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

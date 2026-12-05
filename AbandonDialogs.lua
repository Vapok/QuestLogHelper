-- The Abandon All confirmation dialogs (AD-05 section 7; UX spec sections 4, 5
-- and 7): the summary and the item-destroying quest dialog. Both are unnamed
-- addon frames. This file draws view models and reports clicks to the handlers
-- it is given; it makes no quest API calls and closes nothing on a click.

local _, core = ...

local L = core.L

local Dialogs = {}
core.AbandonDialogs = Dialogs

--[[ View models

Summary:
  { count = targets, items = item-destroying targets, complete = completed targets,
    mode = "manual"|"filter", filterNames = "Grey, Green (OR)" (filter mode),
    exclude = bool, searchText = "" or nil,
    groups = { { zoneTitle = string|nil,
                 rows = { { title =, color = {r,g,b}|nil, items = bool,
                            complete = bool, tag = "dungeon"|"raid"|nil } } } },
    leftOut = { { title =, reason = "completed"|"cannot"|"disabled"|"dungeon"|"waiting" } } }

Item:
  { position =, total =, title =, color = {r,g,b}|nil, zoneTitle = string|nil,
    state = "ok"|"loading"|"changed"|"unknown"|"none",
    items = { { itemID =, name = string|nil (still loading), quality = number|nil } },
    rearm = bool }
]]

local CLICK_GUARD = 0.5

local WHITE = { r = 1, g = 1, b = 1 }
local ORANGE = { r = 1, g = 140 / 255, b = 64 / 255 }
local RED = { r = 1, g = 64 / 255, b = 64 / 255 }
local GREY = { r = 150 / 255, g = 150 / 255, b = 150 / 255 }
local TAN = { r = 185 / 255, g = 170 / 255, b = 130 / 255 }
local ZONE_RULE = { 78 / 255, 63 / 255, 45 / 255 }

local ICON_UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark"
local ICON_BAG = "Interface\\Icons\\INV_Misc_Bag_08"

-- UX section 4.
local SUMMARY = {
    width = 420,
    insetWidth = 380,
    insetTop = 74,
    sourceLine = 12, -- height of a one-line source string
    listMin = 60,
    listMax = 260,
    contentWidth = 350,
    noteGap = 8,
    buttonGap = 10,
    footer = 40, -- 22 button, 18 below it
    button = { base = 128, max = 190, gap = 12, bottom = 18 },
}

-- UX section 5.
local ITEM = {
    width = 360,
    textWidth = 320,
    titleLine = 16, -- height of a one-line quest title
    warningTop = 84, -- top of the destroy warning
    insetTop = 104,
    insetWidth = 320,
    contentWidth = 296,
    rowHeight = 26,
    maxRows = 5,
    footerPlain = 38,
    footerStatus = 56,
    bottom = 44,
    button = { base = 100, max = 104, gap = 8, bottom = 16 },
}

local STATUS = {
    loading = "ABANDON_ITEM_STATUS_LOADING",
    changed = "ABANDON_ITEM_STATUS_CHANGED",
    unknown = "ABANDON_ITEM_STATUS_UNKNOWN",
    none = "ABANDON_ITEM_STATUS_NONE",
}

-- Widgets ------------------------------------------------------------------

local function SetColor(region, color)
    color = color or WHITE
    region:SetTextColor(color.r, color.g, color.b)
end

local function NewText(parent, font, width, justify)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    if width then
        text:SetWidth(width)
        text:SetWordWrap(true)
    end
    text:SetJustifyH(justify or "CENTER")
    return text
end

local function TextHeight(text)
    return math.ceil(text:GetStringHeight())
end

-- A text placed y units below the top of its parent, centred.
local function PlaceTop(region, parent, y)
    region:SetPoint("TOP", parent, "TOP", 0, -y)
end

local function Fire(frame, name)
    local handler = frame.handlers and frame.handlers[name]
    if handler then handler() end
end

local function NewButton(frame, text, onClick)
    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    button:SetText(text)
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnClick", onClick)
    return button
end

-- Sizes each button to its label and centres the row above the bottom edge.
local function LayoutButtons(frame, width, spec, buttons)
    local total = spec.gap * (#buttons - 1)
    for _, button in ipairs(buttons) do
        local text = button.GetTextWidth and button:GetTextWidth() or 0
        local w = math.min(spec.max, math.max(spec.base, math.ceil(text) + 32))
        button:SetSize(w, 22)
        total = total + w
    end
    local x = (width - total) / 2
    for _, button in ipairs(buttons) do
        button:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, spec.bottom)
        x = x + button:GetWidth() + spec.gap
    end
end

-- Escape is consumed by the open dialog; every other key goes on to the game.
-- The propagation setter is restricted, so it is never called in combat. While
-- Escape is being handled, closing the dialog must not hand the key back.
local function Propagate(frame)
    if frame.consumingEscape or InCombatLockdown() then return end
    frame:SetPropagateKeyboardInput(true)
end

local function OnKeyDown(frame, key)
    if InCombatLockdown() then return end
    if key ~= "ESCAPE" then
        frame:SetPropagateKeyboardInput(true)
        return
    end
    frame:SetPropagateKeyboardInput(false)
    frame.consumingEscape = true
    Fire(frame, frame.escapeHandler)
    frame.consumingEscape = nil
end

local function NewDialog(title, width, escapeHandler)
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:Hide()
    f:SetWidth(width)
    f:SetPoint("TOP", UIParent, "CENTER", 0, 220)

    f.Border = CreateFrame("Frame", nil, f, "DialogBorderDarkTemplate")
    f.Header = CreateFrame("Frame", nil, f, "DialogHeaderTemplate")
    if f.Header.Setup then
        f.Header:Setup(title)
    elseif f.Header.Text then
        f.Header.Text:SetText(title)
    end

    f.escapeHandler = escapeHandler
    f:EnableKeyboard(true)
    Propagate(f)
    f:SetScript("OnKeyDown", OnKeyDown)
    f:SetScript("OnShow", Propagate)
    f:SetScript("OnHide", Propagate)
    return f
end

-- An inset holding a scrolling list: ScrollFrameTemplate and a plain child.
local function NewList(frame, width, contentWidth, right)
    local inset = CreateFrame("Frame", nil, frame, "TooltipBorderedFrameTemplate")
    inset:SetWidth(width)

    local scroll = CreateFrame("ScrollFrame", nil, inset, "ScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", inset, "TOPLEFT", 4, -4)
    scroll:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -right, 4)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(contentWidth, 1)
    scroll:SetScrollChild(child)

    frame.Inset, frame.Scroll, frame.Child = inset, scroll, child
    frame.pools = {}
end

-- Row pools ----------------------------------------------------------------

local function ResetRows(frame)
    for _, pool in pairs(frame.pools) do
        pool.used = 0
        for _, row in ipairs(pool) do row:Hide() end
    end
end

local function AcquireRow(frame, kind, build)
    local pool = frame.pools[kind]
    if not pool then
        pool = { used = 0 }
        frame.pools[kind] = pool
    end
    pool.used = pool.used + 1
    local row = pool[pool.used]
    if not row then
        row = CreateFrame("Frame", nil, frame.Child)
        build(row)
        pool[pool.used] = row
    end
    row:Show()
    return row
end

local function PlaceRow(frame, row, y, height)
    row:SetPoint("TOPLEFT", frame.Child, "TOPLEFT", 0, -y)
    row:SetSize(frame.Child:GetWidth(), height)
    return y + height
end

local function NewRule(row, r, g, b)
    local rule = row:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(r, g, b, 1)
    rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 0)
    rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -4, 0)
    rule:SetHeight(1)
    return rule
end

-- Summary rows -------------------------------------------------------------

local function BuildZoneRow(row)
    row.Text = NewText(row, "GameFontNormalSmall", SUMMARY.contentWidth - 8, "LEFT")
    row.Text:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.Rule = NewRule(row, ZONE_RULE[1], ZONE_RULE[2], ZONE_RULE[3])
end

local function BuildQuestRow(row)
    row.Title = NewText(row, "GameFontHighlightSmall", 228, "LEFT")
    row.Title:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -5)
    row.cues = {}
    for i = 1, 2 do
        local text = NewText(row, "GameFontHighlightSmall", nil, "RIGHT")
        text:SetPoint("TOPRIGHT", row, "TOPLEFT", 344, -5 - (i - 1) * 14)
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(13, 13)
        icon:SetPoint("RIGHT", text, "LEFT", -3, 0)
        row.cues[i] = { text = text, icon = icon }
    end
end

local function BuildLeftHeaderRow(row)
    row.Text = NewText(row, "GameFontHighlightSmall", SUMMARY.contentWidth - 8, "LEFT")
    row.Text:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.Rule = NewRule(row, GREY.r, GREY.g, GREY.b)
end

local function BuildLeftRow(row)
    row.Title = NewText(row, "GameFontHighlightSmall", 330, "LEFT")
    row.Title:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -4)
    row.Reason = NewText(row, "GameFontHighlightSmall", 330, "LEFT")
    row.Reason:SetPoint("TOPLEFT", row.Title, "BOTTOMLEFT", 0, -2)
end

-- Orange cues first; the grey dungeon or raid cue only when neither applies.
local function CuesFor(quest)
    local cues = {}
    if quest.items then
        cues[#cues + 1] = { text = L.ABANDON_CUE_ITEMS, color = ORANGE, icon = ICON_BAG }
    end
    if quest.complete then
        cues[#cues + 1] = { text = L.ABANDON_CUE_COMPLETE, color = ORANGE }
    end
    if #cues == 0 and (quest.tag == "dungeon" or quest.tag == "raid") then
        local text = quest.tag == "raid" and L.ABANDON_CUE_RAID or L.ABANDON_CUE_DUNGEON
        cues[1] = { text = text, color = GREY }
    end
    return cues
end

local function AddQuestRow(frame, y, quest)
    local row = AcquireRow(frame, "quest", BuildQuestRow)
    row.Title:SetText(quest.title)
    SetColor(row.Title, quest.color)

    local cues = CuesFor(quest)
    for i, slot in ipairs(row.cues) do
        local cue = cues[i]
        slot.text:SetShown(cue ~= nil)
        slot.icon:SetShown(cue ~= nil and cue.icon ~= nil)
        slot.text:SetText(cue and cue.text or "")
        if cue then
            SetColor(slot.text, cue.color)
            if cue.icon then slot.icon:SetTexture(cue.icon) end
        end
    end

    local height = math.max(20, TextHeight(row.Title) + 8, #cues > 1 and 34 or 0)
    return PlaceRow(frame, row, y, height)
end

local function FillList(frame, model)
    ResetRows(frame)
    local y = 0

    for _, group in ipairs(model.groups or {}) do
        if group.zoneTitle then
            local row = AcquireRow(frame, "zone", BuildZoneRow)
            row.Text:SetText(group.zoneTitle)
            y = PlaceRow(frame, row, y, 18)
        end
        for _, quest in ipairs(group.rows) do
            y = AddQuestRow(frame, y, quest)
        end
    end

    local leftOut = model.leftOut or {}
    if #leftOut > 0 then
        local header = AcquireRow(frame, "leftHeader", BuildLeftHeaderRow)
        header.Text:SetText(L.ABANDON_LEFT_HEADER:format(#leftOut))
        SetColor(header.Text, WHITE)
        y = PlaceRow(frame, header, y, 24)

        for _, entry in ipairs(leftOut) do
            local row = AcquireRow(frame, "left", BuildLeftRow)
            row.Title:SetText(entry.title)
            SetColor(row.Title, GREY)
            row.Reason:SetText(L["ABANDON_REASON_" .. entry.reason:upper()])
            SetColor(row.Reason, ORANGE)
            local height = math.max(32, TextHeight(row.Title) + TextHeight(row.Reason) + 10)
            y = PlaceRow(frame, row, y, height)
        end
    end

    frame.Child:SetHeight(math.max(1, y))
    return y
end

-- Summary dialog -----------------------------------------------------------

local function SourceText(model)
    local text
    if model.mode == "filter" then
        text = L.ABANDON_SOURCE_FILTERS:format(model.filterNames or "")
        if model.exclude then text = text .. L.ABANDON_SOURCE_EXCLUDE end
    else
        text = L.ABANDON_SOURCE_MANUAL
    end
    if model.searchText and model.searchText ~= "" then
        text = text .. "\n" .. L.ABANDON_SOURCE_SEARCH:format(model.searchText)
    end
    return text
end

-- The note block lines in order, and whether accepting abandons nothing (BR-12).
local function Notes(model)
    local items = model.items or 0
    local batch = model.count - items
    local notes = {}
    local function add(text, color) notes[#notes + 1] = { text = text, color = color } end

    if batch >= 1 then
        add(L.ABANDON_NOTE_BATCH:format(batch), WHITE)
        if items >= 1 then add(L.ABANDON_NOTE_ITEMS:format(items), ORANGE) end
    elseif items == 1 then
        add(L.ABANDON_NOTE_ITEM_ONLY_ONE, ORANGE)
    elseif items > 1 then
        add(L.ABANDON_NOTE_ITEM_ONLY:format(items), ORANGE)
    end
    if (model.complete or 0) >= 1 then
        add(L.ABANDON_NOTE_COMPLETE:format(model.complete), ORANGE)
    end
    add(L.ABANDON_NOTE_FINAL, RED)

    return notes, batch < 1
end

local function BuildSummary()
    local f = NewDialog(L.ABANDON_SUMMARY_TITLE, SUMMARY.width, "onCancel")

    f.Headline = NewText(f, "GameFontHighlightLarge", SUMMARY.insetWidth)
    PlaceTop(f.Headline, f, 31)
    f.Source = NewText(f, "GameFontNormalSmall", SUMMARY.insetWidth)
    PlaceTop(f.Source, f, 53)

    NewList(f, SUMMARY.insetWidth, SUMMARY.contentWidth, 26)
    f.notes = {}

    f.Accept = NewButton(f, L.ABANDON_ALL, function()
        if GetTime() < f.armedAt then return end
        Fire(f, "onAccept")
    end)
    f.Cancel = NewButton(f, L.ABANDON_BUTTON_CANCEL, function() Fire(f, "onCancel") end)
    return f
end

local function FillNotes(f, notes)
    local height = 0
    for i, note in ipairs(notes) do
        local text = f.notes[i]
        if not text then
            text = NewText(f, "GameFontHighlightSmall", SUMMARY.insetWidth)
            f.notes[i] = text
        end
        text:SetText(note.text)
        SetColor(text, note.color)
        text:Show()
        -- Stacked under the inset, so only the inset's height moves them.
        text:SetPoint("TOP", f.Inset, "BOTTOM", 0, -(SUMMARY.noteGap + height))
        height = height + TextHeight(text)
    end
    for i = #notes + 1, #f.notes do f.notes[i]:Hide() end
    return height
end

function Dialogs:ShowSummary(model, handlers)
    self:HideAll()
    local f = self.summary or BuildSummary()
    self.summary = f
    f.handlers = handlers

    f.Headline:SetText(L.ABANDON_SUMMARY_HEADLINE:format(model.count))
    f.Source:SetText(SourceText(model))
    local top = SUMMARY.insetTop + math.max(0, TextHeight(f.Source) - SUMMARY.sourceLine)

    local content = FillList(f, model)
    f.Inset:SetPoint("TOP", f, "TOP", 0, -top)

    local notes, itemOnly = Notes(model)
    local noteHeight = FillNotes(f, notes)
    local fixed = top + SUMMARY.noteGap + noteHeight + SUMMARY.buttonGap + SUMMARY.footer

    -- The list is the only part that shrinks on a short screen.
    local list = math.min(SUMMARY.listMax, math.max(SUMMARY.listMin, content + 8))
    local screen = UIParent:GetHeight()
    if screen and screen > 0 then
        list = math.max(SUMMARY.listMin, math.min(list, screen - fixed))
    end
    f.Inset:SetHeight(list)
    f:SetHeight(fixed + list)

    f.Accept:SetText(itemOnly and L.ABANDON_BUTTON_CONTINUE or L.ABANDON_ALL)
    LayoutButtons(f, SUMMARY.width, SUMMARY.button, { f.Accept, f.Cancel })

    f.armedAt = GetTime() + CLICK_GUARD
    f:Show()
    f.Scroll:SetVerticalScroll(0)
    f:Raise()
end

-- Item dialog --------------------------------------------------------------

local function ItemRowEnter(row)
    if not row.itemID then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(row.itemID)
    GameTooltip:Show()
end

local function ItemRowLeave(row)
    if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

local function BuildItemRow(row)
    row.Icon = row:CreateTexture(nil, "ARTWORK")
    row.Icon:SetSize(20, 20)
    row.Icon:SetPoint("LEFT", row, "LEFT", 6, 0)
    row.Name = NewText(row, "GameFontHighlightSmall", 262, "LEFT")
    row.Name:SetPoint("LEFT", row, "LEFT", 34, 0)
    row:EnableMouse(true)
    row:SetScript("OnEnter", ItemRowEnter)
    row:SetScript("OnLeave", ItemRowLeave)
    row:SetScript("OnHide", ItemRowLeave)
end

local function QualityColor(quality)
    local entry = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if entry and entry.color then
        local r, g, b = entry.color:GetRGB()
        return { r = r, g = g, b = b }
    end
    return WHITE
end

-- One row per item; no item is ever left out of the list.
local function FillItems(f, model)
    ResetRows(f)
    local rows = model.items or {}
    if model.state == "unknown" then
        rows = { { text = L.ABANDON_ITEM_UNKNOWN } }
    elseif model.state == "none" then
        rows = {}
    end

    local y = 0
    for _, item in ipairs(rows) do
        local row = AcquireRow(f, "item", BuildItemRow)
        row.itemID = item.itemID
        local icon = item.itemID and item.name and C_Item.GetItemIconByID(item.itemID)
        row.Icon:SetTexture(icon or ICON_UNKNOWN)
        if item.text then
            row.Name:SetText(item.text)
            SetColor(row.Name, WHITE)
        elseif item.name then
            row.Name:SetText(item.name)
            SetColor(row.Name, QualityColor(item.quality))
        else
            row.Name:SetText(L.ABANDON_ITEM_LOADING)
            SetColor(row.Name, GREY)
        end
        y = PlaceRow(f, row, y, math.max(ITEM.rowHeight, TextHeight(row.Name) + 4))
    end

    f.Child:SetHeight(math.max(1, y))
    return #rows
end

-- The state to show: a list with an unnamed item is still loading.
local function ItemState(model)
    local state = model.state or "ok"
    if state ~= "ok" then return state end
    for _, item in ipairs(model.items or {}) do
        if not item.name then return "loading" end
    end
    return state
end

-- Abandon stays locked while the items cannot all be read out to the player.
local function Blocked(model, state)
    if state == "loading" or state == "unknown" then return true end
    if state == "none" then return false end
    for _, item in ipairs(model.items or {}) do
        if not item.name then return true end
    end
    return false
end

local function ItemKey(model)
    local ids = {}
    for _, item in ipairs(model.items or {}) do ids[#ids + 1] = tostring(item.itemID) end
    return table.concat(ids, ",")
end

-- Locks Abandon for the guard time. The token keeps an old timer from enabling
-- a later quest or list.
local function Arm(f)
    f.token = (f.token or 0) + 1
    local token = f.token
    f.armed = false
    f.armedAt = GetTime() + CLICK_GUARD
    C_Timer.After(CLICK_GUARD, function()
        if f.token ~= token then return end
        f.armed = true
        f.Abandon:SetEnabled(not f.blocked)
    end)
end

local function BuildItem()
    local f = NewDialog(L.ABANDON_ITEM_TITLE, ITEM.width, "onStop")

    f.Position = NewText(f, "GameFontNormalSmall", ITEM.textWidth)
    PlaceTop(f.Position, f, 29)
    SetColor(f.Position, TAN)
    f.Title = NewText(f, "GameFontNormalLarge", ITEM.textWidth)
    PlaceTop(f.Title, f, 45)
    f.Zone = NewText(f, "GameFontDisableSmall", ITEM.textWidth)
    f.Warning = NewText(f, "GameFontHighlightSmall", ITEM.textWidth)
    f.Warning:SetText(L.ABANDON_ITEM_WARNING)
    SetColor(f.Warning, RED)

    NewList(f, ITEM.insetWidth, ITEM.contentWidth, 20)

    f.Status = NewText(f, "GameFontHighlightSmall", ITEM.textWidth)
    SetColor(f.Status, ORANGE)
    f.Footer = NewText(f, "GameFontDisableSmall", ITEM.textWidth)
    f.Footer:SetText(L.ABANDON_ITEM_FOOTER)

    f.Abandon = NewButton(f, L.ABANDON_BUTTON_ABANDON, function()
        if f.blocked or GetTime() < f.armedAt then return end
        Fire(f, "onAbandon")
    end)
    f.Skip = NewButton(f, L.ABANDON_BUTTON_SKIP, function() Fire(f, "onSkip") end)
    f.Stop = NewButton(f, L.ABANDON_BUTTON_STOP, function() Fire(f, "onStop") end)
    return f
end

local function FillItem(f, model, fresh)
    local state = ItemState(model)
    local key = ItemKey(model)
    local listChanged = fresh or key ~= f.itemKey
    local rearm = listChanged or model.rearm or state ~= f.state
    f.itemKey, f.state = key, state

    f.Position:SetText(L.ABANDON_ITEM_POSITION:format(model.position, model.total))
    f.Title:SetText(model.title)
    SetColor(f.Title, model.color)
    local extra = math.max(0, TextHeight(f.Title) - ITEM.titleLine)
    f.Zone:SetText(model.zoneTitle or "")
    PlaceTop(f.Zone, f, 65 + extra)
    PlaceTop(f.Warning, f, ITEM.warningTop + extra)

    local count = FillItems(f, model)
    local visible = math.min(ITEM.maxRows, math.max(1, count))
    local insetTop = ITEM.insetTop + extra
    local insetHeight = visible * ITEM.rowHeight + 8
    f.Inset:SetPoint("TOP", f, "TOP", 0, -insetTop)
    f.Inset:SetHeight(insetHeight)

    local none = state == "none"
    f.Warning:SetShown(not none) -- O-1: nothing claims items will be destroyed
    f.Inset:SetShown(not none)   -- hides the empty list and its scroll frame
    local status = STATUS[state]
    f.Status:SetText(status and L[status] or "")
    f.Status:SetShown(status ~= nil)
    local below = none and (ITEM.warningTop + extra) or (insetTop + insetHeight + 8)
    PlaceTop(f.Status, f, below)
    PlaceTop(f.Footer, f, status and below + 18 or below)
    f:SetHeight(below - 8 + (status and ITEM.footerStatus or ITEM.footerPlain) + ITEM.bottom)

    f.blocked = Blocked(model, state)
    if rearm then Arm(f) end
    f.Abandon:SetEnabled(f.armed and not f.blocked)
    return listChanged
end

-- API ----------------------------------------------------------------------

function Dialogs:ShowItem(model, handlers)
    self:HideAll()
    local f = self.item or BuildItem()
    self.item = f
    f.handlers = handlers

    FillItem(f, model, true)
    LayoutButtons(f, ITEM.width, ITEM.button, { f.Abandon, f.Skip, f.Stop })
    f:Show()
    f.Scroll:SetVerticalScroll(0)
    f:Raise()
end

-- Redraws the open item dialog; does nothing when none is open.
function Dialogs:UpdateItem(model)
    local f = self.item
    if not (f and f:IsShown()) then return end
    if FillItem(f, model, false) then f.Scroll:SetVerticalScroll(0) end
end

local function OpenDialog()
    for _, f in ipairs({ Dialogs.summary or false, Dialogs.item or false }) do
        if f and f:IsShown() then return f end
    end
end

-- Closes without calling any handler.
function Dialogs:HideAll()
    if self.summary then self.summary:Hide() end
    if self.item then
        self.item.token = (self.item.token or 0) + 1 -- drops a pending arm timer
        self.item:Hide()
    end
end

function Dialogs:Raise()
    local f = OpenDialog()
    if f then f:Raise() end
end

function Dialogs:IsOpen()
    return OpenDialog() ~= nil
end

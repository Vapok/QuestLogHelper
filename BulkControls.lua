local _, core = ...

-- Bulk tracking controls (AD-02 sections 7 to 13): the tri-state checkbox, the
-- Option B header strip with the global control, one control per zone divider,
-- their tooltips and the click handler. No Lua field or global is ever written
-- on a Blizzard object; only widget methods are called.

-- Kill switches (AD-02 sections 8.4 and 12). Code constants, not user options.
local GLOBAL_STRIP = true    -- false: no layout change and no header strip
local BULK_IN_COMBAT = true  -- false: both controls are disabled in combat

local L = core.L
local Model = core.Model

local TEX = "Interface\\AddOns\\QuestLogHelper\\Media\\Textures\\"
local MARKS = { partial = TEX .. "qlh_check_partial", all = TEX .. "qlh_check_mark" }

local SHIFT = 28             -- 1 gap + 24 strip + 3 down to the BorderFrame top
local ABANDON_ROW = 24       -- 2 gap + 22 Abandon All button (AD-05 section 5)
local STRIP_WIDTH, STRIP_HEIGHT = 303, 24
local CONTROL_RIGHT = 263    -- strip LEFT to global control RIGHT (zone column)

local COLOR_TITLE = { 1, 1, 1 }                       -- #FFFFFF
local COLOR_COUNT = { 1, 0.82, 0 }                    -- #FFD100
local COLOR_ACTION = { 30 / 255, 235 / 255, 30 / 255 } -- #1EEB1E
local COLOR_NOTE = { 1, 140 / 255, 64 / 255 }         -- #FF8C40
local COLOR_REASON = { 1, 64 / 255, 64 / 255 }        -- #FF4040
local COLOR_DISABLED = { 150 / 255, 150 / 255, 150 / 255 } -- #969696

local Bulk = {
    globalStripEnabled = GLOBAL_STRIP,
    bulkInCombat = BULK_IN_COMBAT,
    abandonRow = ABANDON_ROW,
    extraApplied = 0,   -- extra list offset in effect: 0 or abandonRow
    extraWanted = 0,    -- the last one asked for; differs while combat defers it
    -- header -> control; weak keys, and nothing is written on native frames
    zoneControls = setmetatable({}, { __mode = "k" }),
}
core.Bulk = Bulk

local busy = false           -- true while a click applies its plan
local inCombat = false       -- InCombatLockdown() lags PLAYER_REGEN_DISABLED

local function CombatBlocked()
    return not Bulk.bulkInCombat and (inCombat or InCombatLockdown()) and true or false
end

local function CanRemoveWatch()
    if QuestUtil and QuestUtil.CanRemoveQuestWatch then
        return QuestUtil.CanRemoveQuestWatch()
    end
    return true
end

-- Tooltips ----------------------------------------------------------------

local function AddLine(text, color)
    GameTooltip:AddLine(text, color[1], color[2], color[3], true)
end

local function AddActionLines(control, state, total)
    local isGlobal, searching = control.isGlobal, control.searchActive

    if state == "none" then
        local p = Model.plan(control.scope, C_QuestLog.GetNumQuestWatches(), Model:Cap())
        if p.skipped > 0 then
            if #p.ids > 0 then
                AddLine(L.CAP_ORDER, COLOR_ACTION)
                AddLine(L.CAP_ROOM:format(#p.ids), COLOR_NOTE)
            else
                AddLine(L.CAP_FULL:format(p.cap), COLOR_NOTE)
            end
        elseif searching then
            AddLine(isGlobal and L.ACTION_TRACK_SEARCH or L.ACTION_TRACK_SEARCH_ZONE, COLOR_ACTION)
        elseif not isGlobal then
            AddLine(L.ACTION_TRACK_ZONE, COLOR_ACTION)
        elseif total == 1 then
            AddLine(L.ACTION_TRACK_ONE, COLOR_ACTION)
        else
            AddLine(L.ACTION_TRACK_ALL:format(total), COLOR_ACTION)
        end
        return
    end

    if searching then
        AddLine(isGlobal and L.ACTION_UNTRACK_SEARCH or L.ACTION_UNTRACK_SEARCH_ZONE, COLOR_ACTION)
        if state == "partial" then AddLine(L.ACTION_SECOND_CLICK_SEARCH, COLOR_ACTION) end
    else
        AddLine(isGlobal and L.ACTION_UNTRACK_ALL or L.ACTION_UNTRACK_ZONE, COLOR_ACTION)
        if state == "partial" then
            AddLine(isGlobal and L.ACTION_SECOND_CLICK or L.ACTION_SECOND_CLICK_ZONE, COLOR_ACTION)
        end
    end
    if not CanRemoveWatch() then
        AddLine(L.NO_UNTRACK, COLOR_REASON)
    end
end

local function ShowTooltip(control)
    if not control.scope then return end

    local isGlobal, searching = control.isGlobal, control.searchActive
    local state, tracked, total = Model.state(control.scope)
    local blocked = CombatBlocked()

    local title = control.zoneTitle or ""
    if isGlobal then
        title = searching and L.GLOBAL_TITLE_SEARCH or L.GLOBAL_TITLE
    end
    local titleColor = (blocked or state == "disabled") and COLOR_DISABLED or COLOR_TITLE

    GameTooltip:SetOwner(control, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, titleColor[1], titleColor[2], titleColor[3])

    if blocked then
        AddLine(L.COMBAT_1, COLOR_REASON)
        AddLine(L.COMBAT_2, COLOR_REASON)
    elseif state == "disabled" then
        if not isGlobal then
            AddLine(L.ZONE_NONE_TRACKABLE, COLOR_REASON)
        elseif searching then
            AddLine(L.NO_MATCH, COLOR_REASON)
            AddLine(L.NO_MATCH_HINT, COLOR_REASON)
        else
            AddLine(L.EMPTY_LOG, COLOR_REASON)
        end
    else
        local countLine
        if searching then
            countLine = isGlobal and L.COUNT_LINE_SEARCH or L.COUNT_LINE_SEARCH_ZONE
        else
            countLine = isGlobal and L.COUNT_LINE or L.COUNT_LINE_ZONE
        end
        AddLine(countLine:format(tracked, total), COLOR_COUNT)
        AddActionLines(control, state, total)
        if searching then AddLine(L.SEARCH_NOTE, COLOR_NOTE) end
    end

    GameTooltip:Show()
end

local function OwnsTooltip(control)
    return GameTooltip and GameTooltip:IsOwned(control)
end

-- Tri-state widget --------------------------------------------------------

local function PlaceMark(mark, button, dx, dy)
    mark:SetPoint("TOPLEFT", button, "TOPLEFT", dx, dy)
    mark:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", dx, dy)
end

local function SetPressed(button, pressed)
    local box = pressed and 0.65 or 1
    local mark = pressed and 0.8 or 1
    button.Box:SetVertexColor(box, box, box)
    button.Mark:SetVertexColor(mark, mark, mark)
    PlaceMark(button.Mark, button, pressed and 1 or 0, pressed and -1 or 0)
end

-- state: "none", "partial", "all" or "disabled". blocked disables the control
-- but keeps the mark of its tracking state.
local function SetTriState(button, state, blocked)
    local mark = MARKS[state]
    button.Mark:SetTexture(mark)
    button.Mark:SetShown(mark ~= nil)

    local disabled = blocked or state == "disabled"
    if disabled then
        SetPressed(button, false)
        button:Disable()
    else
        button:Enable()
    end
    button.Box:SetDesaturated(disabled and true or false)
    button.Mark:SetDesaturated(disabled and true or false)
    button.Box:SetAlpha(disabled and 0.5 or 1)
    button.Mark:SetAlpha(disabled and 0.5 or 1)
    button.Glow:SetAlpha(disabled and 0 or 1)
end

local function OnClick(self, mouseButton)
    if mouseButton ~= "LeftButton" then return end
    Bulk:Execute(self)
end

local function OnMouseDown(self, mouseButton)
    if mouseButton == "LeftButton" and self:IsEnabled() then
        SetPressed(self, true)
    end
end

local function OnMouseUp(self)
    SetPressed(self, false)
end

-- A list redraw releases and re-acquires headers, hiding their controls for an
-- instant. The tooltip is only dropped here when the whole list goes away;
-- Refresh() handles controls that stay hidden.
local function OnHide(self)
    SetPressed(self, false)
    if OwnsTooltip(self) and not QuestScrollFrame:IsVisible() then
        GameTooltip:Hide()
    end
end

local function OnLeave(self)
    if OwnsTooltip(self) then GameTooltip:Hide() end
end

local function CreateTriState(parent)
    local b = CreateFrame("Button", nil, parent) -- plain Button, not CheckButton
    b:SetSize(18, 18)
    b:SetHitRectInsets(-1, -1, -1, -1)
    b:RegisterForClicks("AnyUp")
    b:SetMotionScriptsWhileDisabled(true)

    b.Box = b:CreateTexture(nil, "ARTWORK")
    b.Box:SetAllPoints()
    b.Box:SetTexture(TEX .. "qlh_check_box")

    b.Mark = b:CreateTexture(nil, "OVERLAY")
    PlaceMark(b.Mark, b, 0, 0)

    b.Glow = b:CreateTexture(nil, "HIGHLIGHT")
    b.Glow:SetAllPoints()
    b.Glow:SetTexture(TEX .. "qlh_check_hover")
    b.Glow:SetBlendMode("ADD")

    b.SetTriState = SetTriState
    b:SetScript("OnClick", OnClick)
    b:SetScript("OnMouseDown", OnMouseDown)
    b:SetScript("OnMouseUp", OnMouseUp)
    b:SetScript("OnHide", OnHide)
    b:SetScript("OnEnter", ShowTooltip)
    b:SetScript("OnLeave", OnLeave)
    return b
end

-- Option B layout and header strip ----------------------------------------

local function FindPoint(region, wantPoint)
    for i = 1, region:GetNumPoints() do
        local point, rel, relPoint, x, y = region:GetPoint(i)
        if not wantPoint or point == wantPoint then
            return point, rel, relPoint, x, y
        end
    end
end

-- Re-sets one existing anchor with y + dy. Never clears other anchors.
local function Nudge(region, wantPoint, dy)
    local point, rel, relPoint, x, y = FindPoint(region, wantPoint)
    if point then
        region:SetPoint(point, rel, relPoint, x, y + dy)
        return y + dy
    end
end

local function LayoutDeferred()
    return InCombatLockdown() and QuestScrollFrame:IsProtected()
end

local function CanApplyLayout()
    local scroll = QuestScrollFrame
    return scroll.SearchBox and scroll.SettingsDropdown and scroll.BorderFrame
        and FindPoint(scroll, "TOPLEFT")
        and FindPoint(scroll.SearchBox)
        and FindPoint(scroll.SettingsDropdown, "TOPRIGHT")
        and true or false
end

local function CreateStripPiece(strip, atlas)
    local texture = strip:CreateTexture(nil, "BACKGROUND")
    texture:SetAtlas(atlas)
    texture:SetSize(8, STRIP_HEIGHT)
    return texture
end

local function CreateStrip()
    local strip = CreateFrame("Frame", nil, QuestScrollFrame) -- mouse not enabled
    strip:SetSize(STRIP_WIDTH, STRIP_HEIGHT)
    strip:SetPoint("BOTTOMLEFT", QuestScrollFrame, "TOPLEFT", 6, 10)
    strip:SetFrameLevel(QuestScrollFrame:GetFrameLevel() + 2)

    strip.Left = CreateStripPiece(strip, "common-search-border-left")
    strip.Left:SetPoint("LEFT", strip, "LEFT", 0, 0)
    strip.Right = CreateStripPiece(strip, "common-search-border-right")
    strip.Right:SetPoint("RIGHT", strip, "RIGHT", 0, 0)
    strip.Middle = CreateStripPiece(strip, "common-search-border-middle")
    strip.Middle:SetPoint("LEFT", strip.Left, "RIGHT", 0, 0)
    strip.Middle:SetPoint("RIGHT", strip.Right, "LEFT", 0, 0)

    local control = CreateTriState(strip)
    control.isGlobal = true
    control:SetPoint("RIGHT", strip, "LEFT", CONTROL_RIGHT, 0)
    control:SetFrameLevel(strip:GetFrameLevel() + 2)

    strip.Count = strip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    strip.Count:SetPoint("RIGHT", control, "LEFT", -6, 0)
    strip.Count:SetJustifyH("RIGHT")

    strip.Label = strip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    strip.Label:SetPoint("LEFT", strip, "LEFT", 10, 0)
    strip.Label:SetPoint("RIGHT", strip.Count, "LEFT", -8, 0)
    strip.Label:SetJustifyH("LEFT")
    strip.Label:SetWordWrap(false)
    strip.Label:SetMaxLines(1)

    strip.Control = control
    Bulk.strip, Bulk.globalControl = strip, control
end

-- Applied once per session. Offsets are deltas, so an offset set by another
-- addon is preserved.
function Bulk:ApplyLayout()
    if self.layoutApplied then return end
    if not self.globalStripEnabled or not CanApplyLayout() then
        self.layoutPending = nil
        if not self.layoutLogged then
            self.layoutLogged = true
            core:Print(L.STRIP_UNAVAILABLE)
        end
        return
    end
    if LayoutDeferred() then
        self.layoutPending = true -- retried at PLAYER_REGEN_ENABLED
        return
    end

    local scroll = QuestScrollFrame
    self.stockOffsets = {
        scroll = select(5, FindPoint(scroll, "TOPLEFT")),
        search = select(5, FindPoint(scroll.SearchBox)),
        gear = select(5, FindPoint(scroll.SettingsDropdown, "TOPRIGHT")),
    }

    Nudge(scroll, "TOPLEFT", -SHIFT)
    self.searchY = Nudge(scroll.SearchBox, nil, SHIFT)
    Nudge(scroll.SettingsDropdown, "TOPRIGHT", SHIFT)

    self.layoutApplied, self.layoutPending = true, nil
    CreateStrip()
end

-- Moves the list down (or back) by the row below the strip and keeps the search
-- box, gear and strip where they are on screen (AD-05 section 5). Only deltas
-- are applied, so repeating a value cannot drift. Returns the offset in effect.
function Bulk:SetExtraOffset(extra)
    self.extraWanted = extra
    if not self.layoutApplied or not self.strip then return self.extraApplied end
    local d = extra - self.extraApplied
    if d == 0 then return self.extraApplied end
    if LayoutDeferred() then return self.extraApplied end -- retried at PLAYER_REGEN_ENABLED

    local scroll = QuestScrollFrame
    Nudge(scroll, "TOPLEFT", -d)
    self.searchY = Nudge(scroll.SearchBox, nil, d)
    Nudge(scroll.SettingsDropdown, "TOPRIGHT", d)
    -- our own frame: one anchor, re-set
    self.strip:SetPoint("BOTTOMLEFT", scroll, "TOPLEFT", 6, 10 + extra)
    self.extraApplied = extra
    return extra
end

-- Blizzard's gamepad setup puts the search box back at its stock offset, which
-- would hide it behind the strip. An already shifted anchor does not match.
function Bulk:EnsureLayout()
    if not self.layoutApplied then return end
    local _, rel, _, _, y = QuestScrollFrame.SearchBox:GetPoint(1)
    if rel == QuestScrollFrame and math.abs(y - self.stockOffsets.search) < 0.5
        and not LayoutDeferred() then
        self.searchY = Nudge(QuestScrollFrame.SearchBox, nil, SHIFT + self.extraApplied)
    end
end

-- Refresh -----------------------------------------------------------------

local function Bind(control, scope, search, blocked)
    control.scope, control.searchActive = scope, search.active
    control:SetTriState((Model.state(scope)), blocked)
end

local function RefreshStrip(search, blocked)
    local strip, control = Bulk.strip, Bulk.globalControl
    if not strip then return end

    local scope = Model.scopeQuests(nil, search)
    local state, tracked, total = Model.state(scope)
    Bind(control, scope, search, blocked)

    strip.Label:SetText(search.active and L.STRIP_TITLE_SEARCH or L.STRIP_TITLE)
    local count = search.active and L.STRIP_COUNT_SEARCH or L.STRIP_COUNT
    strip.Count:SetText(count:format(tracked, total))

    if blocked or state == "disabled" then
        strip.Label:SetTextColor(unpack(COLOR_DISABLED))
        strip.Count:SetTextColor(unpack(COLOR_DISABLED))
    else
        strip.Label:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
        strip.Count:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
    end
end

-- One control per active header. Headers released to the pool are hidden by
-- Blizzard, which hides their control with them.
local function BindZones(snapshot, search, blocked)
    for header in QuestScrollFrame.headerFramePool:EnumerateActive() do
        local c = Bulk.zoneControls[header]
        if not c then
            c = CreateTriState(header)
            c:SetPoint("RIGHT", header.CollapseButton, "LEFT", -3, 0)
            Bulk.zoneControls[header] = c
        end
        c:SetFrameLevel(header:GetFrameLevel() + 2)

        header.ButtonText:SetPoint("RIGHT", c, "LEFT", -4, 0)
        header.ButtonText:SetWordWrap(false)
        header.ButtonText:SetMaxLines(1)

        local zone = snapshot.zonesByHeaderIndex[header.questLogIndex]
        c.headerIndex = header.questLogIndex
        c.zoneTitle = zone and zone.title -- checked again at click time
        -- scopeQuests(nil) is the global scope, so an unknown header gets none
        Bind(c, zone and Model.scopeQuests(zone, search) or {}, search, blocked)
        c:Show()
    end
end

local function RedrawTooltip(control)
    if not OwnsTooltip(control) then return end
    if control:IsVisible() then
        ShowTooltip(control)
    else
        GameTooltip:Hide()
    end
end

function Bulk:Refresh()
    if not self.enabled or not QuestScrollFrame:IsVisible() then return end
    self:EnsureLayout()

    local snapshot = Model:Build()
    local search = Model:Search()
    local blocked = CombatBlocked()

    RefreshStrip(search, blocked)
    BindZones(snapshot, search, blocked)
    -- QLH-007: loads later; given this pass's snapshot so the log is read once
    if core.Abandon then core.Abandon:Refresh(snapshot, search) end

    if self.globalControl then RedrawTooltip(self.globalControl) end
    for _, control in pairs(self.zoneControls) do
        RedrawTooltip(control)
    end
end

-- Click -------------------------------------------------------------------

-- Returns the number of quests added.
local function ApplyPlan(p, cap)
    local added = 0
    for _, questID in ipairs(p.ids) do
        if p.op == "track" then
            -- checked before each add so the client emits no error per quest
            if C_QuestLog.GetNumQuestWatches() >= cap then break end
            if C_QuestLog.AddQuestWatch(questID) then added = added + 1 end
        elseif CanRemoveWatch() then
            C_QuestLog.RemoveQuestWatch(questID)
        end
    end
    return added
end

local function ShowCapMessage(cap, added, left)
    UIErrorsFrame:AddMessage(L.CAP_MSG:format(cap, added, left), YELLOW_FONT_COLOR:GetRGB())
end

-- Zone and global controls share this. Everything is read fresh: log indices
-- may have moved since the control was drawn.
function Bulk:Execute(control)
    if busy or not control:IsEnabled() or CombatBlocked() then return end

    local snapshot = Model:Build()
    local zone
    if not control.isGlobal then
        zone = snapshot.zonesByHeaderIndex[control.headerIndex]
        if not zone or zone.title ~= control.zoneTitle then
            self:Refresh()
            return
        end
    end

    local cap = Model:Cap()
    local scope = Model.scopeQuests(zone, Model:Search())
    local p = Model.plan(scope, C_QuestLog.GetNumQuestWatches(), cap)

    busy = true
    local ok, added = pcall(ApplyPlan, p, cap)
    busy = false
    if not ok then error(added, 0) end

    PlaySound(p.op == "track" and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON
        or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)

    if p.op == "track" then
        local left = p.skipped + (#p.ids - added)
        if left > 0 then ShowCapMessage(cap, added, left) end
    end
    self:Refresh()
end

-- Setup -------------------------------------------------------------------

-- PLAYER_LOGIN. A missing hook target disables these controls only.
function Bulk:Init()
    if self.initialized then return end
    self.initialized = true

    if type(QuestLogQuests_Update) ~= "function" or not QuestScrollFrame
        or not QuestScrollFrame.headerFramePool then
        core:Print(L.BULK_UNAVAILABLE)
        return
    end

    self.enabled = true
    self:ApplyLayout()

    hooksecurefunc("QuestLogQuests_Update", function()
        if not busy then Bulk:Refresh() end
    end)
    QuestScrollFrame:HookScript("OnShow", function() Bulk:Refresh() end)
    self.hooksInstalled = true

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

Chain("PLAYER_LOGIN", function() Bulk:Init() end)

Chain("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    if not Bulk.bulkInCombat then Bulk:Refresh() end
end)

Chain("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    if Bulk.layoutPending then
        Bulk:ApplyLayout()
        Bulk:Refresh()
    elseif Bulk.extraWanted ~= Bulk.extraApplied or not Bulk.bulkInCombat then
        Bulk:Refresh()
    end
end)

-- The Abandon All button (AD-05 sections 8 and 10): the row under the filter
-- strip, shown while at least one quest is targeted, its tooltip, and the
-- sources that refresh it or interrupt a run (section 9.7). No quest is
-- selected or abandoned here, and no Blizzard abandon popup is ever touched.

local _, core = ...

-- Kill switch (AD-05 section 10). A code constant, not a user option.
local ABANDON_ENABLED = true -- false: no button, no layout change and no run

local L = core.L
local Model = core.Model
local AM = core.AbandonModel

local BUTTON_MIN, BUTTON_MAX, BUTTON_PAD, BUTTON_HEIGHT = 120, 303, 32, 22
local REVEAL_GUARD = 0.3      -- seconds a newly revealed button ignores clicks
local TIP_ROOM = 300          -- screen needed right of the strip for the tooltip
local NATIVE_POPUPS = { ABANDON_QUEST = true, ABANDON_QUEST_WITH_ITEMS = true }
local LEFT_ORDER = { "disabled", "cannot", "waiting", "dungeon", "completed" }

local COLOR_TITLE = { 1, 1, 1 }                        -- #FFFFFF
local COLOR_COUNT = { 1, 0.82, 0 }                     -- #FFD100
local COLOR_ACTION = { 30 / 255, 235 / 255, 30 / 255 } -- #1EEB1E
local COLOR_NOTE = { 1, 140 / 255, 64 / 255 }          -- #FF8C40
local COLOR_REASON = { 1, 64 / 255, 64 / 255 }         -- #FF4040

local Abandon = {
    enabled = ABANDON_ENABLED,
    current = nil, -- the last AM.Evaluate result, with its context and search state
}
core.Abandon = Abandon

local requested = {}         -- [questID] = true: quest data asked for this session
local revealedAt = 0
local refreshQueued = false
local inCombat = false       -- InCombatLockdown() lags PLAYER_REGEN_DISABLED

local function InCombat()
    return (inCombat or InCombatLockdown()) and true or false
end

local function NativePopupOpen()
    if type(StaticPopup_Visible) ~= "function" then return false end
    for which in pairs(NATIVE_POPUPS) do
        if StaticPopup_Visible(which) then return true end
    end
    return false
end

-- Tooltip -----------------------------------------------------------------

local function AddLine(text, color)
    GameTooltip:AddLine(text, color[1], color[2], color[3], true)
end

-- Beside the log, or at the button when the screen ends too close to the strip.
local function PlaceTooltip(button)
    local strip = core.Bulk.strip
    local right, edge = strip:GetRight(), UIParent:GetRight()
    local scale = strip:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if right and edge and (right + TIP_ROOM) * scale > edge then
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_NONE")
    GameTooltip:SetPoint("TOPLEFT", strip, "TOPRIGHT", 28, -26)
end

local function AddTargetLines(current)
    local result, ctx = current.result, current.ctx

    AddLine(L.ABANDON_TIP_COUNT:format(#result.targets), COLOR_COUNT)
    if ctx.mode == "filter" then
        AddLine(L.ABANDON_TIP_FILTERS:format(core.AbandonRun:FilterList(ctx)), COLOR_TITLE)
    else
        AddLine(L.ABANDON_TIP_MANUAL, COLOR_TITLE)
    end
    if ctx.exclude then AddLine(L.ABANDON_TIP_EXCLUDE, COLOR_TITLE) end
    if current.searching then AddLine(L.ABANDON_TIP_SEARCH, COLOR_NOTE) end

    if #result.leftOut > 0 then
        AddLine(L.ABANDON_TIP_LEFT:format(#result.leftOut), COLOR_NOTE)
        for _, reason in ipairs(LEFT_ORDER) do
            local count = result.leftCounts[reason]
            if count then
                AddLine(L.ABANDON_TIP_LEFT_LINE:format(count,
                    L["ABANDON_SHORT_" .. reason:upper()]), COLOR_NOTE)
            end
        end
    end

    AddLine(L.ABANDON_TIP_ITEMS, COLOR_NOTE)
    if NativePopupOpen() then AddLine(L.ABANDON_TIP_NATIVE, COLOR_NOTE) end
    AddLine(L.ABANDON_TIP_ACTION, COLOR_ACTION)
end

local function ShowTooltip(button)
    if not Abandon.current then return end
    PlaceTooltip(button)
    GameTooltip:SetText(L.ABANDON_ALL, COLOR_TITLE[1], COLOR_TITLE[2], COLOR_TITLE[3])
    if InCombat() then
        AddLine(L.ABANDON_TIP_COMBAT_1, COLOR_REASON)
        AddLine(L.ABANDON_TIP_COMBAT_2, COLOR_REASON)
    else
        AddTargetLines(Abandon.current)
    end
    GameTooltip:Show()
end

local function HideTooltip(button)
    if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

-- Button ------------------------------------------------------------------

local function OnClick()
    if InCombat() or GetTime() < revealedAt + REVEAL_GUARD then return end
    core.AbandonRun:Start()
end

-- Built once, and only under an existing header strip (BR-3).
function Abandon:Ensure()
    if not self.enabled or self.button then return end
    local strip = core.Bulk.strip
    if not strip then return end

    local b = CreateFrame("Button", nil, QuestScrollFrame, "UIPanelButtonTemplate")
    b:SetText(L.ABANDON_ALL)
    local textWidth = b.GetTextWidth and b:GetTextWidth() or 0
    b:SetSize(math.min(BUTTON_MAX, math.max(BUTTON_MIN, math.ceil(textWidth) + BUTTON_PAD)),
        BUTTON_HEIGHT)
    b:SetPoint("TOP", strip, "BOTTOM", 0, -2)
    b:SetFrameLevel(QuestScrollFrame:GetFrameLevel() + 2)
    b:SetMotionScriptsWhileDisabled(true)
    b:RegisterForClicks("LeftButtonUp")
    b:Hide()
    b:SetScript("OnClick", OnClick)
    b:SetScript("OnEnter", ShowTooltip)
    b:SetScript("OnLeave", HideTooltip)
    b:SetScript("OnHide", HideTooltip)
    self.button = b
end

-- Refresh -----------------------------------------------------------------

-- The enabled state, and the tooltip if it is on the button.
local function UpdateState(b)
    b:SetEnabled(not InCombat())
    if not GameTooltip:IsOwned(b) then return end
    if b:IsShown() then ShowTooltip(b) else GameTooltip:Hide() end
end

-- Asks once per session for the data of each quest held back for lack of it.
local function RequestQuestData(leftOut)
    if type(C_QuestLog.RequestLoadQuestByID) ~= "function" then return end
    for _, left in ipairs(leftOut) do
        local id = left.quest.questID
        if left.reason == "waiting" and not requested[id] then
            requested[id] = true
            C_QuestLog.RequestLoadQuestByID(id)
        end
    end
end

-- Called by Bulk:Refresh with that pass's snapshot and search.
function Abandon:Refresh(snapshot, search)
    local b = self.button
    -- A run selecting quests redraws the log; those redraws change nothing.
    if not b or core.AbandonRun:IsInspecting() then return end

    local ctx = AM.Context(core.Filters)
    local result = AM.Evaluate(snapshot, search, ctx, UnitLevel("player"))
    self.current = { result = result, ctx = ctx, searching = search and search.active }
    RequestQuestData(result.leftOut)

    -- Asked on every pass, so a change deferred by combat is applied later.
    local row = core.Bulk.abandonRow
    local want = #result.targets >= 1
    local applied = core.Bulk:SetExtraOffset(want and row or 0)

    -- Without its row the button would cover the list, so it stays hidden.
    local show = want and applied == row
    if show and not b:IsShown() then revealedAt = GetTime() end
    b:SetShown(show)
    UpdateState(b)
end

-- One list refresh on the next frame, however many changes ask for it.
function Abandon:RequestRefresh()
    if refreshQueued or not self.button then return end
    refreshQueued = true
    C_Timer.After(0, function()
        refreshQueued = false
        core.Bulk:Refresh()
    end)
end

-- Called by Filters after any change to the boxes or the Filter Mode, whether
-- or not a watch changed.
function Abandon:OnFiltersChanged()
    core.AbandonRun:CheckFilters()
    self:RequestRefresh()
end

-- Setup -------------------------------------------------------------------

-- PLAYER_LOGIN, after the strip is built.
function Abandon:Init()
    if self.initialized or not self.enabled then return end
    self.initialized = true

    if QuestScrollFrame then
        -- The map closing, maximising or showing quest details hides the list.
        QuestScrollFrame:HookScript("OnHide", function()
            core.AbandonRun:Interrupt("closed")
        end)
    end
    if type(StaticPopup_Show) == "function" then
        hooksecurefunc("StaticPopup_Show", function(which)
            if NATIVE_POPUPS[which] then core.AbandonRun:Interrupt("native") end
        end)
    end

    self:Ensure()
    core.Bulk:Refresh()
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

Chain("PLAYER_LOGIN", function() Abandon:Init() end)

Chain("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    if not Abandon.initialized then return end
    core.AbandonRun:Interrupt("combat") -- before lockdown begins
    core.Bulk:Refresh()
end)

Chain("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    if not Abandon.initialized then return end
    if Abandon.button then
        -- Bulk's handler, which runs first, has already refreshed the list if
        -- combat deferred an offset; Refresh asks for it again on every pass.
        UpdateState(Abandon.button)
    else
        Abandon:Ensure() -- the strip may only just have been built
        if Abandon.button then core.Bulk:Refresh() end
    end
end)

Chain("QUEST_DATA_LOAD_RESULT", function() Abandon:RequestRefresh() end)

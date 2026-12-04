local _, core = ...

-- Owns the autoQuestWatch CVar for the session only (AD-01 section 5). Blizzard's
-- own handlers read the CVar, so no quest event is hooked here. The player's
-- value is put back at logout, so removing the addon needs no cleanup.

local AT = {}
core.AutoTrack = AT

local CVAR = "autoQuestWatch"
local applying = false       -- ignores the CVAR_UPDATE raised by our own write
local reassertQueued = false

local function SetCVarSafe(value)
    applying = true
    local ok, success = pcall(C_CVar.SetCVar, CVAR, value)
    applying = false
    return ok and success and true or false
end

-- A failed write is retried after combat; outside combat it means the CVar is
-- not writable on this client.
local function OnWriteFailed()
    if InCombatLockdown() then
        core.applyPending = true
    else
        core.autoTrackUnavailable = true
    end
end

function AT:IsAvailable()
    return C_CVar.GetCVar(CVAR) ~= nil
end

-- Writes the player's own value back. Ownership is left unchanged.
function AT:Restore()
    local c = core.db and core.db.cvar
    if not c or not c.owned then return true end

    local cur = C_CVar.GetCVar(CVAR)
    if cur == nil then return false end

    local prior = c.prior or "1"
    return cur == prior or SetCVarSafe(prior)
end

-- Effective suppression: the player's setting, or a hold while any quest filter
-- is active (AD-03 R10). The hold never changes the setting.
function AT:IsSuppressing()
    if core.db.suppressAutoTrack then return true end
    return (core.Filters and core.Filters:HasActive()) and true or false
end

-- Brings the CVar in line with effective suppression. Safe to call repeatedly.
function AT:Apply()
    local db = core.db
    if not db then return end

    local cur = C_CVar.GetCVar(CVAR)
    if cur == nil then
        core.autoTrackUnavailable = true
        return
    end

    local c = db.cvar
    if self:IsSuppressing() then
        if not c.owned then
            c.prior, c.owned = (cur == "0") and "0" or "1", true
        elseif cur ~= "0" then
            c.prior = "1" -- restored at the last logout, or changed externally
        end
        if cur == "0" or SetCVarSafe("0") then
            core.autoTrackUnavailable = nil
        else
            OnWriteFailed()
        end
    elseif c.owned then
        if self:Restore() then
            c.owned, c.prior = false, nil
            core.autoTrackUnavailable = nil
        else
            OnWriteFailed() -- keep ownership so the value can still be restored
        end
    end
end

-- PLAYER_LOGOUT, which also fires on /reload. Ownership persists, so the next
-- PLAYER_LOGIN applies suppression again.
function AT:OnLogout()
    self:Restore()
end

-- The one writer of the setting, used by the gear menu and /qlh.
function AT:SetSuppressed(on)
    on = not not on
    if core.db.suppressAutoTrack == on then return end
    core.db.suppressAutoTrack = on
    self:Apply()
    if core.Options then
        core.Options:NotifyAutoTrack()
    end
end

function AT:OnCVarUpdate(name, value)
    if applying or name ~= CVAR then return end

    local db = core.db
    if not db or value == "0" or not self:IsSuppressing() then return end

    db.cvar.prior = "1" -- someone wanted it on; give that back later
    if reassertQueued then return end
    reassertQueued = true
    C_Timer.After(0, function() -- next frame, never recursively
        reassertQueued = false
        AT:Apply()
    end)
end

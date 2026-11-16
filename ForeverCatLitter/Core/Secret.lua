-- Secret values and combat restrictions (WoW Forever uses Midnight's 12.x addon rules).
--
-- In combat, power, cooldown timings and auras come back as sealed "secret" values. Addon code may
-- hand them to widgets (StatusBar:SetValue, FontString:SetText, SetAlpha ...) but may not compare
-- them, do arithmetic on them or branch on them. Everything in this addon that touches game values
-- goes through the helpers here. See docs/api-notes.md.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local issecretvalue = issecretvalue

function ns.IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value) or false
end

-- The value if it's an ordinary one, nil if it's secret (or nil).
function ns.Plain(value)
    if value == nil or (issecretvalue ~= nil and issecretvalue(value)) then
        return nil
    end
    return value
end

-- A plain number or nil.
function ns.PlainNumber(value)
    if value == nil or (issecretvalue ~= nil and issecretvalue(value)) or type(value) ~= "number" then
        return nil
    end
    return value
end

---------------------------------------------------------------------------------------------------
-- Restriction state. InCombatLockdown() alone isn't enough: in battlegrounds auras are secret out
-- of combat too. One message, RESTRICTION_CHANGED(active), when the answer flips.
---------------------------------------------------------------------------------------------------
local restricted = false

local function Compute()
    if C_Secrets then
        local ok, auras = pcall(function()
            return C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
        end)
        if ok and auras and not ns.IsSecret(auras) then
            return true
        end
        local ok2, cooldowns = pcall(function()
            return C_Secrets.ShouldCooldownsBeSecret and C_Secrets.ShouldCooldownsBeSecret()
        end)
        if ok2 and cooldowns and not ns.IsSecret(cooldowns) then
            return true
        end
    end
    return InCombatLockdown and InCombatLockdown() or false
end

function ns.Restricted()
    return restricted
end

local function Check()
    local now = Compute()
    if now ~= restricted then
        restricted = now
        ns.Fire("RESTRICTION_CHANGED", now)
    end
end

for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_IN_COMBAT_CHANGED", "ENCOUNTER_STATE_CHANGED",
    "PVP_MATCH_ACTIVE", "PVP_MATCH_COMPLETE", "PVP_MATCH_INACTIVE",
}) do
    ns.On(event, function()
        Check()
        -- The flags can lag the event by a frame (seen by ForeverAuras); look again.
        C_Timer.After(0, Check)
    end)
end

---------------------------------------------------------------------------------------------------
-- Step curves: the only way to make a decision from secret power. The engine evaluates the curve
-- against the unit's power fraction (UnitPowerPercent), so the secret never reaches Lua; the result
-- goes straight to SetAlpha.
---------------------------------------------------------------------------------------------------
ns.CAN_CURVE = UnitPowerPercent ~= nil and C_CurveUtil ~= nil and C_CurveUtil.CreateCurve ~= nil
    and Enum ~= nil and Enum.LuaCurveType ~= nil and Enum.LuaCurveType.Step ~= nil

-- A curve that is 1 for power fractions in [from, to) and 0 elsewhere. `to` nil means no upper
-- end. Returns nil if curves aren't available or creation fails (it can, in combat).
function ns.BandCurve(from, to)
    if not ns.CAN_CURVE then
        return nil
    end
    local ok, curve = pcall(function()
        local c = C_CurveUtil.CreateCurve()
        c:SetType(Enum.LuaCurveType.Step)
        if from > 0 then
            c:AddPoint(0, 0)
            c:AddPoint(from, 1)
        else
            c:AddPoint(0, 1)
        end
        if to then
            c:AddPoint(to, 0)
        end
        return c
    end)
    if ok then
        return curve
    end
    return nil
end

-- Evaluates a band curve against the player's power; the result may be secret, so callers pass it
-- on to SetAlpha untouched. Returns nil on failure.
function ns.EvalPowerCurve(powerType, curve)
    if not curve then
        return nil
    end
    local ok, result = pcall(UnitPowerPercent, "player", powerType, false, curve)
    if ok then
        return result
    end
    return nil
end

-- Power as a 0-100 percentage computed engine-side (secret in combat; fine for SetText/format).
function ns.PowerPercent(powerType)
    if UnitPowerPercent and CurveConstants and CurveConstants.ScaleTo100 then
        local ok, result = pcall(UnitPowerPercent, "player", powerType, false, CurveConstants.ScaleTo100)
        if ok then
            return result
        end
    end
    local current, maximum = ns.PlainNumber(UnitPower("player", powerType)), ns.PlainNumber(UnitPowerMax("player", powerType))
    if current and maximum and maximum > 0 then
        return current / maximum * 100
    end
    return nil
end

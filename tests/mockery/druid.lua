-- A druid for Addon Mockery Forever (github.com/Mortarworks/AddonMockeryForever, MIT): its generic
-- game is a mage who never fights. This layer, run after the tool's own files, adds forms, power,
-- cooldowns, a target and combat with secret values. tools/mockery.py puts the pieces together.
--
-- What it can't do: a secret in a plain `if`, and what the engine draws in an AuraContainer.
DRUID = {
    combat = false, form = nil, combo = 0, target = false, dead = false,
    power = { [0] = 5000, [1] = 40, [3] = 80, [4] = 0 }, max = { [0] = 8000, [1] = 100, [3] = 100, [4] = 5 },
    cooldowns = {}, -- [spellID] = { start, duration }
    gcdUntil = 0,
    inCooldownEvent = false,
    -- true: isOnGCD misreads outside SPELL_UPDATE_COOLDOWN, which Blizzard's docs warn about
    -- (SpellSharedDocumentation.lua). How it misreads in the real client is not known; this is the worst case.
    gcdFlagLies = false,
    misuse = {},
}
local D = DRUID

-- Secrets: any operation on one is an error, as in the client.
local meta, inside = {}, setmetatable({}, { __mode = "k" })
for _, op in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__unm", "__lt", "__le", "__eq", "__concat", "__call", "__index", "__newindex", "__len" }) do
    meta[op] = function() error("secret value used in " .. op, 2) end
end
meta.__tostring = function(s) return tostring(inside[s]) end
function issecretvalue(v) return type(v) == "table" and getmetatable(v) == meta end
local function Reveal(v) if issecretvalue(v) then return inside[v] end return v end
DRUID.Reveal = Reveal
local function Seal(v)
    if not D.combat then return v end
    local s = setmetatable({}, meta)
    inside[s] = v
    return s
end
local format = string.format
string.format = function(text, ...)
    local args = { n = select("#", ...), ... }
    for i = 1, args.n do args[i] = Reveal(args[i]) end
    return format(text, table.unpack(args, 1, args.n))
end

-- The character
function UnitClass(unit) if unit == "player" then return "Druid", "DRUID", 11 end end
function UnitExists(unit) return unit == "player" or (unit == "target" and D.target) end
function UnitCanAttack() return D.target end
function UnitIsDeadOrGhost(unit) return unit == "target" and D.dead end
function InCombatLockdown() return D.combat end
function UnitAffectingCombat() return D.combat end
function UnitPowerType() return D.form == 1 and 3 or (D.form == 5 or D.form == 8) and 1 or 0 end
function UnitPower(_, kind) return Seal(D.power[kind or UnitPowerType()] or 0) end
function UnitPowerMax(_, kind) return Seal(D.max[kind or UnitPowerType()] or 0) end
function GetComboPoints() return Seal(D.combo) end
function UnitHealth() return Seal(9000) end
function UnitHealthMax() return Seal(10000) end
function GetShapeshiftFormID() return D.form end
function GetNumShapeshiftForms() return 0 end
function IsPlayerSpell() return true end
function UnitCreatureType() return Seal("Beast"), Seal(1) end
C_Secrets = { ShouldAurasBeSecret = function() return D.combat end, ShouldCooldownsBeSecret = function() return D.combat end }

-- Curves: the engine evaluates them, Lua only gets a sealed answer.
CurveConstants = CurveConstants or {}
CurveConstants.ScaleTo100 = CurveConstants.ScaleTo100 or {}
local function Curve()
    local c = { points = {} }
    function c:SetType() end
    function c:AddPoint(x, y) self.points[#self.points + 1] = { x, y } end
    function c:At(x)
        local value = 0
        for _, p in ipairs(self.points) do if x >= p[1] then value = p[2] end end
        return value
    end
    return c
end
C_CurveUtil = { CreateCurve = Curve, CreateColorCurve = Curve }
local function Percent(fraction, curve) return Seal(curve and curve.At and curve:At(fraction) or fraction * 100) end
function UnitPowerPercent(_, kind, _, curve) return Percent((D.power[kind] or 0) / (D.max[kind] or 1), curve) end
function UnitHealthPercent(_, _, curve) return Percent(0.9, curve) end

-- Spells
C_Spell = C_Spell or {}
function C_Spell.GetSpellName(id) return "Spell " .. id end
function C_Spell.GetSpellTexture() return "Interface\\Icons\\Ability_Druid_CatForm" end
function C_Spell.GetSpellInfo(key)
    local id = tonumber(key) or tonumber(tostring(key):match("^Spell (%d+)$"))
    return id and { spellID = id, name = "Spell " .. id } or nil
end
function C_Spell.IsCurrentSpell() return false end
function C_Spell.IsSpellUsable() return true, false end
function C_Spell.IsSpellInRange() return D.target and Seal(true) or nil end
function C_Spell.EnableSpellRangeCheck() end
function C_Spell.GetSpellPowerCost() return {} end
function C_Spell.GetSpellCooldown(id)
    local now, own = GetTime(), D.cooldowns[id]
    local ownEnd = own and own[1] + own[2] or 0
    local onGCD = D.gcdUntil > now and D.gcdUntil > ownEnd
    if D.gcdFlagLies and not D.inCooldownEvent and ownEnd > now then onGCD = true end
    local active = ownEnd > now or D.gcdUntil > now
    return { isEnabled = true, isActive = active, isOnGCD = active and onGCD or false,
        startTime = Seal(own and own[1] or 0), duration = Seal(own and own[2] or 0), modRate = Seal(1) }
end
function C_Spell.GetSpellCooldownDuration(id) return { spell = id } end

-- Widgets: remember what the addon drew
local Widget = getmetatable(UIParent).__index
function Widget:SetCooldownFromDurationObject(duration) rawset(self, "_drawn", duration) end
function Widget:SetCooldown(start, duration)
    if issecretvalue(start) or issecretvalue(duration) then D.misuse["SetCooldown got a secret"] = true end
    rawset(self, "_drawn", { start, duration })
end
function Widget:Clear() rawset(self, "_drawn", nil) end
-- The tool has no RegisterUnitEvent: without this, power and aura events never reach the addon.
local units = setmetatable({}, { __mode = "k" })
function Widget:RegisterUnitEvent(event, ...)
    units[self] = units[self] or {}
    units[self][event] = {}
    for _, unit in ipairs({ ... }) do units[self][event][unit] = true end
    self:RegisterEvent(event)
end
local SetScript = Widget.SetScript
function Widget:SetScript(name, handler)
    if name ~= "OnEvent" or not handler then return SetScript(self, name, handler) end
    return SetScript(self, name, function(frame, event, unit, ...)
        local only = units[frame] and units[frame][event]
        if only and not only[unit] then return end
        return handler(frame, event, unit, ...)
    end)
end

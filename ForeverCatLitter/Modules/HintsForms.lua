-- Bear and moonkin hints: gold borders on cooldown icons, from the wowsims Forever bear
-- (feralbear/apls/adaptive) and balance (balance/apls/default) rotations, plus marks on the main
-- bar. Their aura timers (Lacerate, Faerie Fire, Demoralizing Roar, Moonfire, Insect Swarm,
-- Eclipse) are in Hints.lua with the cat ones.
--
--   Bear
--     Primal Bite   ready and rage at its cost
--     Maul          rage at the Maul threshold (20); while Primal Bite is ready, enough for both
--                   ("Maul leaves rage for a nearby Primal Bite")
--     Enrage        ready and too little rage for the next attack (Primal Bite if ready, else
--                   Lacerate)
--     Barkskin      ready and health at or below 60%
--     Frenzied Reg. ready and health below 25%
--     marks         Maul threshold and Primal Bite's cost on the rage bar
--   Moonkin
--     Innervate     ready and mana at or below 40%
--     mark          Innervate's threshold on the mana bar
--
-- Rage, mana and health are secret in combat: each border is a frame shown while the spell is off
-- cooldown (a plain fact) whose alpha is a step curve evaluated by the engine. Which threshold
-- applies (Primal Bite ready or not) is plain, so the curve is chosen in Lua and cached.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local HF = ns.NewModule("HintsForms")
local Hints = ns.modules.Hints
local S = ns.Spells
local RAGE, MANA = Enum.PowerType.Rage, Enum.PowerType.Mana

local RANKS = ns.GameData.ranks -- generated from wowsims Forever (Core/GameData.lua)
local PRIMAL_BITE, MAUL, ENRAGE, LACERATE = RANKS.PrimalBite[1], RANKS.Maul[1], RANKS.Enrage[1], RANKS.Lacerate[1]
local BARKSKIN, FRENZIED, INNERVATE = RANKS.Barkskin[1], RANKS.FrenziedRegeneration[1], RANKS.Innervate[1]
-- Every rank of each, for finding its cooldown icon whichever rank the row shows.
local RANKS_OF = {
    [PRIMAL_BITE] = RANKS.PrimalBite, [MAUL] = RANKS.Maul, [ENRAGE] = RANKS.Enrage,
    [BARKSKIN] = RANKS.Barkskin, [FRENZIED] = RANKS.FrenziedRegeneration, [INNERVATE] = RANKS.Innervate,
}

local layer = CreateFrame("Frame", nil, ns.hud)
layer:SetAllPoints(ns.hud)
layer:SetFrameLevel(ns.hud:GetFrameLevel() + 12)
layer:Hide()

-- A border that shows while its spell is off cooldown; `ring` alpha comes from a curve.
local function ReadyRing()
    local holder = CreateFrame("Frame", nil, layer)
    holder:Hide()
    holder.ring = Hints.CreateRing(holder, nil)
    holder.ring:SetAllPoints(holder)
    return holder
end

local function Bear()
    return ns.db.hints.bear
end
local function Moonkin()
    return ns.db.hints.moonkin
end

local maxPower = { [RAGE] = 100, [MANA] = 0 }
local function MaxPower(power)
    local maximum = ns.PlainNumber(UnitPowerMax("player", power))
    if maximum and maximum > 0 then
        maxPower[power] = maximum
    end
    return maxPower[power]
end

-- Cost of the highest known rank, or nil.
local function Cost(spell, power)
    local known = S.Known(spell)
    return known and S.Cost(known, power) or nil
end

local function Ready(spell)
    local known = S.Known(spell)
    return known ~= nil and ns.modules.Cooldowns.SpellOnCooldown(known) == false
end

local function MaulRage()
    local threshold = Bear().maulRage
    if Ready(PRIMAL_BITE) then
        local maul, bite = Cost(MAUL, RAGE), Cost(PRIMAL_BITE, RAGE)
        if maul and bite then
            threshold = math.max(threshold, maul + bite)
        end
    end
    return threshold
end
HF.MaulRage = MaulRage

local function NextAttackCost()
    if Ready(PRIMAL_BITE) then
        return Cost(PRIMAL_BITE, RAGE)
    end
    return Cost(LACERATE, RAGE)
end

-- key, form, spell, the switch, what is read (power type or "health"), and the band [from, to) in
-- the resource's own units (rage, percent).
local DEFS = {
    { key = "primalBite", form = "bear", spell = PRIMAL_BITE, on = function() return Bear().primalBite end, power = RAGE,
        band = function() local c = Cost(PRIMAL_BITE, RAGE); return c, nil end },
    { key = "maul", form = "bear", spell = MAUL, on = function() return Bear().maul end, power = RAGE,
        band = function() return MaulRage(), nil end },
    { key = "enrage", form = "bear", spell = ENRAGE, on = function() return Bear().enrage end, power = RAGE,
        band = function() local c = NextAttackCost(); if c then return 0, c end end },
    { key = "barkskin", form = "bear", spell = BARKSKIN, on = function() return Bear().defensives end, health = true,
        band = function() return 0, Bear().barkskinHealth + 0.5 end }, -- "at or below"
    { key = "frenzied", form = "bear", spell = FRENZIED, on = function() return Bear().defensives end, health = true,
        band = function() return 0, Bear().frenziedHealth end }, -- "below"
    { key = "innervate", form = "moonkin", spell = INNERVATE, on = function() return Moonkin().innervate end, power = MANA,
        band = function() return 0, Moonkin().innervateMana + 0.5 end, percent = true },
}
local byKey = {}
for _, def in ipairs(DEFS) do
    def.frame = ReadyRing()
    byKey[def.key] = def
end
HF.defs = byKey

---------------------------------------------------------------------------------------------------
-- Curves (cached by their band; made out of combat where possible)
---------------------------------------------------------------------------------------------------
local curves = {}
local function Band(from, to)
    local key = from .. ":" .. tostring(to)
    local curve = curves[key]
    if curve == nil then
        curve = ns.BandCurve(from, to) or false
        if curve then
            curves[key] = curve
        end
    end
    return curve or nil
end

-- The curve for a definition, as fractions of the resource; nil when its numbers are unknown.
local function CurveFor(def)
    local from, to = def.band()
    if from == nil and to == nil then
        return nil
    end
    if def.health or def.percent then
        return Band((from or 0) / 100, to and to / 100 or nil)
    end
    local maximum = MaxPower(def.power)
    if not (maximum and maximum > 0) then
        return nil
    end
    if from == nil or (to ~= nil and to <= 0) then
        return nil
    end
    return Band(from / maximum, to and to / maximum or nil)
end

local function Evaluate(def, curve)
    if not curve then
        return nil
    end
    if def.health then
        if not UnitHealthPercent then
            return nil
        end
        local ok, value = pcall(UnitHealthPercent, "player", false, curve)
        return ok and value or nil
    end
    return ns.EvalPowerCurve(def.power, curve)
end

---------------------------------------------------------------------------------------------------
-- Updates
---------------------------------------------------------------------------------------------------
local function UpdateDef(def)
    local frame = def.frame
    if not frame.icon then
        return
    end
    if ns.Forms.IsPreview() then
        frame:Show()
        frame.ring:SetAlpha((def.key == "primalBite" or def.key == "innervate") and 1 or 0)
        return
    end
    local ready = def.key == "maul" or Ready(def.spell)
    frame:SetShown(ready)
    if not ready then
        return
    end
    def.curve = CurveFor(def) or def.curve
    local value = Evaluate(def, def.curve)
    if value ~= nil then
        frame.ring:SetAlpha(value)
    else
        frame.ring:SetAlpha(0)
    end
end

local function UpdateAll()
    if not layer:IsShown() then
        return
    end
    for _, def in ipairs(DEFS) do
        UpdateDef(def)
    end
end
HF.UpdateAll = UpdateAll

-- SPELL_UPDATE_COOLDOWN fires many times a second in combat: update once a frame.
local queued = false
local function RunQueued()
    queued = false
    UpdateAll()
end
local function QueueUpdate()
    if not queued and layer:IsShown() then
        queued = true
        C_Timer.After(0, RunQueued)
    end
end

local function UpdateMatching(test)
    if not layer:IsShown() then
        return
    end
    for _, def in ipairs(DEFS) do
        if test(def) then
            UpdateDef(def)
        end
    end
end

local function IsRage(def)
    return def.power == RAGE
end
local function IsMana(def)
    return def.power == MANA
end
local function IsHealth(def)
    return def.health
end

---------------------------------------------------------------------------------------------------
-- Ticks on the main bar
---------------------------------------------------------------------------------------------------
local tickLayer = CreateFrame("Frame", nil, ns.hud)
tickLayer:Hide()
local ticks = {}
for _, key in ipairs({ "maul", "primalBite", "innervate" }) do
    local tick = CreateFrame("Frame", nil, tickLayer)
    tick.texture = tick:CreateTexture(nil, "OVERLAY")
    tick.texture:SetAllPoints(tick)
    tick.texture:SetTexture(ns.Media.WHITE)
    tick:Hide()
    ticks[key] = tick
end
HF.ticks = ticks

local function PlaceTicks()
    local cfg = ns.db.hints
    local kind = ns.Forms.kind
    local bar = ns.modules.ResourceBars.primary
    local formCfg = (kind == "bear" or kind == "moonkin") and cfg[kind]
    local show = formCfg and formCfg.enabled and formCfg.ticks and ns.db.primary.enabled and true or false
    tickLayer:SetShown(show)
    if not show then
        return
    end
    tickLayer:SetAllPoints(bar)
    tickLayer:SetFrameLevel(bar:GetFrameLevel() + 5)
    local preview = ns.Forms.IsPreview()
    if kind == "bear" then
        local rage = MaxPower(RAGE)
        local maul = Bear().maulRage
        local bite = Cost(PRIMAL_BITE, RAGE) or (preview and 15) or nil
        Hints.PlaceTick(ticks.maul, bar, maul / rage, cfg.tickColor, Bear().maul)
        Hints.PlaceTick(ticks.primalBite, bar, (bite or 0) / rage, cfg.tick5Color, Bear().primalBite and bite ~= nil)
        ticks.innervate:Hide()
    else
        ticks.maul:Hide()
        ticks.primalBite:Hide()
        Hints.PlaceTick(ticks.innervate, bar, Moonkin().innervateMana / 100, cfg.poolColor,
            Moonkin().innervate and (S.Known(INNERVATE) ~= nil or preview))
    end
end

---------------------------------------------------------------------------------------------------
-- Visibility
---------------------------------------------------------------------------------------------------
local function Attachments()
    local kind = ns.Forms.kind
    local on = Hints.FormOn(kind)
    for _, def in ipairs(DEFS) do
        local icon = on and def.form == kind and def.on() and Hints.FindIcon(RANKS_OF[def.spell]) or nil
        Hints.Attach(def.frame, icon)
    end
    UpdateAll()
end

local function ApplyForm()
    local kind = ns.Forms.kind
    layer:SetShown((kind == "bear" or kind == "moonkin") and Hints.FormOn(kind) and true or false)
    MaxPower(RAGE)
    MaxPower(MANA)
    Attachments()
    PlaceTicks()
end

function HF:Refresh()
    local color = ns.db.hints.glowColor
    for _, def in ipairs(DEFS) do
        Hints.ColorRing(def.frame.ring, color)
    end
    ApplyForm()
end

local function OnPower(_, _, token)
    if token == "RAGE" then
        UpdateMatching(IsRage)
    elseif token == "MANA" then
        UpdateMatching(IsMana)
    end
end

local function OnHealth()
    UpdateMatching(IsHealth)
end

function HF:OnEnable()
    ns.OnUnit("UNIT_POWER_FREQUENT", OnPower)
    ns.OnUnit("UNIT_HEALTH", OnHealth)
    ns.OnUnit("UNIT_MAXHEALTH", OnHealth)
    ns.On("SPELL_UPDATE_COOLDOWN", QueueUpdate)
    ns.On("PLAYER_REGEN_DISABLED", UpdateAll)
    ns.On("PLAYER_REGEN_ENABLED", ApplyForm)
    ns.On("PLAYER_ENTERING_WORLD", ApplyForm)
    ns.On("SPELLS_CHANGED", ApplyForm)
    ns.Listen("ROWS_BUILT", Attachments)
    ns.Listen("FORM_CHANGED", ApplyForm)
end

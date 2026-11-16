-- Cat rotation hints. Not a priority queue and not a row of their own: a hint is a highlighted
-- border on the cooldown icon of the ability it is about, plus tick marks on the energy bar.
-- Rules and default numbers follow the wowsims Forever feral rotation (docs/game-data.md). Every
-- hint has its own switch.
--
--   rip    Rip's time left on the target, drawn on Rip's icon; a red border when it is about to
--          run out
--   rake   the same for Rake
--   bite   a gold border on Ferocious Bite when its energy requirement is met at the current combo
--          points (4 or 5); a blue border ("pool") with 4+ points while energy is still short
--   power  a gold border on Shifting Power when it is ready, affordable, and energy is at or below
--          its ceiling
--   ticks  marks on the energy bar at the Bite requirement for 4 and 5 points (each appears once
--          you have that many points) and at Shifting Power's ceiling
--
-- A hint only shows if its ability is in one of the cooldown rows (track Rip, Rake, Ferocious Bite
-- and Shifting Power in the game's Cooldown Manager, or add them to a custom list).
--
-- All inputs are secret in combat, so no condition is evaluated in Lua:
--   * combo points gate a StatusBar (range n-1..n: full from n points on) fed the raw count;
--   * energy and mana thresholds are step curves evaluated by the engine, result -> SetAlpha;
--   * "A and B" is a frame whose alpha is A holding a child whose alpha/fill is B;
--   * debuff time left is an AuraContainer button whose duration text is a border texture, made
--     visible by a colour curve only below the threshold (ForeverAuras' technique).
-- Clearcasting (plain, from Clearcasting.lua) picks which Bite numbers apply. The build (Cat /
-- Shred or Hybrid / Claw) is detected from Shred's energy cost: Shredding Attacks lowers it.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Hints = ns.NewModule("Hints")
local Style = ns.Style
local S = ns.Spells
local ENERGY, MANA = Enum.PowerType.Energy, Enum.PowerType.Mana

local RIP, RAKE, BITE, SHRED = 1079, 1822, 22568, 5221
local RIP_RANKS = { 1079, 9492, 9493, 9752, 9894, 9896 }
local RAKE_RANKS = { 1822, 1823, 1824, 9904 }
local SHRED_BASE_COST = 60 -- without Shredding Attacks

ns.HINT_PRESETS = {
    shred = { bite4 = 75, bite4cc = 45, bite5 = 70, bite5cc = 40, power = 55, ripWindow = 3 },
    claw = { bite4 = 90, bite4cc = 90, bite5 = 70, bite5cc = 35, power = 53, ripWindow = 4 },
}

local RING = ns.MEDIA .. "Textures\\hint_ring"
local maxEnergy = 100

---------------------------------------------------------------------------------------------------
-- Build detection and numbers
---------------------------------------------------------------------------------------------------
-- "shred" (Shredding Attacks taken: Shred costs less than its base) or "claw".
function Hints.DetectBuild()
    local shred = S.Known(SHRED)
    if not shred then
        return "claw"
    end
    local cost = ns.Clearcast.NormalCost(shred)
    if cost == nil and not ns.Clearcast.active then
        cost = S.Cost(shred, ENERGY)
    end
    if cost and cost >= SHRED_BASE_COST then
        return "claw"
    end
    return "shred"
end

-- The numbers in force: a preset's, or the profile's own with preset "custom".
local function Numbers()
    local cfg = ns.db.hints
    local key = cfg.preset
    if key == "auto" then
        key = Hints.DetectBuild()
    end
    return ns.HINT_PRESETS[key] or cfg
end
Hints.Numbers = Numbers

local function BiteNumbers()
    local n = Numbers()
    if ns.Clearcast.active then
        return n.bite4cc, n.bite5cc
    end
    return n.bite4, n.bite5
end

---------------------------------------------------------------------------------------------------
-- Highlights
---------------------------------------------------------------------------------------------------
local layer = CreateFrame("Frame", nil, ns.hud)
layer:SetAllPoints(ns.hud)
layer:SetFrameLevel(ns.hud:GetFrameLevel() + 12)
layer:Hide()

-- A border drawn around an icon. With minPoints it is a StatusBar gated on combo points; the
-- caller sets the frame's alpha.
local function CreateRing(parent, minPoints)
    local ring = CreateFrame("Frame", nil, parent)
    ring:SetAlpha(0)
    if minPoints then
        ring.bar = CreateFrame("StatusBar", nil, ring)
        ring.bar:SetAllPoints(ring)
        ring.bar:SetMinMaxValues(minPoints - 1, minPoints)
        ring.bar:SetValue(0)
        ring.bar:SetStatusBarTexture(RING)
        local fill = ring.bar:GetStatusBarTexture()
        if fill and fill.SetBlendMode then
            fill:SetBlendMode("ADD")
        end
    else
        ring.texture = ring:CreateTexture(nil, "OVERLAY")
        ring.texture:SetAllPoints(ring)
        ring.texture:SetTexture(RING)
        ring.texture:SetBlendMode("ADD")
    end
    return ring
end

local function ColorRing(ring, color)
    if ring.bar then
        ring.bar:SetStatusBarColor(color[1], color[2], color[3], 1)
    else
        ring.texture:SetVertexColor(color[1], color[2], color[3], 1)
    end
end

-- Puts a ring around an icon (or hides it when the icon isn't in a row).
local function Attach(frame, icon)
    frame.icon = icon
    if not icon then
        frame:Hide()
        return
    end
    local pad = math.max(3, icon:GetWidth() * 0.16)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", icon, "TOPLEFT", -pad, pad)
    frame:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", pad, -pad)
    frame:Show()
end

local bite = {
    at4 = CreateRing(layer, 4),
    at5 = CreateRing(layer, 5),
    pool = CreateRing(layer, 4),
}
local power = { afford = CreateFrame("Frame", nil, layer) } -- alpha: mana pays for a cast
power.lit = CreateRing(power.afford, nil)
power.lit:SetAllPoints(power.afford)
Hints.bite, Hints.power = bite, power

---------------------------------------------------------------------------------------------------
-- Energy bar ticks
---------------------------------------------------------------------------------------------------
local tickLayer = CreateFrame("Frame", nil, ns.hud)
tickLayer:Hide()
local ticks = {}
for _, spec in ipairs({ { "bite4", 4 }, { "bite5", 5 }, { "power" } }) do
    local tick
    if spec[2] then
        tick = CreateFrame("StatusBar", nil, tickLayer)
        tick:SetMinMaxValues(spec[2] - 1, spec[2])
        tick:SetValue(0)
        tick:SetStatusBarTexture(ns.Media.WHITE)
        tick.gated = true
    else
        tick = CreateFrame("Frame", nil, tickLayer)
        tick.texture = tick:CreateTexture(nil, "OVERLAY")
        tick.texture:SetAllPoints(tick)
        tick.texture:SetTexture(ns.Media.WHITE)
    end
    ticks[spec[1]] = tick
end
Hints.ticks = ticks

local function PlaceTicks()
    local cfg = ns.db.hints
    local bar = ns.modules.ResourceBars.primary
    local show = cfg.enabled and cfg.ticks and ns.Forms.kind == "cat" and ns.db.primary.enabled
    tickLayer:SetShown(show)
    if not show then
        return
    end
    tickLayer:SetAllPoints(bar)
    tickLayer:SetFrameLevel(bar:GetFrameLevel() + 5)
    local inset = Style.Pixel(bar) * (ns.db.style.borderSize or 0)
    local inner = bar:GetWidth() - 2 * inset
    local height = bar:GetHeight() - 2 * inset
    local width = math.max(Style.Pixel(bar) * 2, 2)
    local at4, at5 = BiteNumbers()
    local n = Numbers()
    local function Put(tick, energy, color, on)
        tick:SetShown(on and energy > 0 and energy < maxEnergy)
        tick:ClearAllPoints()
        tick:SetSize(width, height)
        tick:SetPoint("LEFT", bar, "LEFT", inset + inner * (energy / maxEnergy) - width / 2, 0)
        if tick.gated then
            tick:SetStatusBarColor(color[1], color[2], color[3], 1)
        else
            tick.texture:SetVertexColor(color[1], color[2], color[3], 1)
        end
    end
    Put(ticks.bite4, at4, cfg.tickColor, cfg.showBite)
    Put(ticks.bite5, at5, cfg.tick5Color, cfg.showBite)
    Put(ticks.power, n.power, cfg.poolColor, cfg.showPower and S.Known(S.SHIFTING_POWER) ~= nil or ns.Forms.IsPreview())
end

---------------------------------------------------------------------------------------------------
-- Curves
---------------------------------------------------------------------------------------------------
local curves = {}

local function EnergyBand(from, to)
    local key = from .. ":" .. tostring(to) .. ":" .. maxEnergy
    local curve = curves[key]
    if curve == nil then
        curve = ns.BandCurve(from / maxEnergy, to and (to / maxEnergy) or nil) or false
        curves[key] = curve
    end
    return curve or nil
end

local manaCurve, manaCurveKey
local function ManaAffordCurve(cost)
    local maximum = ns.PlainNumber(UnitPowerMax("player", MANA))
    if not (cost and cost > 0) then
        return nil
    end
    if maximum and maximum > 0 then
        local key = cost .. ":" .. maximum
        if key ~= manaCurveKey then
            local curve = ns.BandCurve(cost / maximum, nil)
            if curve then
                manaCurve, manaCurveKey = curve, key
            end
        end
    end
    return manaCurve
end

local function SetAlphaFromEnergy(frame, curve)
    local value = curve and ns.EvalPowerCurve(ENERGY, curve)
    if value ~= nil then
        frame:SetAlpha(value)
    else
        frame:SetAlpha(0)
    end
end

---------------------------------------------------------------------------------------------------
-- Updates
---------------------------------------------------------------------------------------------------
local powerSpell, powerCost

local function Active()
    return layer:IsShown()
end

local function UpdateEnergy()
    if not Active() then
        return
    end
    local cfg = ns.db.hints
    if ns.Forms.IsPreview() then
        bite.at4:SetAlpha(1)
        bite.at5:SetAlpha(0)
        bite.pool:SetAlpha(0)
        power.afford:SetAlpha(1)
        power.lit:SetAlpha(1)
        return
    end
    local at4, at5 = BiteNumbers()
    SetAlphaFromEnergy(bite.at4, cfg.showBite and EnergyBand(at4, nil))
    SetAlphaFromEnergy(bite.at5, cfg.showBite and EnergyBand(at5, nil))
    -- Pool below the lower of the two requirements, so it never lights together with Bite.
    local low = math.min(at4, at5)
    SetAlphaFromEnergy(bite.pool, cfg.showPool and low > 0 and EnergyBand(0, low))
    -- Shifting Power: "at or below" the ceiling, hence the +1 on an integer power.
    SetAlphaFromEnergy(power.lit, cfg.showPower and EnergyBand(0, Numbers().power + 1))
end

local function UpdateMana()
    if not Active() or ns.Forms.IsPreview() then
        return
    end
    local curve = ManaAffordCurve(powerCost)
    local value = curve and ns.EvalPowerCurve(MANA, curve)
    if value ~= nil then
        power.afford:SetAlpha(value)
    else
        power.afford:SetAlpha(1) -- unknown cost: don't hold the hint back
    end
end

local function UpdatePoints()
    local count = ns.Forms.IsPreview() and 5 or ns.modules.ComboPoints.Points()
    if tickLayer:IsShown() then
        ticks.bite4:SetValue(count)
        ticks.bite5:SetValue(count)
    end
    if not Active() then
        return
    end
    bite.at4.bar:SetValue(count)
    bite.at5.bar:SetValue(count)
    bite.pool.bar:SetValue(count)
end

local function UpdatePowerReady()
    if not Active() or not power.afford.icon then
        return
    end
    local ready = ns.Forms.IsPreview()
    if not ready and powerSpell then
        ready = ns.modules.Cooldowns.SpellOnCooldown(powerSpell) == false
    end
    power.afford:SetShown(ready and true or false)
end

local function UpdateAll()
    UpdatePoints()
    UpdateEnergy()
    UpdateMana()
    UpdatePowerReady()
end
Hints.UpdateAll = UpdateAll

---------------------------------------------------------------------------------------------------
-- Debuff timers on the target (AuraContainer). Created once per session, out of combat, at the
-- size of the icon they sit on. The button is transparent apart from the timer swipe, its numbers
-- and the expiry border, so the cooldown icon underneath stays visible.
---------------------------------------------------------------------------------------------------
local HAS_CONTAINER = C_XMLUtil and C_XMLUtil.GetTemplateInfo
    and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate") and true or false

local debuffs = {
    rip = { ranks = RIP_RANKS, spell = RIP, show = "showRip", window = function() return Numbers().ripWindow end },
    rake = { ranks = RAKE_RANKS, spell = RAKE, show = "showRake", window = function() return ns.db.hints.rakeWindow end },
}
for _, debuff in pairs(debuffs) do
    debuff.holder = CreateFrame("Frame", nil, layer)
    debuff.holder:Hide()
end
Hints.debuffs = debuffs

local function WarnCurve(seconds, color)
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor) then
        return nil
    end
    local curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0, CreateColor(color[1], color[2], color[3], 1))
    curve:AddPoint(seconds, CreateColor(color[1], color[2], color[3], 0))
    return curve
end

local function RingMarkup(size, color)
    local r = math.floor(color[1] * 255 + 0.5)
    local g = math.floor(color[2] * 255 + 0.5)
    local b = math.floor(color[3] * 255 + 0.5)
    return ("|T%s:%d:%d:0:0:64:64:0:64:0:64:%d:%d:%d|t"):format(RING, size, size, r, g, b)
end

local function InitButton(button, key, size, window, color)
    button:SetSize(size, size)
    button:EnableMouse(false)
    for _, region in ipairs({ button:GetRegions() }) do
        region:SetAlpha(0)
    end
    for _, child in ipairs({ button:GetChildren() }) do
        child:SetAlpha(0)
    end
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(button)
    cooldown:SetDrawEdge(false)
    cooldown:SetReverse(true)
    if cooldown.SetHideCountdownNumbers then
        cooldown:SetHideCountdownNumbers(false)
    end
    if button.SetDurationCooldown then
        pcall(button.SetDurationCooldown, button, cooldown)
    end

    -- The "about to expire" border: a FontString whose text is a texture, coloured by time left.
    local curve = WarnCurve(window, color)
    if curve and button.SetDurationText and Enum.DurationTextBindingProperty then
        local overlay = CreateFrame("Frame", nil, button)
        overlay:SetAllPoints(button)
        overlay:SetFrameLevel(button:GetFrameLevel() + 3)
        local warn = overlay:CreateFontString(nil, "OVERLAY")
        warn:SetFont(STANDARD_TEXT_FONT, 12, "")
        warn:SetPoint("CENTER", button, "CENTER", 0, 0)
        local ok, err = pcall(button.SetDurationText, button, warn, {
            textFormat = { formatString = RingMarkup(math.floor(size * 1.32), color), components = {} },
            textColor = { curve = curve, property = Enum.DurationTextBindingProperty.RemainingDuration },
        })
        if not ok then
            ns.Debug("hints:", key, "expiry border refused:", tostring(err))
        end
    end
end

local function EnsureContainer(key, size)
    local debuff = debuffs[key]
    if debuff.container or not HAS_CONTAINER or ns.InCombat() then
        return
    end
    local window = debuff.window()
    local color = ns.db.hints.warnColor
    local ok, err = pcall(function()
        local container = CreateFrame("AuraContainer", nil, debuff.holder, "CustomAuraContainerTemplate")
        container:SetSize(size, size)
        container:SetPoint("CENTER", debuff.holder, "CENTER", 0, 0)
        container:SetFrameLevel(debuff.holder:GetFrameLevel() + 2)
        container:AddAuraGroup("main", "HARMFUL", {
            initializeFrame = function(button)
                local okInit, errInit = pcall(InitButton, button, key, size, window, color)
                if not okInit then
                    ns.Debug("hints:", key, "button setup failed:", tostring(errInit))
                end
            end,
            sortMethod = AuraContainerSortMethod and AuraContainerSortMethod.Default,
            sortDirection = AuraContainerSortDirection and AuraContainerSortDirection.Normal,
        })
        container:SetFlowLayoutAnchorPoint("LEFT")
        container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
        debuff.container, debuff.size, debuff.builtWindow = container, size, window
    end)
    if not ok then
        ns.Debug("hints:", key, "container failed:", tostring(err))
    end
end

local function ApplyContainer(key)
    local debuff = debuffs[key]
    if not debuff.container then
        return
    end
    local set = {}
    for _, id in ipairs(debuff.ranks) do
        set[id] = true
    end
    pcall(function()
        local c = debuff.container
        c:SetUnit("target")
        c:SetAuraGroupFilterString("main", "HARMFUL|PLAYER")
        c:SetAuraGroupCandidateFilters("main", { includeSpellIDs = set })
        c:SetAuraGroupMaxFrameCount("main", 1)
        c:SetAuraGroupLayout("main", { elementWidth = debuff.size, elementHeight = debuff.size })
        c:SetFlowLayoutMaximumLineSize(debuff.size)
        c:SetEnabled(true)
    end)
end

function Hints.HasContainers()
    return debuffs.rip.container ~= nil or debuffs.rake.container ~= nil
end

-- True when a debuff timer was built with other numbers than the current ones; the buttons can't
-- be changed after setup, so the options ask for a /reload then.
function Hints.NeedsReload()
    for _, debuff in pairs(debuffs) do
        if debuff.container and debuff.icon then
            if debuff.builtWindow ~= debuff.window() or math.abs(debuff.size - debuff.icon:GetWidth()) > 0.5 then
                return true
            end
        end
    end
    return false
end

local pendingAnchor = false

-- Puts each debuff timer on its icon. The holder is only re-anchored when the icon frame actually
-- changed, and never in combat (moving an AuraContainer's anchor in combat may be refused).
local function AnchorDebuffs()
    local cfg = ns.db.hints
    local CD = ns.modules.Cooldowns
    for key, debuff in pairs(debuffs) do
        local icon = cfg.enabled and cfg[debuff.show] and CD.FindIcon(S.Name(debuff.spell)) or nil
        debuff.icon = icon
        if not icon then
            debuff.holder:Hide()
        else
            if debuff.anchoredTo ~= icon then
                if ns.InCombat() and debuff.container then
                    pendingAnchor = true
                else
                    debuff.holder:ClearAllPoints()
                    debuff.holder:SetAllPoints(icon)
                    debuff.anchoredTo = icon
                end
            end
            if not ns.InCombat() then
                EnsureContainer(key, icon:GetWidth())
                ApplyContainer(key)
            end
            debuff.holder:SetShown(debuff.anchoredTo == icon)
        end
    end
end

---------------------------------------------------------------------------------------------------
-- Visibility, look
---------------------------------------------------------------------------------------------------
local function Attachments()
    local cfg = ns.db.hints
    local CD = ns.modules.Cooldowns
    local biteIcon = (cfg.showBite or cfg.showPool) and CD.FindIcon(S.Name(S.Known(BITE) or BITE)) or nil
    Attach(bite.at4, cfg.showBite and biteIcon or nil)
    Attach(bite.at5, cfg.showBite and biteIcon or nil)
    Attach(bite.pool, cfg.showPool and biteIcon or nil)
    local powerIcon = cfg.showPower and CD.FindIcon(S.Name(S.SHIFTING_POWER)) or nil
    Attach(power.afford, powerIcon)
    AnchorDebuffs()
end

local function ApplyForm()
    local cfg = ns.db.hints
    layer:SetShown(cfg.enabled and ns.Forms.kind == "cat")
    powerSpell = S.Known(S.SHIFTING_POWER)
    powerCost = powerSpell and S.Cost(powerSpell, MANA) or powerCost
    local maximum = ns.PlainNumber(UnitPowerMax("player", ENERGY))
    if maximum and maximum > 0 then
        maxEnergy = maximum
    end
    Attachments()
    PlaceTicks()
    UpdateAll()
end

function Hints:Refresh()
    local cfg = ns.db.hints
    ColorRing(bite.at4, cfg.glowColor)
    ColorRing(bite.at5, cfg.glowColor)
    ColorRing(bite.pool, cfg.poolColor)
    ColorRing(power.lit, cfg.glowColor)
    ApplyForm()
end

local function OnPower(_, _, token)
    if token == "ENERGY" then
        UpdateEnergy()
    elseif token == "MANA" then
        UpdateMana()
    elseif token == "COMBO_POINTS" then
        UpdatePoints()
    end
end

function Hints:OnEnable()
    ns.OnUnit("UNIT_POWER_FREQUENT", OnPower)
    ns.OnUnit("UNIT_COMBO_POINTS", UpdatePoints)
    ns.On("PLAYER_TARGET_CHANGED", function()
        ApplyContainer("rip")
        ApplyContainer("rake")
        UpdateAll()
    end)
    ns.On("SPELL_UPDATE_COOLDOWN", UpdatePowerReady)
    ns.On("PLAYER_REGEN_DISABLED", UpdateAll)
    ns.On("PLAYER_REGEN_ENABLED", function()
        if pendingAnchor then
            pendingAnchor = false
        end
        ApplyForm()
    end)
    ns.On("PLAYER_ENTERING_WORLD", ApplyForm)
    ns.On("SPELLS_CHANGED", ApplyForm)
    -- Cooldowns.lua rebuilds its rows before this runs on a form change (file order), and tells us
    -- whenever the icons moved.
    ns.Listen("ROWS_BUILT", Attachments)
    ns.Listen("FORM_CHANGED", ApplyForm)
    ns.Listen("CLEARCAST_CHANGED", function()
        PlaceTicks()
        UpdateEnergy()
    end)
end

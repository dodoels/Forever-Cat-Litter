-- Cat rotation hints: five fixed slots that light up when their condition holds. Not a priority
-- queue and nothing scrolls: each slot always sits in the same place, so a lit slot means one
-- thing. Rules and default numbers follow the wowsims Forever feral APL summary
-- (docs/game-data.md, "Feral cat rotation"). Every hint has its own switch.
--
--   rip    Rip is about to run out on the target (or is missing with 4+ combo points)
--   rake   Rake is about to run out on the target (or is missing)
--   bite   Ferocious Bite's energy requirement is met at the current combo points (4 or 5)
--   power  Shifting Power is ready, affordable, and energy is at or below its ceiling
--   pool   4+ combo points but not enough energy for Bite yet: stop spending, pool
--
-- All inputs are secret in combat, so no condition is evaluated in Lua:
--   * combo points gate a StatusBar (range n-1..n: full from n points on) fed the raw count;
--   * energy and mana thresholds are step curves evaluated by the engine, result -> SetAlpha;
--   * "A and B" is a frame whose alpha is A holding a child whose alpha/fill is B;
--   * debuff time left is an AuraContainer button whose duration text is a glow texture, made
--     visible by a colour curve only below the threshold (ForeverAuras' technique).
-- Clearcasting (plain, from Clearcasting.lua) picks which Bite thresholds apply.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Hints = ns.NewModule("Hints")
local Style = ns.Style
local S = ns.Spells
local ENERGY, MANA = Enum.PowerType.Energy, Enum.PowerType.Mana

local RIP, RAKE, BITE = 1079, 1822, 22568
local RIP_RANKS = { 1079, 9492, 9493, 9752, 9894, 9896 }
local RAKE_RANKS = { 1822, 1823, 1824, 9904 }
local POOL_ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"

ns.HINT_PRESETS = {
    shred = { bite4 = 75, bite4cc = 45, bite5 = 70, bite5cc = 40, power = 55, ripWindow = 3 },
    claw = { bite4 = 90, bite4cc = 90, bite5 = 70, bite5cc = 35, power = 53, ripWindow = 4 },
}

local ORDER = { "rip", "rake", "bite", "power", "pool" }
local SHOW_KEY = { rip = "showRip", rake = "showRake", bite = "showBite", power = "showPower", pool = "showPool" }

local holder = CreateFrame("Frame", nil, ns.hud)
holder:SetSize(240, 30)
holder:Hide()
Hints.frame = holder

local maxEnergy = 100
local slots = {}

---------------------------------------------------------------------------------------------------
-- Slot construction
---------------------------------------------------------------------------------------------------
local function CreateSlot(key)
    local slot = CreateFrame("Frame", nil, holder)
    slot.key = key
    Style.CreatePanel(slot)
    slot.idle = slot:CreateTexture(nil, "ARTWORK")
    slot.idle:SetDesaturated(true)
    slot.groups = {}
    slots[key] = slot
    return slot
end

-- A layer that shows the slot's icon in colour with a glow. With minPoints it is a StatusBar pair
-- gated on combo points; without, plain textures. The caller sets the group's alpha.
local function CreateLit(slot, minPoints, level)
    local group = CreateFrame("Frame", nil, slot)
    group:SetAllPoints(slot)
    group:SetFrameLevel(slot:GetFrameLevel() + (level or 2))
    group:SetAlpha(0)
    group.gated = minPoints ~= nil
    if minPoints then
        group.iconBar = CreateFrame("StatusBar", nil, group)
        group.iconBar:SetMinMaxValues(minPoints - 1, minPoints)
        group.iconBar:SetValue(0)
        group.glowBar = CreateFrame("StatusBar", nil, group)
        group.glowBar:SetMinMaxValues(minPoints - 1, minPoints)
        group.glowBar:SetValue(0)
    else
        group.icon = group:CreateTexture(nil, "ARTWORK")
        group.glow = group:CreateTexture(nil, "OVERLAY")
        group.glow:SetTexture(ns.Media.GLOW)
        group.glow:SetBlendMode("ADD")
    end
    slot.groups[#slot.groups + 1] = group
    return group
end

local function SetPoints(group, points)
    if group.gated then
        group.iconBar:SetValue(points)
        group.glowBar:SetValue(points)
    end
end

local function StyleLit(group, slot, iconPath, color, inset)
    local pad = math.max(4, slot:GetWidth() * 0.22)
    if group.inside then
        if group.gated then
            Style.Inset(group.iconBar, slot, inset)
            group.iconBar:SetStatusBarTexture(iconPath)
            group.iconBar:SetStatusBarColor(1, 0.45, 0.4, 1)
            Style.Inset(group.glowBar, slot, inset)
            group.glowBar:SetStatusBarTexture(ns.Media.WHITE)
            group.glowBar:SetStatusBarColor(color[1], color[2], color[3], 0.25)
        else
            Style.Inset(group.icon, slot, inset)
            group.icon:SetTexture(iconPath)
            Style.CropIcon(group.icon)
            group.icon:SetVertexColor(1, 0.45, 0.4, 1)
            Style.Inset(group.glow, slot, inset)
            group.glow:SetTexture(ns.Media.WHITE)
            group.glow:SetBlendMode("BLEND")
            group.glow:SetVertexColor(color[1], color[2], color[3], 0.25)
        end
        return
    end
    if group.gated then
        Style.Inset(group.iconBar, slot, inset)
        group.iconBar:SetStatusBarTexture(iconPath)
        group.glowBar:ClearAllPoints()
        group.glowBar:SetPoint("TOPLEFT", slot, "TOPLEFT", -pad, pad)
        group.glowBar:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", pad, -pad)
        group.glowBar:SetStatusBarTexture(ns.Media.GLOW)
        group.glowBar:SetStatusBarColor(color[1], color[2], color[3], 1)
        local fill = group.glowBar:GetStatusBarTexture()
        if fill and fill.SetBlendMode then
            fill:SetBlendMode("ADD")
        end
    else
        Style.Inset(group.icon, slot, inset)
        group.icon:SetTexture(iconPath)
        Style.CropIcon(group.icon)
        group.glow:ClearAllPoints()
        group.glow:SetPoint("TOPLEFT", slot, "TOPLEFT", -pad, pad)
        group.glow:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", pad, -pad)
        group.glow:SetVertexColor(color[1], color[2], color[3], 1)
    end
end

-- rip: missing-with-4-points underlay; rake: missing underlay; the "expiring" part is the aura button.
local rip = CreateSlot("rip")
rip.missing = CreateLit(rip, 4)
local rake = CreateSlot("rake")
rake.missing = CreateLit(rake, nil)
-- The debuff's timer icon sits on top of these while the debuff is up and must hide them fully,
-- so they are drawn inside the slot only: a tinted icon, no glow spilling past the edges.
rip.missing.inside, rake.missing.inside = true, true
local bite = CreateSlot("bite")
bite.at4 = CreateLit(bite, 4)
bite.at5 = CreateLit(bite, 5, 3)
local power = CreateSlot("power")
power.afford = CreateFrame("Frame", nil, power) -- alpha: mana pays for a cast
power.afford:SetAllPoints(power)
power.lit = CreateLit(power, nil)
power.lit:SetParent(power.afford)
power.lit:SetAllPoints(power)
local pool = CreateSlot("pool")
pool.lit = CreateLit(pool, 4)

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
local hasTarget = false

local function Active()
    return holder:IsShown()
end

local function Thresholds()
    local cfg = ns.db.hints
    if ns.Clearcast.active then
        return cfg.bite4cc, cfg.bite5cc
    end
    return cfg.bite4, cfg.bite5
end

local function UpdateEnergy()
    if not Active() then
        return
    end
    local cfg = ns.db.hints
    if ns.Forms.IsPreview() then
        bite.at4:SetAlpha(1)
        bite.at5:SetAlpha(0)
        power.afford:SetAlpha(1)
        power.lit:SetAlpha(1)
        pool.lit:SetAlpha(0)
        return
    end
    local at4, at5 = Thresholds()
    SetAlphaFromEnergy(bite.at4, cfg.showBite and EnergyBand(at4, nil))
    SetAlphaFromEnergy(bite.at5, cfg.showBite and EnergyBand(at5, nil))
    -- Pool below the lower of the two requirements, so it never lights together with Bite.
    local low = math.min(at4, at5)
    SetAlphaFromEnergy(pool.lit, cfg.showPool and low > 0 and EnergyBand(0, low))
    -- Shifting Power: "at or below" the ceiling, hence the +1 on an integer power.
    SetAlphaFromEnergy(power.lit, cfg.showPower and EnergyBand(0, cfg.power + 1))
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
    if not Active() then
        return
    end
    local points = ns.Forms.IsPreview() and 5 or ns.modules.ComboPoints.Points()
    SetPoints(rip.missing, points)
    SetPoints(bite.at4, points)
    SetPoints(bite.at5, points)
    SetPoints(pool.lit, points)
end

local function UpdatePowerReady()
    if not Active() then
        return
    end
    local ready = ns.Forms.IsPreview()
    if not ready and powerSpell then
        ready = ns.modules.Cooldowns.SpellOnCooldown(powerSpell) == false
    end
    power.afford:SetShown(ready and true or false)
end

local function UpdateTarget()
    hasTarget = false
    if UnitExists and UnitExists("target") then
        local ok, attackable = pcall(UnitCanAttack, "player", "target")
        hasTarget = ok and not ns.IsSecret(attackable) and attackable and true or false
        if hasTarget and UnitIsDead then
            local okDead, dead = pcall(UnitIsDead, "target")
            if okDead and not ns.IsSecret(dead) and dead then
                hasTarget = false
            end
        end
    end
    local cfg = ns.db.hints
    local preview = ns.Forms.IsPreview()
    local missing = cfg.missing and (hasTarget or preview) and ns.InCombat() or (preview and cfg.missing)
    rip.missing:SetAlpha(missing and 1 or 0)
    rake.missing:SetAlpha(missing and 1 or 0)
end

local function UpdateAll()
    UpdateTarget()
    UpdatePoints()
    UpdateEnergy()
    UpdateMana()
    UpdatePowerReady()
end
Hints.UpdateAll = UpdateAll

---------------------------------------------------------------------------------------------------
-- Debuff timers on the target (AuraContainer). Created once, out of combat.
---------------------------------------------------------------------------------------------------
local HAS_CONTAINER = C_XMLUtil and C_XMLUtil.GetTemplateInfo
    and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate") and true or false

local containers = {} -- key -> { container, size, window }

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

local function GlowMarkup(size, color)
    local path = ns.Media.GLOW
    local r = math.floor(color[1] * 255 + 0.5)
    local g = math.floor(color[2] * 255 + 0.5)
    local b = math.floor(color[3] * 255 + 0.5)
    return ("|T%s:%d:%d:0:0:64:64:0:64:0:64:%d:%d:%d|t"):format(path, size, size, r, g, b)
end

local function InitButton(button, key, spellID, size, window, color)
    button:SetSize(size, size)
    button:EnableMouse(false)
    for _, region in ipairs({ button:GetRegions() }) do
        region:SetAlpha(0)
    end
    for _, child in ipairs({ button:GetChildren() }) do
        child:SetAlpha(0)
    end
    local back = button:CreateTexture(nil, "BACKGROUND")
    back:SetTexture(ns.Media.WHITE)
    back:SetVertexColor(0, 0, 0, 1)
    back:SetAllPoints(button)
    local pixel = Style.Pixel(button) * (ns.db.style.borderSize or 1)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", pixel, -pixel)
    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -pixel, pixel)
    icon:SetTexture(S.Icon(spellID) or "Interface\\Icons\\INV_Misc_QuestionMark")
    Style.CropIcon(icon)

    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    cooldown:SetDrawEdge(false)
    cooldown:SetReverse(true)
    if cooldown.SetHideCountdownNumbers then
        cooldown:SetHideCountdownNumbers(false)
    end
    if button.SetDurationCooldown then
        pcall(button.SetDurationCooldown, button, cooldown)
    end

    -- The "about to expire" glow: a FontString whose text is a texture, coloured by remaining time.
    local curve = WarnCurve(window, color)
    if curve and button.SetDurationText and Enum.DurationTextBindingProperty then
        local overlay = CreateFrame("Frame", nil, button)
        overlay:SetAllPoints(button)
        overlay:SetFrameLevel(button:GetFrameLevel() + 3)
        local warn = overlay:CreateFontString(nil, "OVERLAY")
        warn:SetFont(STANDARD_TEXT_FONT, 12, "")
        warn:SetPoint("CENTER", button, "CENTER", 0, 0)
        local ok, err = pcall(button.SetDurationText, button, warn, {
            textFormat = { formatString = GlowMarkup(math.floor(size * 1.5), color), components = {} },
            textColor = { curve = curve, property = Enum.DurationTextBindingProperty.RemainingDuration },
        })
        if not ok then
            ns.Debug("hints:", key, "expiry glow refused:", tostring(err))
        end
    end
end

local function EnsureContainer(key, slot, ranks, window)
    if containers[key] or not HAS_CONTAINER or ns.InCombat() then
        return
    end
    local size = ns.db.hints.size
    local color = ns.db.hints.warnColor
    local ok, err = pcall(function()
        local container = CreateFrame("AuraContainer", nil, slot, "CustomAuraContainerTemplate")
        container:SetSize(size, size)
        container:SetPoint("CENTER", slot, "CENTER", 0, 0)
        container:SetFrameLevel(slot:GetFrameLevel() + 6)
        container:AddAuraGroup("main", "HARMFUL", {
            initializeFrame = function(button)
                local okInit, errInit = pcall(InitButton, button, key, ranks[1], size, window, color)
                if not okInit then
                    ns.Debug("hints:", key, "button setup failed:", tostring(errInit))
                end
            end,
            sortMethod = AuraContainerSortMethod and AuraContainerSortMethod.Default,
            sortDirection = AuraContainerSortDirection and AuraContainerSortDirection.Normal,
        })
        container:SetFlowLayoutAnchorPoint("LEFT")
        container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
        containers[key] = { container = container, size = size, window = window, ranks = ranks }
    end)
    if not ok then
        ns.Debug("hints:", key, "container failed:", tostring(err))
    end
end

local function ApplyContainer(key)
    local entry = containers[key]
    if not entry then
        return
    end
    local set = {}
    for _, id in ipairs(entry.ranks) do
        set[id] = true
    end
    pcall(function()
        local c = entry.container
        c:SetUnit("target")
        c:SetAuraGroupFilterString("main", "HARMFUL|PLAYER")
        c:SetAuraGroupCandidateFilters("main", { includeSpellIDs = set })
        c:SetAuraGroupMaxFrameCount("main", 1)
        c:SetAuraGroupLayout("main", { elementWidth = entry.size, elementHeight = entry.size })
        c:SetFlowLayoutMaximumLineSize(entry.size)
        c:SetEnabled(true)
    end)
end

function Hints.HasContainers()
    return next(containers) ~= nil
end

-- True when a debuff timer was built with other numbers than the current settings; the buttons
-- can't be changed after setup, so the options ask for a /reload then.
function Hints.NeedsReload()
    local cfg = ns.db.hints
    for key, entry in pairs(containers) do
        local window = key == "rip" and cfg.ripWindow or cfg.rakeWindow
        if entry.size ~= cfg.size or entry.window ~= window then
            return true
        end
    end
    return false
end

local function SetupContainers()
    local cfg = ns.db.hints
    if not (cfg.enabled and ns.isDruid) then
        return
    end
    if cfg.showRip then
        EnsureContainer("rip", rip, RIP_RANKS, cfg.ripWindow)
        ApplyContainer("rip")
    end
    if cfg.showRake then
        EnsureContainer("rake", rake, RAKE_RANKS, cfg.rakeWindow)
        ApplyContainer("rake")
    end
    for key, entry in pairs(containers) do
        entry.container:SetShown(cfg[SHOW_KEY[key]] and true or false)
    end
end

---------------------------------------------------------------------------------------------------
-- Visibility, look
---------------------------------------------------------------------------------------------------
local function Shown()
    local cfg = ns.db.hints
    if not cfg.enabled or ns.Forms.kind ~= "cat" then
        return false
    end
    for _, key in ipairs(ORDER) do
        if cfg[SHOW_KEY[key]] then
            return true
        end
    end
    return false
end

local function ApplyForm()
    holder:SetShown(Shown())
    powerSpell = S.Known(S.SHIFTING_POWER)
    powerCost = powerSpell and S.Cost(powerSpell, MANA) or powerCost
    local maximum = ns.PlainNumber(UnitPowerMax("player", ENERGY))
    if maximum and maximum > 0 and maximum ~= maxEnergy then
        maxEnergy = maximum
    end
    UpdateAll()
end

function Hints:Refresh()
    local db = ns.db
    local cfg = db.hints
    local size, gap = cfg.size, cfg.gap
    local shownSlots = {}
    for _, key in ipairs(ORDER) do
        local slot = slots[key]
        local on = cfg[SHOW_KEY[key]] and (key ~= "power" or S.Known(S.SHIFTING_POWER) ~= nil or ns.Forms.IsPreview())
        slot:SetShown(on and true or false)
        if on then
            shownSlots[#shownSlots + 1] = slot
        end
    end
    local width = db.hud.width
    holder:SetSize(width, size)
    local total = #shownSlots * size + math.max(0, #shownSlots - 1) * gap
    local x = (width - total) / 2
    local icons = {
        rip = S.Icon(S.Known(RIP) or RIP), rake = S.Icon(S.Known(RAKE) or RAKE),
        bite = S.Icon(S.Known(BITE) or BITE), power = S.Icon(S.SHIFTING_POWER), pool = POOL_ICON,
    }
    for _, slot in ipairs(shownSlots) do
        slot:ClearAllPoints()
        slot:SetSize(size, size)
        slot:SetPoint("LEFT", holder, "LEFT", x, 0)
        x = x + size + gap
        local inset = Style.ApplyPanel(slot)
        local iconPath = icons[slot.key] or "Interface\\Icons\\INV_Misc_QuestionMark"
        Style.Inset(slot.idle, slot, inset)
        slot.idle:SetTexture(iconPath)
        Style.CropIcon(slot.idle)
        slot.idle:SetVertexColor(0.55, 0.55, 0.55)
        slot.idle:SetAlpha(cfg.idleAlpha)
        slot.fclPanel.bg:SetAlpha(math.min(1, cfg.idleAlpha * 2))
        for _, edge in pairs(slot.fclPanel.edges) do
            edge:SetAlpha(math.min(1, cfg.idleAlpha * 2))
        end
        local color = cfg.glowColor
        if slot.key == "rip" or slot.key == "rake" then
            color = cfg.warnColor
        elseif slot.key == "pool" then
            color = cfg.poolColor
        end
        for _, group in ipairs(slot.groups) do
            StyleLit(group, slot, iconPath, color, inset)
        end
    end
    if not ns.InCombat() then
        SetupContainers()
    end
    ApplyForm()
end

function Hints:OnEnable()
    ns.RegisterBlock("hints", holder, function()
        return Shown() and ns.db.hints.size or 0
    end)
    ns.OnUnit("UNIT_POWER_FREQUENT", function(_, _, token)
        if token == "ENERGY" then
            UpdateEnergy()
        elseif token == "MANA" then
            UpdateMana()
        elseif token == "COMBO_POINTS" then
            UpdatePoints()
        else
            UpdateAll()
        end
    end)
    ns.OnUnit("UNIT_POWER_UPDATE", UpdateAll)
    ns.OnUnit("UNIT_COMBO_POINTS", UpdatePoints)
    ns.On("PLAYER_TARGET_CHANGED", function()
        ApplyContainer("rip")
        ApplyContainer("rake")
        UpdateAll()
    end)
    ns.On("SPELL_UPDATE_COOLDOWN", UpdatePowerReady)
    ns.On("PLAYER_REGEN_DISABLED", UpdateAll)
    ns.On("PLAYER_REGEN_ENABLED", function()
        SetupContainers()
        ApplyForm()
    end)
    ns.On("PLAYER_ENTERING_WORLD", function()
        if not ns.InCombat() then
            SetupContainers()
        end
        ApplyForm()
    end)
    ns.On("SPELLS_CHANGED", ApplyForm)
    ns.Listen("FORM_CHANGED", ApplyForm)
    ns.Listen("CLEARCAST_CHANGED", UpdateEnergy)
end

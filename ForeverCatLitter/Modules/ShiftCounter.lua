-- Shapeshift counter: two badges beside the bars.
--   shift  how many more times the current mana pays for a shapeshift (a powershift in Cat/Bear)
--   power  how many Shifting Power casts it pays for (Cat Form, talent)
--
-- count = floor(mana / cost). Out of combat that is plain arithmetic. In combat mana is secret,
-- so each possible count has its own FontString whose alpha comes from a step curve evaluated by
-- the engine (UnitPowerPercent with a curve): the curve for "3" is 1 only while the mana fraction
-- is between 3 and 4 costs' worth. Costs stay readable in combat (C_Spell.GetSpellPowerCost); max
-- mana is cached while readable. See docs/api-notes.md, "Decisions from secret power".
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Shift = ns.NewModule("ShiftCounter")
local Style = ns.Style
local S = ns.Spells
local MANA = Enum.PowerType.Mana
local HARD_MAX = 20

local maxMana -- last readable maximum mana

---------------------------------------------------------------------------------------------------
-- Badges
---------------------------------------------------------------------------------------------------
local function CreateBadge(key)
    local badge = CreateFrame("Frame", nil, ns.hud)
    badge.key = key
    Style.CreatePanel(badge)
    badge.icon = badge:CreateTexture(nil, "ARTWORK")
    badge.shade = badge:CreateTexture(nil, "ARTWORK", nil, 1)
    badge.shade:SetTexture(ns.Media.WHITE)
    badge.shade:SetVertexColor(0, 0, 0, 0.35)
    badge.cooldown = CreateFrame("Cooldown", nil, badge, "CooldownFrameTemplate")
    badge.cooldown:SetDrawEdge(false)
    if badge.cooldown.SetHideCountdownNumbers then
        badge.cooldown:SetHideCountdownNumbers(true)
    end
    badge.textHolder = CreateFrame("Frame", nil, badge)
    badge.textHolder:SetAllPoints(badge)
    badge.textHolder:SetFrameLevel(badge:GetFrameLevel() + 4)
    badge.digits = {} -- [0..n] FontStrings
    badge.curves = nil
    badge.curveKey = nil
    badge:Hide()
    return badge
end

local shiftBadge = CreateBadge("shift")
local powerBadge = CreateBadge("power")
Shift.shiftBadge, Shift.powerBadge = shiftBadge, powerBadge

local function Digit(badge, n)
    local fs = badge.digits[n]
    if not fs then
        fs = badge.textHolder:CreateFontString(nil, "OVERLAY")
        fs:SetPoint("CENTER", badge, "CENTER", 0, 0)
        fs:SetAlpha(0)
        badge.digits[n] = fs
    end
    return fs
end

---------------------------------------------------------------------------------------------------
-- Costs
---------------------------------------------------------------------------------------------------
local TARGET_SPELLS = {
    cat = { S.CAT_FORM },
    bear = { S.DIRE_BEAR_FORM, S.BEAR_FORM },
    moonkin = { S.MOONKIN_FORM },
    travel = { S.TRAVEL_FORM },
}
local AUTO_ORDER = { S.CAT_FORM, S.DIRE_BEAR_FORM, S.BEAR_FORM, S.MOONKIN_FORM, S.TRAVEL_FORM }

-- The form whose cost the shift badge counts: the picked one, or with "auto" the current form
-- (shifting again into it is a powershift), or Cat Form's from caster.
local function ShiftSpell()
    local target = ns.db.shift.target
    if target ~= "auto" and TARGET_SPELLS[target] then
        local known = S.FirstKnown(TARGET_SPELLS[target])
        if known then
            return known
        end
    end
    local kind = ns.Forms.real
    if TARGET_SPELLS[kind] then
        local known = S.FirstKnown(TARGET_SPELLS[kind])
        if known then
            return known
        end
    end
    return S.FirstKnown(AUTO_ORDER)
end

local state = {
    shift = { spell = nil, cost = nil },
    power = { spell = nil, cost = nil },
}

local function ReadCosts()
    local shiftSpell = ShiftSpell()
    state.shift.spell = shiftSpell
    state.shift.cost = shiftSpell and S.Cost(shiftSpell, MANA) or nil
    local powerSpell = S.Known(S.SHIFTING_POWER)
    state.power.spell = powerSpell
    state.power.cost = powerSpell and S.Cost(powerSpell, MANA) or nil
    local maximum = ns.PlainNumber(UnitPowerMax("player", MANA))
    if maximum and maximum > 0 then
        maxMana = maximum
    end
end

---------------------------------------------------------------------------------------------------
-- Counting
---------------------------------------------------------------------------------------------------
local function MaxCount()
    return ns.Clamp(ns.db.shift.maxCount or 9, 1, HARD_MAX)
end

-- Curves for a badge at its current cost and max mana; nil if they can't be made.
local function Curves(badge, cost)
    if not (ns.CAN_CURVE and cost and cost > 0 and maxMana and maxMana > 0) then
        return nil
    end
    local top = MaxCount()
    local key = cost .. ":" .. maxMana .. ":" .. top
    if badge.curveKey == key then
        return badge.curves
    end
    local fraction = cost / maxMana
    local list = {}
    for n = 0, top do
        local curve = ns.BandCurve(n * fraction, n < top and (n + 1) * fraction or nil)
        if not curve then
            return nil -- e.g. creation refused in combat: keep the previous set
        end
        list[n] = curve
    end
    badge.curves, badge.curveKey = list, key
    return list
end

local function ShowExact(badge, count)
    local top = MaxCount()
    if count > top then
        count = top
    end
    for n, fs in pairs(badge.digits) do
        fs:SetAlpha(n == count and 1 or 0)
    end
end

local function ShowUnknown(badge)
    for _, fs in pairs(badge.digits) do
        fs:SetAlpha(0)
    end
end

local SAMPLE = { shift = 4, power = 3 }

local function UpdateBadge(badge)
    if not badge:IsShown() then
        return
    end
    if ns.Forms.IsPreview() then
        ShowExact(badge, math.min(SAMPLE[badge.key], MaxCount()))
        return
    end
    local cost = state[badge.key].cost
    if not cost or cost <= 0 then
        ShowUnknown(badge)
        return
    end
    local mana = ns.PlainNumber(UnitPower("player", MANA))
    if mana then
        ShowExact(badge, math.floor(mana / cost))
        return
    end
    local curves = Curves(badge, cost) or badge.curves
    if not curves then
        ShowUnknown(badge)
        return
    end
    for n, fs in pairs(badge.digits) do
        local alpha = curves[n] and ns.EvalPowerCurve(MANA, curves[n])
        if alpha ~= nil then
            fs:SetAlpha(alpha)
        else
            fs:SetAlpha(0)
        end
    end
end

local function UpdateCounts()
    UpdateBadge(shiftBadge)
    UpdateBadge(powerBadge)
end
Shift.UpdateCounts = UpdateCounts

local function UpdatePowerCooldown()
    local spell = state.power.spell
    if not (powerBadge:IsShown() and spell and ns.db.shift.powerCooldown) or ns.Forms.IsPreview() then
        powerBadge.cooldown:Hide()
        return
    end
    powerBadge.cooldown:Show()
    if C_Spell.GetSpellCooldownDuration and powerBadge.cooldown.SetCooldownFromDurationObject then
        local ok, duration = pcall(C_Spell.GetSpellCooldownDuration, spell)
        if ok and duration then
            pcall(powerBadge.cooldown.SetCooldownFromDurationObject, powerBadge.cooldown, duration, true)
        end
    end
end

---------------------------------------------------------------------------------------------------
-- Visibility, look, placement
---------------------------------------------------------------------------------------------------
local function ShiftShown()
    local cfg = ns.db.shift
    if not (cfg.enabled and cfg.showShift) then
        return false
    end
    return ns.Forms.IsPreview() or state.shift.spell ~= nil
end

local function PowerShown()
    local cfg = ns.db.shift
    if not (cfg.enabled and cfg.showPower) or ns.Forms.kind ~= "cat" then
        return false
    end
    return ns.Forms.IsPreview() or state.power.spell ~= nil
end

local function ApplyIcons()
    local shiftIcon = S.Icon(state.shift.spell or S.CAT_FORM)
    shiftBadge.icon:SetTexture(shiftIcon or "Interface\\Icons\\Ability_Druid_CatForm")
    local powerIcon = S.Icon(state.power.spell or S.SHIFTING_POWER)
    powerBadge.icon:SetTexture(powerIcon or "Interface\\Icons\\Spell_Nature_WispSplode")
end

local function ApplyVisibility()
    ReadCosts()
    ApplyIcons()
    local before = (shiftBadge:IsShown() and 1 or 0) + (powerBadge:IsShown() and 2 or 0)
    shiftBadge:SetShown(ShiftShown())
    powerBadge:SetShown(PowerShown())
    local after = (shiftBadge:IsShown() and 1 or 0) + (powerBadge:IsShown() and 2 or 0)
    UpdateCounts()
    UpdatePowerCooldown()
    return before ~= after
end

local function ApplyBadgeLook(badge)
    local cfg = ns.db.shift
    local inset = Style.ApplyPanel(badge)
    Style.ApplyShadow(badge)
    Style.Inset(badge.icon, badge, inset)
    Style.Inset(badge.shade, badge, inset)
    Style.Inset(badge.cooldown, badge, inset)
    Style.CropIcon(badge.icon)
    badge.icon:SetShown(cfg.icon)
    badge.shade:SetShown(cfg.icon)
    local top = MaxCount()
    for n = 0, top do
        local fs = Digit(badge, n)
        Style.SetFont(fs, cfg.fontSize)
        fs:SetText(n == top and (n .. "+") or tostring(n))
        if n == 0 then
            fs:SetTextColor(Style.Color(cfg.zeroColor))
        end
    end
    for n, fs in pairs(badge.digits) do
        if n > top then
            fs:SetAlpha(0)
            fs:SetText("")
        end
    end
    badge.curveKey = nil -- the count range may have changed
end

-- Called by Layout.lua with the vertical extent of the bar group, relative to the HUD's centre.
function Shift:Place(top, bottom)
    local cfg = ns.db.shift
    local hud = ns.hud
    local height = cfg.size > 0 and cfg.size or math.max(12, top - bottom)
    local middle = cfg.size > 0 and 0 or (top + bottom) / 2
    local gap = cfg.gap
    local half = ns.db.hud.width / 2
    local leftX, rightX = -half - gap, half + gap

    local function Put(badge, side)
        badge:ClearAllPoints()
        badge:SetSize(height, height)
        if side == "LEFT" then
            badge:SetPoint("RIGHT", hud, "CENTER", leftX, middle)
            leftX = leftX - height - gap
        else
            badge:SetPoint("LEFT", hud, "CENTER", rightX, middle)
            rightX = rightX + height + gap
        end
    end

    local shiftSide = (cfg.side == "RIGHT") and "RIGHT" or "LEFT"
    local powerSide = (cfg.side == "LEFT") and "LEFT" or "RIGHT"
    if shiftBadge:IsShown() then
        Put(shiftBadge, shiftSide)
    end
    if powerBadge:IsShown() then
        Put(powerBadge, powerSide)
    end
end

function Shift:Refresh()
    ApplyBadgeLook(shiftBadge)
    ApplyBadgeLook(powerBadge)
    ApplyVisibility()
end

function Shift:OnEnable()
    ns.OnUnit("UNIT_POWER_FREQUENT", function(_, _, token)
        if token == "MANA" or token == nil then
            UpdateCounts()
        end
    end)
    ns.OnUnit("UNIT_POWER_UPDATE", UpdateCounts)
    local function Reread()
        if ApplyVisibility() then
            ns.Fire("LAYOUT_DIRTY")
        end
    end
    ns.OnUnit("UNIT_MAXPOWER", Reread)
    ns.On("SPELLS_CHANGED", Reread)
    ns.On("PLAYER_ENTERING_WORLD", Reread)
    ns.On("PLAYER_REGEN_ENABLED", Reread)
    ns.On("PLAYER_REGEN_DISABLED", function()
        -- Last chance to build curves from readable numbers before mana turns secret.
        ReadCosts()
        Curves(shiftBadge, state.shift.cost)
        Curves(powerBadge, state.power.cost)
    end)
    ns.On("SPELL_UPDATE_COOLDOWN", UpdatePowerCooldown)
    ns.Listen("FORM_CHANGED", function()
        ApplyVisibility()
    end)
end

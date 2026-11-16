-- Resource bars.
--   primary  the form's own power: energy (Cat), rage (Bear), mana (everything else)
--   mana     mana while the main bar shows energy or rage, so mana is visible in every form
--   energy   "background energy": the Cat Form energy waiting while you are in another form
--
-- Power is secret in combat, so nothing here reads it: UnitPower/UnitPowerMax go straight into
-- StatusBar:SetMinMaxValues/SetValue and FontString:SetText, which accept secrets.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Bars = ns.NewModule("ResourceBars")
local Style = ns.Style
local MANA, RAGE, ENERGY = Enum.PowerType.Mana, Enum.PowerType.Rage, Enum.PowerType.Energy

local INTERPOLATION = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut

local function CreateBar(key)
    local frame = CreateFrame("Frame", nil, ns.hud)
    frame.key = key
    Style.CreatePanel(frame)

    local bar = CreateFrame("StatusBar", nil, frame)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    frame.bar = bar

    -- Text lives on its own frame above the fill (and above an underlay bar).
    local overlay = CreateFrame("Frame", nil, frame)
    overlay:SetAllPoints(frame)
    overlay:SetFrameLevel(frame:GetFrameLevel() + 5)
    frame.overlay = overlay
    frame.text = overlay:CreateFontString(nil, "OVERLAY")
    frame.text:SetPoint("CENTER")

    local spark = bar:CreateTexture(nil, "OVERLAY")
    spark:SetTexture(ns.Media.SPARK)
    spark:SetBlendMode("ADD")
    spark:Hide()
    frame.spark = spark
    return frame
end

local primary = CreateBar("primary")
local mana = CreateBar("mana")
local energy = CreateBar("energy")
Bars.primary, Bars.mana, Bars.energy = primary, mana, energy

-- Underlay: the background-energy fill drawn inside the main bar's panel, under its fill.
local underlay = CreateFrame("StatusBar", nil, primary)
underlay:SetMinMaxValues(0, 1)
underlay:SetValue(0)
underlay:Hide()
Bars.underlay = underlay

---------------------------------------------------------------------------------------------------
-- What shows in which form
---------------------------------------------------------------------------------------------------
local function Kind()
    return ns.Forms.kind
end

local function ManaShown()
    local db = ns.db.mana
    local kind = Kind()
    return db.enabled and (kind == "cat" or kind == "bear") and db.showIn[kind] and true or false
end

local catKnown = false

local function EnergyWanted()
    local db = ns.db.energy
    local kind = Kind()
    if not db.enabled or kind == "cat" then
        return false
    end
    if not (catKnown or ns.Forms.IsPreview()) then
        return false
    end
    return db.showIn[kind] and true or false
end

local function EnergyBarShown()
    return EnergyWanted() and ns.db.energy.mode ~= "underlay"
end

local function UnderlayShown()
    return EnergyWanted() and ns.db.energy.mode == "underlay" and ns.db.primary.enabled
end

---------------------------------------------------------------------------------------------------
-- Updates
---------------------------------------------------------------------------------------------------
local SAMPLE = { [MANA] = { 6200, 8000 }, [RAGE] = { 45, 100 }, [ENERGY] = { 70, 100 } }

local function Read(powerType)
    if ns.Forms.IsPreview() then
        local sample = SAMPLE[powerType]
        return sample[1], sample[2]
    end
    return UnitPower("player", powerType), UnitPowerMax("player", powerType)
end

local function SetBar(bar, current, maximum, smooth)
    bar:SetMinMaxValues(0, maximum)
    if smooth and INTERPOLATION then
        bar:SetValue(current, INTERPOLATION)
    else
        bar:SetValue(current)
    end
end

local function SetText(frame, mode, powerType, current)
    local text = frame.text
    if mode == "none" or mode == nil then
        text:SetText("")
        return
    end
    if mode == "value" then
        text:SetText(current)
        return
    end
    local percent
    if ns.Forms.IsPreview() then
        local sample = SAMPLE[powerType]
        percent = sample[1] / sample[2] * 100
    else
        percent = ns.PowerPercent(powerType)
    end
    if percent == nil then
        text:SetText(current)
    elseif mode == "percent" then
        text:SetText(string.format("%d%%", percent))
    else
        text:SetText(string.format("%s  %d%%", current, percent))
    end
end

local function UpdatePrimary()
    if not primary:IsShown() then
        return
    end
    local powerType = ns.Forms.PrimaryPower()
    local current, maximum = Read(powerType)
    SetBar(primary.bar, current, maximum, ns.db.primary.smooth)
    SetText(primary, ns.db.primary.text, powerType, current)
end

local function UpdateMana()
    if not mana:IsShown() then
        return
    end
    local current, maximum = Read(MANA)
    SetBar(mana.bar, current, maximum, true)
    SetText(mana, ns.db.mana.text, MANA, current)
end

local function UpdateEnergy()
    local barShown, underlayShown = energy:IsShown(), underlay:IsShown()
    if not (barShown or underlayShown) then
        return
    end
    local current, maximum = Read(ENERGY)
    if barShown then
        SetBar(energy.bar, current, maximum, true)
        SetText(energy, ns.db.energy.text, ENERGY, current)
    end
    if underlayShown then
        SetBar(underlay, current, maximum, true)
    end
end

local function UpdateAll()
    UpdatePrimary()
    UpdateMana()
    UpdateEnergy()
end
Bars.UpdateAll = UpdateAll

-- Energy isn't the displayed power outside Cat Form, and power events for it aren't guaranteed
-- there, so the background-energy bar is also polled while it shows.
local ticker
local function UpdateTicker()
    local need = (energy:IsShown() or underlay:IsShown()) and not ns.Forms.IsPreview()
    if need and not ticker then
        ticker = C_Timer.NewTicker(0.2, UpdateEnergy)
    elseif not need and ticker then
        ticker:Cancel()
        ticker = nil
    end
end

---------------------------------------------------------------------------------------------------
-- Appearance
---------------------------------------------------------------------------------------------------
local function ApplyBarLook(frame, color, height, fontSize, sparkOn, align)
    local db = ns.db
    frame:SetSize(db.hud.width, math.max(1, height))
    local inset = Style.ApplyPanel(frame)
    Style.ApplyShadow(frame)
    Style.Inset(frame.bar, frame, inset)
    frame.bar:SetStatusBarTexture(ns.Media.BarTexture(db.style.barTexture))
    frame.bar:SetStatusBarColor(Style.Color(color))
    Style.SetFont(frame.text, fontSize)
    frame.text:ClearAllPoints()
    align = align or "CENTER"
    if align == "LEFT" then
        frame.text:SetPoint("LEFT", frame, "LEFT", inset + 3, 0)
    elseif align == "RIGHT" then
        frame.text:SetPoint("RIGHT", frame, "RIGHT", -inset - 3, 0)
    else
        frame.text:SetPoint("CENTER", frame, "CENTER", 0, 0)
    end
    local spark = frame.spark
    if sparkOn and height >= 8 then
        local fill = frame.bar:GetStatusBarTexture()
        spark:ClearAllPoints()
        spark:SetSize(math.max(8, height * 0.8), height * 1.9)
        local ok = fill and pcall(spark.SetPoint, spark, "CENTER", fill, "RIGHT", 0, 0)
        spark:SetShown(ok and true or false)
        spark:SetVertexColor(1, 1, 1, 0.55)
    else
        spark:Hide()
    end
end

local function ApplyForm()
    local db = ns.db
    local _, powerKey = ns.Forms.PrimaryPower()
    primary:SetShown(db.primary.enabled)
    primary.bar:SetStatusBarColor(Style.Color(db.colors[powerKey]))
    mana:SetShown(ManaShown())
    energy:SetShown(EnergyBarShown())
    underlay:SetShown(UnderlayShown())
    UpdateTicker()
    UpdateAll()
end

function Bars:Refresh()
    local db = ns.db
    catKnown = ns.Spells.Known(ns.Spells.CAT_FORM) ~= nil
    local size = db.style.fontSize
    local _, powerKey = ns.Forms.PrimaryPower()
    ApplyBarLook(primary, db.colors[powerKey], db.primary.height, size, db.primary.spark, db.primary.textAlign)
    ApplyBarLook(mana, db.colors.mana, db.mana.height, math.max(8, size - 3), false)
    ApplyBarLook(energy, db.colors.backgroundEnergy, db.energy.height, math.max(8, size - 3), false)

    -- The underlay shares the main bar's inner rectangle, one level under its fill.
    local inset = Style.Pixel(primary) * (db.style.borderSize or 0)
    Style.Inset(underlay, primary, inset)
    underlay:SetStatusBarTexture(ns.Media.BarTexture(db.style.barTexture))
    underlay:SetStatusBarColor(Style.Color(db.colors.backgroundEnergy, 0.55))
    underlay:SetFrameLevel(primary:GetFrameLevel() + 1)
    primary.bar:SetFrameLevel(primary:GetFrameLevel() + 2)
    ApplyForm()
end

function Bars:OnEnable()
    ns.RegisterBlock("primary", primary, function()
        return ns.db.primary.enabled and ns.db.primary.height or 0
    end)
    ns.RegisterBlock("mana", mana, function()
        return ManaShown() and ns.db.mana.height or 0
    end)
    ns.RegisterBlock("energy", energy, function()
        return EnergyBarShown() and ns.db.energy.height or 0
    end)

    ns.OnUnit("UNIT_POWER_FREQUENT", function(_, _, token)
        if token == "MANA" then
            if ns.Forms.PrimaryPower() == MANA then
                UpdatePrimary()
            else
                UpdateMana()
            end
        elseif token == "ENERGY" then
            if ns.Forms.PrimaryPower() == ENERGY then
                UpdatePrimary()
            else
                UpdateEnergy()
            end
        elseif token == "RAGE" then
            UpdatePrimary()
        else
            UpdateAll()
        end
    end)
    ns.OnUnit("UNIT_POWER_UPDATE", UpdateAll)
    ns.OnUnit("UNIT_MAXPOWER", UpdateAll)
    ns.On("PLAYER_ENTERING_WORLD", UpdateAll)
    ns.On("SPELLS_CHANGED", function()
        local known = ns.Spells.Known(ns.Spells.CAT_FORM) ~= nil
        if known ~= catKnown then
            catKnown = known
            ApplyForm()
            ns.Fire("LAYOUT_DIRTY")
        end
    end)
    ns.Listen("FORM_CHANGED", ApplyForm)
end

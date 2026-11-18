-- Health bar (off by default): the player's health as a thin bar in the bar group.
--
-- Health is secret in combat. The bar takes UnitHealth / UnitHealthMax straight into
-- SetMinMaxValues / SetValue, and the text goes through string.format (both accept secrets);
-- the percentage comes from UnitHealthPercent with CurveConstants.ScaleTo100, as EllesmereUI's
-- nameplates read it (EUI_Nameplates_Health.lua). Its height does not depend on the form, so it
-- never moves the HUD on a shapeshift.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Health = ns.NewModule("HealthBar")
local Style = ns.Style
local INTERPOLATION = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut

local frame = CreateFrame("Frame", nil, ns.hud)
frame:SetSize(240, 8)
frame:Hide()
Style.CreatePanel(frame)
local bar = CreateFrame("StatusBar", nil, frame)
bar:SetMinMaxValues(0, 1)
bar:SetValue(1)
local overlay = CreateFrame("Frame", nil, frame)
overlay:SetAllPoints(frame)
overlay:SetFrameLevel(frame:GetFrameLevel() + 8)
local text = overlay:CreateFontString(nil, "OVERLAY")
text:SetPoint("CENTER")
Health.frame, Health.bar, Health.text = frame, bar, text

local function Percent()
    if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        local ok, value = pcall(UnitHealthPercent, "player", true, CurveConstants.ScaleTo100)
        if ok then
            return value
        end
    end
    return nil
end

local function Update()
    if not frame:IsShown() then
        return
    end
    local cfg = ns.db.health
    local current, maximum = UnitHealth("player"), UnitHealthMax("player")
    if maximum ~= nil then
        bar:SetMinMaxValues(0, maximum)
    end
    if current ~= nil then
        if cfg.smooth and INTERPOLATION then
            bar:SetValue(current, INTERPOLATION)
        else
            bar:SetValue(current)
        end
    end
    local mode = frame:GetHeight() >= 8 and cfg.text or "none"
    if mode == "value" and current ~= nil then
        text:SetText(string.format("%d", current))
    elseif mode == "percent" then
        local percent = Percent()
        text:SetText(percent ~= nil and string.format("%.0f%%", percent) or "")
    elseif mode == "both" and current ~= nil then
        local percent = Percent()
        text:SetText(percent ~= nil and string.format("%d  %.0f%%", current, percent) or string.format("%d", current))
    else
        text:SetText("")
    end
end
Health.Update = Update

function Health:Refresh()
    local db = ns.db
    local cfg = db.health
    frame:SetSize(db.hud.width, math.max(2, cfg.height))
    frame:SetShown(cfg.enabled)
    local inset = Style.ApplyPanel(frame)
    Style.ApplyShadow(frame)
    Style.Inset(bar, frame, inset)
    bar:SetStatusBarTexture(ns.Media.BarTexture(db.style.barTexture))
    bar:SetStatusBarColor(Style.Color(db.colors.health))
    Style.SetFont(text, math.max(8, math.min(db.style.fontSize, cfg.height + 2)))
    Update()
end

function Health:OnEnable()
    -- Constant height in every form, zero when off.
    ns.RegisterBlock("health", frame, function()
        return ns.db.health.enabled and ns.db.health.height or 0
    end)
    ns.OnUnit("UNIT_HEALTH", Update)
    ns.OnUnit("UNIT_MAXHEALTH", Update)
    ns.On("PLAYER_ENTERING_WORLD", Update)
end

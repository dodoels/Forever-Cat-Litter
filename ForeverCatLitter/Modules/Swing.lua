-- Swing timer: a thin line inside the bottom of the main bar that fills from left to right until
-- the next auto-attack. Cat, Bear and caster form by default (swing.showIn). It sits inside the main bar,
-- so it takes no room in the layout and nothing moves.
--
-- Timing comes from the PLAYER_SWING event (duration, weapon slot); its duration is a plain number
-- in combat (Catnip, Swing.lua, verified in game). While Maul is queued the line takes the Maul
-- colour: C_Spell.IsCurrentSpell on Maul's name, re-read on ACTIONBAR_UPDATE_STATE and
-- CURRENT_SPELL_CAST_CHANGED (Catnip's approach). The line only animates while a swing counts
-- down; idle, it does no per-frame work.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Swing = ns.NewModule("Swing")
local Style = ns.Style
local S = ns.Spells

local line = CreateFrame("StatusBar", nil, ns.hud)
line:SetMinMaxValues(0, 1)
line:SetValue(0)
line:Hide()
local back = line:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints(line)
back:SetTexture(ns.Media.WHITE)
Swing.line = line

local start, duration = 0, 0
local maulQueued = false

local function Wanted()
    local cfg = ns.db.swing
    local kind = ns.Forms.kind
    return cfg.enabled and cfg.showIn[kind] and ns.db.primary.enabled and true or false
end

local function OnUpdate()
    local progress = duration > 0 and (GetTime() - start) / duration or 1
    if progress >= 1 then
        line:SetValue(1)
        line:SetScript("OnUpdate", nil)
        return
    end
    line:SetValue(progress)
end

local function Color()
    local cfg = ns.db.swing
    line:SetStatusBarColor(Style.Color(maulQueued and cfg.maulColor or cfg.color))
end

local function OnSwing(_, swingDuration)
    if not line:IsShown() then
        return
    end
    if swingDuration == nil or ns.IsSecret(swingDuration) or type(swingDuration) ~= "number" or swingDuration <= 0 then
        return
    end
    start, duration = GetTime(), swingDuration
    line:SetValue(0)
    line:SetScript("OnUpdate", OnUpdate)
end
Swing.OnSwing = OnSwing

local function UpdateMaul()
    local queued = false
    local known = S.Known(ns.GameData.ranks.Maul[1])
    local name = known and S.Name(known)
    local IsCurrent = (C_Spell and C_Spell.IsCurrentSpell) or rawget(_G, "IsCurrentSpell")
    if name and IsCurrent then
        local ok, value = pcall(IsCurrent, name)
        queued = ok and not ns.IsSecret(value) and value and true or false
    end
    if queued ~= maulQueued then
        maulQueued = queued
        Color()
    end
end
Swing.UpdateMaul = UpdateMaul
function Swing.MaulQueued()
    return maulQueued
end

function Swing:Refresh()
    local cfg = ns.db.swing
    local bar = ns.modules.ResourceBars.primary
    local inset = Style.Pixel(bar) * (ns.db.style.borderSize or 0)
    local thickness = math.max(Style.Pixel(bar), Style.Snap(bar, cfg.thickness))
    line:SetParent(bar)
    line:SetFrameLevel(bar:GetFrameLevel() + 6)
    line:ClearAllPoints()
    line:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", inset, inset)
    line:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -inset, inset)
    line:SetHeight(thickness)
    line:SetStatusBarTexture(ns.Media.WHITE)
    back:SetVertexColor(0, 0, 0, cfg.backAlpha)
    Color()
    local show = Wanted()
    line:SetShown(show)
    if not show then
        line:SetScript("OnUpdate", nil)
    elseif ns.Forms.IsPreview() then
        line:SetValue(0.6)
    end
end

function Swing:OnEnable()
    ns.On("PLAYER_SWING", OnSwing)
    ns.On("ACTIONBAR_UPDATE_STATE", UpdateMaul)
    ns.On("CURRENT_SPELL_CAST_CHANGED", UpdateMaul)
    ns.Listen("FORM_CHANGED", function()
        Swing:Refresh()
        UpdateMaul()
    end)
end

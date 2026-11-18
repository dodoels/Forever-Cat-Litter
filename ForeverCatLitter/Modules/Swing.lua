-- Swing timer: a thin line that fills from left to right until the next auto-attack. Cat, Bear and
-- caster form by default (swing.showIn). Two places (swing.position):
--   bottom  its own thin row at the bottom of the bars (block "swing"), so the main bar keeps only
--           its marks and the GCD trail. The row has the same height in every form: where the
--           swing isn't shown (Moonkin, Travel) it stays as an empty dark strip, so nothing moves.
--   inside  inside the bottom of the main bar (no room taken; the 1.3 look).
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

local row = CreateFrame("Frame", nil, ns.hud) -- the block, when the swing has its own row
row:SetSize(240, 4)
row:Hide()
Style.CreatePanel(row)
Swing.row = row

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

local function OwnRow()
    local cfg = ns.db.swing
    return cfg.enabled and cfg.position ~= "inside"
end

-- Shown in this form (the row itself, when it has one, shows in every form).
local function Wanted()
    local cfg = ns.db.swing
    local kind = ns.Forms.kind
    if not (cfg.enabled and cfg.showIn[kind]) then
        return false
    end
    return OwnRow() or ns.db.primary.enabled
end

-- The row's height: the line plus the border around it, the same in every form.
local function RowHeight()
    if not OwnRow() then
        return 0
    end
    return ns.db.swing.thickness + 2 * (ns.db.style.borderSize or 0)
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
    local host
    if OwnRow() then
        row:SetSize(ns.db.hud.width, math.max(1, RowHeight()))
        row:Show()
        Style.ApplyPanel(row)
        Style.ApplyShadow(row)
        host = row
    else
        row:Hide()
        host = ns.modules.ResourceBars.primary
    end
    local inset = Style.Pixel(host) * (ns.db.style.borderSize or 0)
    local thickness = math.max(Style.Pixel(host), Style.Snap(host, cfg.thickness))
    line:SetParent(host)
    line:SetFrameLevel(host:GetFrameLevel() + 6)
    line:ClearAllPoints()
    line:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", inset, inset)
    line:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -inset, inset)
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
    ns.RegisterBlock("swing", row, RowHeight)
    ns.On("PLAYER_SWING", OnSwing)
    ns.On("ACTIONBAR_UPDATE_STATE", UpdateMaul)
    ns.On("CURRENT_SPELL_CAST_CHANGED", UpdateMaul)
    ns.Listen("FORM_CHANGED", function()
        Swing:Refresh()
        UpdateMaul()
    end)
end

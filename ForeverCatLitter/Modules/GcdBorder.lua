-- Global cooldown: a trail that runs once around the main bar's border, clockwise from the
-- top-left corner, in the time the GCD lasts.
--
-- Forever reports the GCD on Classic's GCD spell 29515 (S.GCD; Catnip Gcd.lua, after
-- EllesmereUI's Forever fix). Its isActive flag stays plain in combat; its start and duration are
-- secret then. The trail needs the time each frame, so it is timed here: it starts when isActive
-- turns on (SPELL_UPDATE_COOLDOWN), with the real duration when readable (out of combat) and
-- otherwise the Classic length: 1.0 s with energy (Cat Form), 1.5 s with anything else (Catnip
-- measured 0.99 s and 1.50 s in game, 2026-10-10). It does per-frame work only while a GCD runs.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Gcd = ns.NewModule("GcdBorder")
local Style = ns.Style
local S = ns.Spells

local holder = CreateFrame("Frame", nil, ns.hud)
holder:Hide()
-- top (left to right), right (top to bottom), bottom (right to left), left (bottom to top)
local edges = {}
for index = 1, 4 do
    local edge = holder:CreateTexture(nil, "OVERLAY", nil, 7)
    edge:SetTexture(ns.Media.WHITE)
    edge:Hide()
    edges[index] = edge
end
Gcd.holder, Gcd.edges = holder, edges

local start, length = 0, 0
local wasActive = false
local width, height, thickness = 0, 0, 2
local spans = { 0, 0, 0, 0 } -- edge lengths, set on Refresh (no table per frame)

local function Draw(progress)
    local perimeter = 2 * (width + height)
    local done = math.max(0, math.min(1, progress)) * perimeter
    for index = 1, 4 do
        local edge = edges[index]
        local covered = math.max(0, math.min(spans[index], done))
        done = done - spans[index]
        if covered <= 0 then
            edge:Hide()
        else
            edge:ClearAllPoints()
            if index == 1 then
                edge:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
                edge:SetSize(covered, thickness)
            elseif index == 2 then
                edge:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
                edge:SetSize(thickness, covered)
            elseif index == 3 then
                edge:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 0, 0)
                edge:SetSize(covered, thickness)
            else
                edge:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, 0)
                edge:SetSize(thickness, covered)
            end
            edge:Show()
        end
    end
end
Gcd.Draw = Draw

local function Stop()
    holder:SetScript("OnUpdate", nil)
    for index = 1, 4 do
        edges[index]:Hide()
    end
end

local function OnUpdate()
    local progress = length > 0 and (GetTime() - start) / length or 1
    if progress >= 1 then
        Stop()
        return
    end
    Draw(progress)
end

local function ClassicLength()
    local ok, powerType = pcall(UnitPowerType, "player")
    if ok and not ns.IsSecret(powerType) and powerType == Enum.PowerType.Energy then
        return 1.0
    end
    return 1.5
end

local function OnCooldown()
    if not holder:IsShown() or not (C_Spell and C_Spell.GetSpellCooldown) then
        return
    end
    local ok, info = pcall(C_Spell.GetSpellCooldown, S.GCD)
    if not ok or type(info) ~= "table" or ns.IsSecret(info) then
        return
    end
    local active = info.isActive
    if ns.IsSecret(active) then
        return
    end
    active = active and true or false
    if active and not wasActive then
        start = GetTime()
        local readable = ns.PlainNumber(info.duration)
        local begun = ns.PlainNumber(info.startTime)
        if readable and readable > 0 and readable <= 2 then
            length = readable
            if begun and begun > 0 then
                start = begun
            end
        else
            length = ClassicLength()
        end
        holder:SetScript("OnUpdate", OnUpdate)
    elseif not active and wasActive then
        Stop()
    end
    wasActive = active
end
Gcd.OnCooldown = OnCooldown

function Gcd:Refresh()
    local cfg = ns.db.gcd
    local bar = ns.modules.ResourceBars.primary
    holder:SetParent(bar)
    holder:ClearAllPoints()
    holder:SetAllPoints(bar)
    holder:SetFrameLevel(bar:GetFrameLevel() + 9)
    width, height = bar:GetWidth(), bar:GetHeight()
    spans[1], spans[2], spans[3], spans[4] = width, height, width, height
    thickness = math.max(Style.Pixel(bar), Style.Snap(bar, cfg.thickness))
    for index = 1, 4 do
        edges[index]:SetVertexColor(Style.Color(cfg.color))
    end
    local show = cfg.enabled and ns.db.primary.enabled and true or false
    holder:SetShown(show)
    Stop()
    if show and ns.Forms.IsPreview() then
        Draw(0.4)
    end
end

function Gcd:OnEnable()
    ns.On("SPELL_UPDATE_COOLDOWN", OnCooldown)
end

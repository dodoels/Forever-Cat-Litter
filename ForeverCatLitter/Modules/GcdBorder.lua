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
-- Additive, so the line reads as light on top of the bar's border.
local edges = {}
for index = 1, 4 do
    local edge = holder:CreateTexture(nil, "OVERLAY", nil, 6)
    edge:SetTexture(ns.Media.WHITE)
    edge:SetBlendMode("ADD")
    edge:Hide()
    edges[index] = edge
end
-- A soft glowing dot at the moving end of the line.
local head = holder:CreateTexture(nil, "OVERLAY", nil, 7)
head:SetTexture(ns.Media.GLOW_DOT)
head:SetBlendMode("ADD")
head:Hide()
Gcd.holder, Gcd.edges, Gcd.head = holder, edges, head
local headOn = true

local start, length = 0, 0
local width, height, thickness = 0, 0, 2
local spans = { 0, 0, 0, 0 } -- edge lengths, set on Refresh (no table per frame)

local function Draw(progress)
    local perimeter = 2 * (width + height)
    local done = math.max(0, math.min(1, progress)) * perimeter
    local headPlaced = false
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
            if covered < spans[index] and not headPlaced then
                -- the line ends on this edge: the dot goes there
                headPlaced = true
                head:ClearAllPoints()
                local half = thickness / 2
                if index == 1 then
                    head:SetPoint("CENTER", holder, "TOPLEFT", covered, -half)
                elseif index == 2 then
                    head:SetPoint("CENTER", holder, "TOPRIGHT", -half, -covered)
                elseif index == 3 then
                    head:SetPoint("CENTER", holder, "BOTTOMRIGHT", -covered, half)
                else
                    head:SetPoint("CENTER", holder, "BOTTOMLEFT", half, covered)
                end
            end
        end
    end
    head:SetShown(headOn and headPlaced)
end
Gcd.Draw = Draw

local function Stop()
    holder:SetScript("OnUpdate", nil)
    head:Hide()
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

local sweepEnd = 0 -- GetTime() the running trail ends; 0 when none
local namedAt = 0 -- when the last SPELL_UPDATE_COOLDOWN naming a spell came (a GCD's start)

local function GcdInfo()
    if not (C_Spell and C_Spell.GetSpellCooldown) then
        return nil
    end
    local ok, info = pcall(C_Spell.GetSpellCooldown, S.GCD)
    if not ok or type(info) ~= "table" or ns.IsSecret(info) or ns.IsSecret(info.isActive) then
        return nil
    end
    return info
end

local function StartTrail(info, from)
    start = from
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
    sweepEnd = start + length
    holder:SetScript("OnUpdate", OnUpdate)
end

-- A GCD that reads active while no trail runs gets one. Judged by time, not by an inactive ->
-- active change: back-to-back GCDs never read inactive in between (Catnip, Gcd.lua).
local function OnCooldown(_, spellID)
    if not holder:IsShown() then
        return
    end
    local now = GetTime()
    if spellID ~= nil and not ns.IsSecret(spellID) then
        namedAt = now
    end
    local info = GcdInfo()
    if not info then
        return
    end
    if info.isActive and now >= sweepEnd then
        StartTrail(info, now)
    elseif not info.isActive and now < sweepEnd then
        Stop()
        sweepEnd = 0
    end
end
Gcd.OnCooldown = OnCooldown

-- A cast of a spell that is itself under the GCD while an older trail still runs means a new GCD
-- began back to back. The GCD's cooldown update comes 0.10-0.17 s before the cast event (Catnip,
-- measured 2026-10-10), so the new trail starts from that update. Off-GCD spells (Maul) don't
-- count: their own isOnGCD is false.
local function OnCast(_, unit, _, spellID)
    if unit ~= "player" or not holder:IsShown() or spellID == nil or ns.IsSecret(spellID) then
        return
    end
    local now = GetTime()
    if now - start < 0.4 then
        return -- this GCD's own trail
    end
    local info = GcdInfo()
    if not (info and info.isActive) then
        return
    end
    local ok, own = pcall(C_Spell.GetSpellCooldown, spellID)
    if not ok or type(own) ~= "table" or ns.IsSecret(own) or ns.IsSecret(own.isOnGCD) or own.isOnGCD ~= true then
        return
    end
    StartTrail(info, (now - namedAt <= 0.3) and namedAt or now)
end
Gcd.OnCast = OnCast

-- The colour the main bar shows in this form.
local function BarColor()
    local colors, kind = ns.db.colors, ns.Forms.kind
    if kind == "cat" then
        return colors.energy
    elseif kind == "bear" then
        return colors.rage
    end
    return colors.mana
end

-- A bright highlight that stands out against a colour: the opposite hue, light and not too
-- saturated (yellow energy -> sky blue, red rage -> cyan, blue mana -> gold).
function Gcd.ContrastColor(color)
    local r, g, b = color[1], color[2], color[3]
    local high, low = math.max(r, g, b), math.min(r, g, b)
    local delta = high - low
    local hue = 0
    if delta > 0 then
        if high == r then
            hue = ((g - b) / delta) % 6
        elseif high == g then
            hue = (b - r) / delta + 2
        else
            hue = (r - g) / delta + 4
        end
        hue = hue / 6
    end
    hue = (hue + 0.5) % 1
    local saturation = delta > 0.05 and 0.55 or 0 -- a grey bar gets white
    local value = 1
    local i = math.floor(hue * 6)
    local f = hue * 6 - i
    local p, q, t = value * (1 - saturation), value * (1 - f * saturation), value * (1 - (1 - f) * saturation)
    i = i % 6
    if i == 0 then
        return value, t, p
    elseif i == 1 then
        return q, value, p
    elseif i == 2 then
        return p, value, t
    elseif i == 3 then
        return p, q, value
    elseif i == 4 then
        return t, p, value
    end
    return value, p, q
end

local function ApplyColor()
    local cfg = ns.db.gcd
    local r, g, b, a
    if cfg.colorMode == "custom" then
        r, g, b, a = Style.Color(cfg.color)
    else
        r, g, b = Gcd.ContrastColor(BarColor())
        a = 1
    end
    for index = 1, 4 do
        edges[index]:SetVertexColor(r, g, b, a)
    end
    head:SetVertexColor(r, g, b, a)
end
Gcd.ApplyColor = ApplyColor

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
    local dot = math.max(5, thickness * 5)
    head:SetSize(dot, dot)
    headOn = cfg.head and true or false
    ApplyColor()
    local show = cfg.enabled and ns.db.primary.enabled and true or false
    holder:SetShown(show)
    Stop()
    sweepEnd = 0
    if show and ns.Forms.IsPreview() then
        Draw(0.4)
    end
end

function Gcd:OnEnable()
    ns.On("SPELL_UPDATE_COOLDOWN", OnCooldown)
    ns.OnUnit("UNIT_SPELLCAST_SUCCEEDED", OnCast)
    ns.OnUnit("UNIT_SPELLCAST_START", OnCast)
    ns.Listen("FORM_CHANGED", ApplyColor) -- the bar's colour changes with the form
end

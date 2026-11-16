-- Combo points (Cat Form): five segments in a row.
--
-- Forever keeps combo points on the target (Classic rules), so the count comes from
-- GetComboPoints("player", "target"); UnitPower keeps the previous target's count after a swap.
-- The count is secret in combat, so each segment is a StatusBar ranging i-1..i fed the raw value:
-- it is full when points >= i and empty below, and Lua never compares the number.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Combo = ns.NewModule("ComboPoints")
local Style = ns.Style
local MAX = 5

local holder = CreateFrame("Frame", nil, ns.hud)
holder:SetSize(240, 9)
Combo.frame = holder

local segments = {}
for i = 1, MAX do
    local segment = CreateFrame("Frame", nil, holder)
    Style.CreatePanel(segment)
    segment.shapeBg = segment:CreateTexture(nil, "BACKGROUND", nil, -7)
    segment.bar = CreateFrame("StatusBar", nil, segment)
    segment.bar:SetMinMaxValues(i - 1, i)
    segment.bar:SetValue(0)
    segments[i] = segment
end

local function Shown()
    return ns.db.combo.enabled and ns.Forms.kind == "cat"
end

local function Points()
    if ns.Forms.IsPreview() then
        return 3
    end
    if GetComboPoints then
        local ok, points = pcall(GetComboPoints, "player", "target")
        if ok and points ~= nil then
            return points
        end
    end
    return UnitPower("player", Enum.PowerType.ComboPoints)
end

Combo.Points = Points

local function Update()
    if not holder:IsShown() then
        return
    end
    local points = Points()
    for i = 1, MAX do
        segments[i].bar:SetValue(points)
    end
end
Combo.Update = Update

local function ApplyForm()
    holder:SetShown(Shown())
    Update()
end

function Combo:Refresh()
    local db = ns.db
    local cfg = db.combo
    local width, height = db.hud.width, math.max(2, cfg.height)
    local shape = ns.Media.Shape(cfg.shape)
    holder:SetSize(width, height)

    local pixel = Style.Pixel(holder)
    local gap = Style.Snap(holder, cfg.gap)
    local segmentWidth, startX
    if shape.square then
        segmentWidth = height
        startX = (width - (MAX * height + (MAX - 1) * gap)) / 2
    else
        -- Whole pixels per segment; the leftover is spread from the left so the row spans the bar.
        segmentWidth = math.floor(((width - (MAX - 1) * gap) / MAX) / pixel) * pixel
        startX = (width - (MAX * segmentWidth + (MAX - 1) * gap)) / 2
    end

    for i = 1, MAX do
        local segment = segments[i]
        segment:ClearAllPoints()
        segment:SetSize(segmentWidth, height)
        segment:SetPoint("LEFT", holder, "LEFT", startX + (i - 1) * (segmentWidth + gap), 0)
        local color = (i == MAX and cfg.useLastColor) and db.colors.comboLast or db.colors.combo
        local inset = 0
        if shape.border then
            inset = Style.ApplyPanel(segment, cfg.emptyAlpha)
            segment.fclPanel.bg:Show()
            segment.shapeBg:Hide()
        else
            -- Shaped points: no box; the empty slot is the same shape, darkened.
            Style.ApplyPanel(segment)
            for _, edge in pairs(segment.fclPanel.edges) do
                edge:Hide()
            end
            segment.fclPanel.bg:Hide()
            segment.shapeBg:SetTexture(shape.path)
            segment.shapeBg:SetAllPoints(segment)
            local bg = db.style.backdropColor
            segment.shapeBg:SetVertexColor(bg[1], bg[2], bg[3], (bg[4] or 1) * cfg.emptyAlpha)
            segment.shapeBg:Show()
        end
        Style.Inset(segment.bar, segment, inset)
        if shape.border then
            segment.bar:SetStatusBarTexture(ns.Media.BarTexture(db.style.barTexture))
        else
            segment.bar:SetStatusBarTexture(shape.path)
        end
        segment.bar:SetStatusBarColor(Style.Color(color))
    end
    ApplyForm()
end

function Combo:OnEnable()
    ns.RegisterBlock("combo", holder, function()
        return Shown() and ns.db.combo.height or 0
    end)
    ns.OnUnit("UNIT_POWER_FREQUENT", function(_, _, token)
        if token == "COMBO_POINTS" or token == nil then
            Update()
        end
    end)
    ns.OnUnit("UNIT_POWER_UPDATE", Update)
    ns.OnUnit("UNIT_COMBO_POINTS", Update)
    ns.On("PLAYER_TARGET_CHANGED", Update)
    ns.On("PLAYER_ENTERING_WORLD", Update)
    ns.Listen("FORM_CHANGED", ApplyForm)
end

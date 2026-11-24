-- Combo points (Cat Form): five segments spread across the HUD's width.
--
-- The row keeps its height in every form, so the HUD doesn't shift on a shapeshift. Outside Cat
-- Form the room shows, by choice (combo.offForm): a dark bar across the row (default), the five
-- points empty and dimmed, or nothing.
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
local points = CreateFrame("Frame", nil, holder) -- hidden outside Cat Form; the holder keeps the room
points:SetAllPoints(holder)
local placeholder = CreateFrame("Frame", nil, holder) -- the dark bar shown in its place
placeholder:SetAllPoints(holder)
placeholder:Hide()
Style.CreatePanel(placeholder)
Combo.placeholder, Combo.points = placeholder, points

local segments = {}
for i = 1, MAX do
    local segment = CreateFrame("Frame", nil, points)
    Style.CreatePanel(segment)
    segment.shapeBg = segment:CreateTexture(nil, "BACKGROUND", nil, -7)
    segment.bar = CreateFrame("StatusBar", nil, segment)
    segment.bar:SetMinMaxValues(i - 1, i)
    segment.bar:SetValue(0)
    segments[i] = segment
end
Combo.segments = segments

local function InCat()
    return ns.db.combo.enabled and ns.Forms.kind == "cat"
end

local function Points()
    if ns.Forms.IsPreview() then
        return 3
    end
    if GetComboPoints then
        local ok, count = pcall(GetComboPoints, "player", "target")
        if ok and count ~= nil then
            return count
        end
    end
    return UnitPower("player", Enum.PowerType.ComboPoints)
end
Combo.Points = Points

local function Update()
    if not points:IsShown() then
        return
    end
    local count = InCat() and Points() or 0
    for i = 1, MAX do
        segments[i].bar:SetValue(count)
    end
end
Combo.Update = Update

local function ApplyForm()
    local cfg = ns.db.combo
    local inCat = InCat()
    local mode = cfg.offForm or "bar"
    holder:SetShown(cfg.enabled)
    points:SetShown(inCat or mode == "empty")
    points:SetAlpha(inCat and 1 or 0.45)
    placeholder:SetShown(not inCat and mode == "bar")
    Update()
end

function Combo:Refresh()
    local db = ns.db
    local cfg = db.combo
    local width, height = db.hud.width, math.max(2, cfg.height)
    local shape = ns.Media.Shape(cfg.shape)
    holder:SetSize(width, height)
    Style.ApplyPanel(placeholder)
    Style.ApplyShadow(placeholder)

    local pixel = Style.Pixel(holder)
    local gap = Style.Snap(holder, cfg.gap)
    -- Five equal cells across the whole width, whatever the shape. A box fills its cell; a shaped
    -- point (circle, diamond, paw) is a square as tall as the row, centred in its cell.
    local cell = math.floor(((width - (MAX - 1) * gap) / MAX) / pixel) * pixel
    local startX = (width - (MAX * cell + (MAX - 1) * gap)) / 2

    for i = 1, MAX do
        local segment = segments[i]
        local cellLeft = startX + (i - 1) * (cell + gap)
        segment:ClearAllPoints()
        local color = db.colors["combo" .. i] or ns.DEFAULTS.colors["combo" .. i]
        local inset = 0
        if shape.square then
            local side = math.min(height, cell)
            segment:SetSize(side, side)
            segment:SetPoint("LEFT", holder, "LEFT", cellLeft + (cell - side) / 2, 0)
        else
            segment:SetSize(cell, height)
            segment:SetPoint("LEFT", holder, "LEFT", cellLeft, 0)
        end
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
            segment.shapeBg:SetVertexColor(bg[1], bg[2], bg[3], math.max(0.35, bg[4] or 1) * cfg.emptyAlpha)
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

local function OnPower(_, _, token)
    if token == "COMBO_POINTS" or token == nil then
        Update()
    end
end

function Combo:OnEnable()
    -- Constant height: the row is reserved in every form.
    ns.RegisterBlock("combo", holder, function()
        return ns.db.combo.enabled and ns.db.combo.height or 0
    end)
    ns.OnUnit("UNIT_POWER_FREQUENT", OnPower)
    ns.OnUnit("UNIT_COMBO_POINTS", Update)
    ns.On("PLAYER_TARGET_CHANGED", Update)
    ns.On("PLAYER_ENTERING_WORLD", Update)
    ns.Listen("FORM_CHANGED", ApplyForm)
end

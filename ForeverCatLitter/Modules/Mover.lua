-- Unlock mode: a drag handle over the whole HUD. Position is saved as an offset from the screen
-- centre (db.hud.x / y), so it survives resolution and UI scale changes sensibly.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Mover = ns.NewModule("Mover")
ns.unlocked = false

local handle = CreateFrame("Frame", nil, UIParent)
handle:SetFrameStrata("DIALOG")
handle:EnableMouse(true)
handle:SetMovable(false)
handle:RegisterForDrag("LeftButton")
handle:Hide()

local fill = handle:CreateTexture(nil, "BACKGROUND")
fill:SetTexture("Interface\\Buttons\\WHITE8X8")
fill:SetAllPoints(handle)
local label = handle:CreateFontString(nil, "OVERLAY")
label:SetPoint("BOTTOM", handle, "TOP", 0, 4)
local coords = handle:CreateFontString(nil, "OVERLAY")
coords:SetPoint("TOP", handle, "BOTTOM", 0, -4)

local function Fit()
    local hud, layout = ns.hud, ns.modules.Layout
    local top, bottom = layout.top or 20, layout.bottom or -20
    local pad = 6
    local badge = ns.db.shift.enabled and (math.max(12, (layout.barTop or 9) - (layout.barBottom or -9)) * 2 + 8) or 0
    handle:ClearAllPoints()
    handle:SetPoint("TOPLEFT", hud, "CENTER", -ns.db.hud.width / 2 - pad - badge, top + pad)
    handle:SetPoint("BOTTOMRIGHT", hud, "CENTER", ns.db.hud.width / 2 + pad + badge, bottom - pad)
    handle:SetScale(hud:GetScale())
    coords:SetText(string.format("x %d   y %d", ns.Round(ns.db.hud.x), ns.Round(ns.db.hud.y)))
end

local function SavePosition()
    local hud = ns.hud
    local scale = hud:GetScale()
    local centerX, centerY = hud:GetCenter()
    local parentX, parentY = UIParent:GetCenter()
    if not (centerX and parentX) then
        return
    end
    local db = ns.db.hud
    db.point = "CENTER"
    -- GetCenter is in the frame's own scale; offsets passed to SetPoint are too.
    db.x = ns.Round(centerX - parentX / scale)
    db.y = ns.Round(centerY - parentY / scale)
    ns.modules.Hud:ApplyPosition()
    Fit()
end

handle:SetScript("OnDragStart", function()
    if ns.InCombat() or (ns.Ellesmere and ns.Ellesmere.OwnsPosition()) then
        return
    end
    ns.hud:SetMovable(true)
    ns.hud:StartMoving()
    handle:SetScript("OnUpdate", function()
        local scale = ns.hud:GetScale()
        local centerX, centerY = ns.hud:GetCenter()
        local parentX, parentY = UIParent:GetCenter()
        if centerX and parentX then
            coords:SetText(string.format("x %d   y %d", ns.Round(centerX - parentX / scale), ns.Round(centerY - parentY / scale)))
        end
    end)
end)

handle:SetScript("OnDragStop", function()
    handle:SetScript("OnUpdate", nil)
    ns.hud:StopMovingOrSizing()
    ns.hud:SetMovable(false)
    if ns.hud.SetUserPlaced then
        ns.hud:SetUserPlaced(false)
    end
    SavePosition()
    ns.Fire("POSITION_CHANGED")
end)

function ns.SetUnlocked(unlocked)
    ns.unlocked = unlocked and true or false
    if ns.db then
        ns.db.locked = not ns.unlocked
    end
    if ns.unlocked and ns.isDruid then
        local L = ns.L
        local r, g, b = ns.AccentColor()
        fill:SetVertexColor(r, g, b, 0.18)
        label:SetFont(ns.Media.TextFont(), 12, "OUTLINE")
        label:SetText(L["Drag to move. /miao lock when done."])
        coords:SetFont(ns.Media.TextFont(), 11, "OUTLINE")
        Fit()
        handle:Show()
    else
        handle:Hide()
    end
    ns.modules.Hud.UpdateVisibility()
    ns.Fire("UNLOCK_CHANGED", ns.unlocked)
end

function Mover:Refresh()
    if ns.unlocked then
        Fit()
    end
end

function Mover:OnEnable()
    ns.Listen("LAYOUT_APPLIED", function()
        if ns.unlocked then
            Fit()
        end
    end)
    -- Never start a session unlocked: the handle would swallow clicks in the middle of the screen.
    ns.db.locked = true
end

-- Nudge by whole units (options page buttons).
function ns.NudgeHud(dx, dy)
    local db = ns.db.hud
    db.x, db.y = (db.x or 0) + dx, (db.y or 0) + dy
    ns.modules.Hud:ApplyPosition()
    if ns.unlocked then
        Fit()
    end
end

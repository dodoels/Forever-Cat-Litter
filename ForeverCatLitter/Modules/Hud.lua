-- The HUD root. Its rectangle is the main bar's: every other block is placed around it by
-- Layout.lua, so blocks that come and go with the form never move the bar. Owns position, scale,
-- strata and the show/fade rules.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Hud = ns.NewModule("Hud")

local root = CreateFrame("Frame", "ForeverCatLitterHUD", UIParent)
root:SetSize(240, 18)
root:SetPoint("CENTER", UIParent, "CENTER", 0, -170)
root:SetClampedToScreen(true)
root:Hide()
ns.hud = root

ns.blocks = {} -- key -> { frame = Frame, Height = function() return number end }

function ns.RegisterBlock(key, frame, heightFn, widthFn)
    ns.blocks[key] = { frame = frame, Height = heightFn, Width = widthFn }
end

local function ShouldShow()
    local db = ns.db
    if not ns.isDruid or not db.enabled then
        return false
    end
    if ns.unlocked or ns.Forms.IsPreview() then
        return true
    end
    if db.hud.hideMounted and IsMounted and IsMounted() then
        return false
    end
    local mode = db.hud.visibility
    if mode == "always" then
        return true
    end
    local combat = ns.InCombat()
    local target = UnitExists and UnitExists("target") and true or false
    if mode == "combat" then
        return combat
    elseif mode == "target" then
        return target
    elseif mode == "combat_or_target" then
        return combat or target
    end
    return true
end

local function UpdateVisibility()
    if not ns.ready then
        return
    end
    local show = ShouldShow()
    root:SetShown(show)
    if show then
        local db = ns.db.hud
        local alpha = ns.InCombat() and db.alphaCombat or db.alphaIdle
        if ns.unlocked or ns.Forms.IsPreview() then
            alpha = 1
        end
        root:SetAlpha(alpha)
    end
end
Hud.UpdateVisibility = UpdateVisibility

-- What ApplyPosition last put on the frame. A settings refresh only re-anchors the HUD when the
-- saved position itself changed: anything else (a colour, a size) must not move it. Without this,
-- a HUD placed by another mover (EllesmereUI's unlock anchors, which position the frame without
-- calling our save) jumped back to the saved default on every option change.
local applied = { point = nil, x = nil, y = nil }

function Hud:ApplyPosition()
    local db = ns.db.hud
    local point, x, y = db.point or "CENTER", db.x or 0, db.y or 0
    root:ClearAllPoints()
    root:SetPoint(point, UIParent, point, x, y)
    applied.point, applied.x, applied.y = point, x, y
end

-- Stores where the HUD really is on screen as db.hud.x / y (offsets from the screen centre, in
-- the HUD's own scaled units, as SetPoint takes them). Whoever moved it (our handle, EllesmereUI's
-- unlock mode or its anchors, another mover), the next login puts it back there. Returns true if
-- it read a position.
function Hud.CapturePosition()
    local scale = root:GetScale() or 1
    local centerX, centerY = root:GetCenter()
    local parentX, parentY = UIParent:GetCenter()
    if not (centerX and centerY and parentX and parentY) or scale <= 0 then
        return false
    end
    local db = ns.db.hud
    db.point = "CENTER"
    db.x = ns.Round(centerX - parentX / scale)
    db.y = ns.Round(centerY - parentY / scale)
    applied.point, applied.x, applied.y = db.point, db.x, db.y
    return true
end

local function PositionChanged()
    local db = ns.db.hud
    return applied.point ~= (db.point or "CENTER") or applied.x ~= (db.x or 0) or applied.y ~= (db.y or 0)
end
Hud.PositionChanged = PositionChanged

local geometryPending = false

-- Position, scale and strata. Held back in combat (the HUD carries AuraContainers, see
-- Layout.lua) and applied when combat ends.
local function ApplyGeometry()
    if ns.InCombat() then
        geometryPending = true
        return
    end
    geometryPending = false
    local db = ns.db
    root:SetScale(ns.Clamp(db.hud.scale or 1, 0.4, 3))
    root:SetFrameStrata(db.hud.strata or "MEDIUM")
    if PositionChanged() then
        Hud:ApplyPosition()
    end
end

function Hud:Refresh()
    local db = ns.db
    root:SetSize(db.hud.width, math.max(1, db.primary.height))
    ApplyGeometry()
    UpdateVisibility()
end

function Hud:OnEnable()
    for _, event in ipairs({
        "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED",
        "PLAYER_ENTERING_WORLD", "PLAYER_MOUNT_DISPLAY_CHANGED",
    }) do
        ns.On(event, UpdateVisibility)
    end
    ns.Listen("FORM_CHANGED", UpdateVisibility)
    ns.On("PLAYER_REGEN_ENABLED", function()
        if geometryPending then
            ApplyGeometry()
        end
    end)
    -- Logout and /reload: keep the place the player sees, not only what our settings last said.
    ns.On("PLAYER_LOGOUT", function()
        if ns.db and root:GetNumPoints() > 0 then
            Hud.CapturePosition()
        end
    end)
end

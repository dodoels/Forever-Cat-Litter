-- Shared look: pixel-exact borders, backdrops, fonts, icon cropping. Every visible piece of the
-- HUD is a "panel" (backdrop + inner border) so one set of style settings drives all of them.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Style = {}
ns.Style = Style

local WHITE = "Interface\\Buttons\\WHITE8X8"

-- Size of one physical screen pixel in the frame's coordinate space, so 1px borders stay 1px at
-- any UI scale and HUD scale.
function Style.Pixel(frame)
    local scale = frame and frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
    if not scale or scale <= 0 then
        scale = 1
    end
    local height
    if GetPhysicalScreenSize then
        local _, physical = GetPhysicalScreenSize()
        height = physical
    end
    if not height or height <= 0 then
        height = 768
    end
    return 768 / height / scale
end

-- Rounds a length to whole screen pixels (at least one when the length is positive).
function Style.Snap(frame, length)
    local pixel = Style.Pixel(frame)
    if length <= 0 then
        return 0
    end
    local count = math.floor(length / pixel + 0.5)
    if count < 1 then
        count = 1
    end
    return count * pixel
end

local function Solid(parent, layer, sublevel)
    local texture = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
    texture:SetTexture(WHITE)
    if texture.SetSnapToPixelGrid then
        texture:SetSnapToPixelGrid(false)
        texture:SetTexelSnappingBias(0)
    end
    return texture
end
Style.Solid = Solid

-- Adds a backdrop and a four-edge border to a frame. The border sits inside the frame's edge.
-- Returns the panel table (frame.fclPanel): { bg, edges = { top, bottom, left, right } }.
function Style.CreatePanel(frame, borderLayer)
    if frame.fclPanel then
        return frame.fclPanel
    end
    local panel = { edges = {} }
    panel.bg = Solid(frame, "BACKGROUND", -8)
    panel.bg:SetAllPoints(frame)
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
        panel.edges[side] = Solid(frame, borderLayer or "OVERLAY", 6)
    end
    local e = panel.edges
    e.top:SetPoint("TOPLEFT")
    e.top:SetPoint("TOPRIGHT")
    e.bottom:SetPoint("BOTTOMLEFT")
    e.bottom:SetPoint("BOTTOMRIGHT")
    e.left:SetPoint("TOPLEFT")
    e.left:SetPoint("BOTTOMLEFT")
    e.right:SetPoint("TOPRIGHT")
    e.right:SetPoint("BOTTOMRIGHT")
    frame.fclPanel = panel
    return panel
end

-- Applies the profile's border and backdrop to a panel. Returns the border thickness in frame
-- units (0 when borders are off), which callers use to inset their content. `size` and `color`
-- override the profile's border (the cooldown icons can have their own).
function Style.ApplyPanel(frame, backdropAlphaScale, size, color)
    local panel = frame.fclPanel or Style.CreatePanel(frame)
    local style = ns.db.style
    size = size or style.borderSize or 0
    local thickness = size > 0 and (Style.Pixel(frame) * size) or 0
    local bc = color or style.borderColor
    for side, edge in pairs(panel.edges) do
        if thickness > 0 then
            edge:SetVertexColor(bc[1], bc[2], bc[3], bc[4] or 1)
            if side == "top" or side == "bottom" then
                edge:SetHeight(thickness)
            else
                edge:SetWidth(thickness)
            end
            edge:Show()
        else
            edge:Hide()
        end
    end
    local bg = style.backdropColor
    panel.bg:SetVertexColor(bg[1], bg[2], bg[3], (bg[4] or 1) * (backdropAlphaScale or 1))
    return thickness
end

-- Insets a region inside its panel by the border thickness.
function Style.Inset(region, frame, thickness)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", frame, "TOPLEFT", thickness, -thickness)
    region:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -thickness, thickness)
end

-- Font for numbers (the player's choice) or, with `text` true, for words in the client language.
function Style.SetFont(fontString, size, text)
    local style = ns.db.style
    local path = text and ns.Media.TextFont() or ns.Media.Font(style.font)
    local flags = style.fontOutline or ""
    local ok = pcall(fontString.SetFont, fontString, path, size, flags)
    if not ok or not fontString:GetFont() then
        fontString:SetFont(ns.Media.TextFont(), size, flags)
    end
    if flags == "" then
        fontString:SetShadowColor(0, 0, 0, 1)
        fontString:SetShadowOffset(1, -1)
    else
        fontString:SetShadowColor(0, 0, 0, 0)
        fontString:SetShadowOffset(0, 0)
    end
    local c = ns.db.colors.text
    fontString:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end

function Style.Color(color, alphaScale)
    return color[1], color[2], color[3], (color[4] or 1) * (alphaScale or 1)
end

-- Crops the border baked into spell icons.
function Style.CropIcon(texture)
    local zoom = ns.db.style.iconZoom or 0
    texture:SetTexCoord(zoom, 1 - zoom, zoom, 1 - zoom)
end

-- A soft drop shadow behind a panel (style.shadow). Created on demand.
function Style.ApplyShadow(frame)
    local on = ns.db.style.shadow
    if not on then
        if frame.fclShadow then
            frame.fclShadow:Hide()
        end
        return
    end
    if not frame.fclShadow then
        local shadow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        shadow:SetTexture(ns.Media.GLOW)
        shadow:SetVertexColor(0, 0, 0, 0.6)
        if shadow.SetTextureSliceMargins then
            shadow:SetTextureSliceMargins(24, 24, 24, 24)
            if shadow.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
                shadow:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
            end
        end
        frame.fclShadow = shadow
    end
    local pad = 6
    frame.fclShadow:ClearAllPoints()
    frame.fclShadow:SetPoint("TOPLEFT", frame, "TOPLEFT", -pad, pad)
    frame.fclShadow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", pad, -pad)
    frame.fclShadow:Show()
end

-- A glow box around a frame (used by the Clearcasting alert): a nine-sliced soft border texture.
function Style.CreateGlow(parent, pad)
    local glow = parent:CreateTexture(nil, "OVERLAY", nil, 7)
    glow:SetTexture(ns.Media.GLOW)
    glow:SetBlendMode("ADD")
    if glow.SetTextureSliceMargins then
        glow:SetTextureSliceMargins(24, 24, 24, 24)
        if glow.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
            glow:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
        end
    end
    pad = pad or 8
    glow:SetPoint("TOPLEFT", parent, "TOPLEFT", -pad, pad)
    glow:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", pad, -pad)
    glow:Hide()
    return glow
end

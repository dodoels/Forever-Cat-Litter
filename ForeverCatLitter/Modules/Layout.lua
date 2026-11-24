-- Layout: stacks the blocks around the main bar in the order the profile gives (db.hud.order,
-- top to bottom). The main bar is the fixed point: blocks listed before it grow upward from its
-- top, blocks after it grow downward from its bottom, and a block with height 0 (disabled, or a
-- cooldown row with nothing in it) takes no room.
--
-- Nothing in the bar group depends on the form: the combo row and the secondary row report the
-- same height in every form, and the top cooldown row is always one line. So a shapeshift never
-- moves the bars, the badges or the rows; only the icons inside the rows change.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Layout = ns.NewModule("Layout")

local BAR_BLOCKS = { combo = true, primary = true, secondary = true, health = true, swing = true }
local KNOWN = { "cdTop", "combo", "primary", "secondary", "health", "swing", "cdBottom" }

-- The saved order, repaired: unknown keys dropped, missing ones appended in their default place.
local function Order()
    local saved = ns.db.hud.order
    local order, seen = {}, {}
    for _, key in ipairs(saved) do
        if ns.blocks[key] and not seen[key] then
            seen[key] = true
            order[#order + 1] = key
        end
    end
    -- A block added in a later version goes right after the block it follows by default, so a
    -- saved or preset order without it still gets it in a sensible place.
    for index, key in ipairs(KNOWN) do
        if ns.blocks[key] and not seen[key] then
            local at = #order + 1
            for back = index - 1, 1, -1 do
                local previous = KNOWN[back]
                for position, value in ipairs(order) do
                    if value == previous then
                        at = position + 1
                        break
                    end
                end
                if at <= #order then
                    break
                end
            end
            table.insert(order, at, key)
            seen[key] = true
        end
    end
    return order
end
Layout.Order = Order

-- The cooldown rows can be moved off their place (player request, 2026-11-24). Their room in the
-- stack stays, so nothing else moves, on a shapeshift either.
local MOVABLE = { cdTop = true, cdBottom = true }

local function Place(key, frame, point, offset)
    local x, y = 0, 0
    local cfg = MOVABLE[key] and ns.db[key]
    if type(cfg) == "table" then
        x, y = tonumber(cfg.x) or 0, tonumber(cfg.y) or 0
    end
    frame:ClearAllPoints()
    frame:SetPoint(point, ns.hud, "CENTER", x, offset + y)
end

local function Apply()
    if not ns.ready or not ns.isDruid then
        return
    end
    local hud = ns.hud
    local gap = ns.db.hud.gap
    local order = Order()
    local primaryIndex
    for index, key in ipairs(order) do
        if key == "primary" then
            primaryIndex = index
        end
    end
    if not primaryIndex then
        return
    end
    local primaryHeight = ns.blocks.primary.Height()
    local primaryFrame = ns.blocks.primary.frame
    primaryFrame:ClearAllPoints()
    primaryFrame:SetPoint("CENTER", hud, "CENTER", 0, 0)

    -- Offsets are from the HUD's centre. With the main bar off, both stacks start at the centre.
    local top = primaryHeight / 2
    local bottom = -primaryHeight / 2
    local barTop, barBottom = top, bottom
    local contiguousUp, contiguousDown = true, true

    for index = primaryIndex - 1, 1, -1 do
        local key = order[index]
        local block = ns.blocks[key]
        local height = block.Height()
        if height > 0 then
            local spacing = gap
            Place(key, block.frame, "BOTTOM", top + spacing)
            top = top + spacing + height
            if BAR_BLOCKS[key] and contiguousUp then
                barTop = top
            else
                contiguousUp = false
            end
        end
    end
    for index = primaryIndex + 1, #order do
        local key = order[index]
        local block = ns.blocks[key]
        local height = block.Height()
        if height > 0 then
            Place(key, block.frame, "TOP", bottom - gap)
            bottom = bottom - gap - height
            if BAR_BLOCKS[key] and contiguousDown then
                barBottom = bottom
            else
                contiguousDown = false
            end
        end
    end

    Layout.top, Layout.bottom = top, bottom
    Layout.barTop, Layout.barBottom = barTop, barBottom
    ns.modules.ShiftCounter:Place(barTop, barBottom)
    ns.modules.Clearcasting:Place(barTop, barBottom)
    ns.Fire("LAYOUT_APPLIED")
end
Layout.Apply = Apply

local queued = false
local function Queue()
    if queued then
        return
    end
    queued = true
    C_Timer.After(0, function()
        queued = false
        Apply()
    end)
end

function Layout:Refresh()
    Apply()
end

function Layout:OnEnable()
    -- Registered last (file order), so every module has already updated what it shows.
    ns.Listen("FORM_CHANGED", Apply)
    ns.Listen("LAYOUT_DIRTY", Queue)
end

-- Moves a block one step up or down in the order (options page).
function Layout.Move(key, direction)
    local order = Order()
    for index, value in ipairs(order) do
        if value == key then
            local other = index + direction
            if other >= 1 and other <= #order then
                order[index], order[other] = order[other], order[index]
                ns.db.hud.order = order
                ns.MarkEdited("layout")
                ns.RefreshAll()
            end
            return
        end
    end
end

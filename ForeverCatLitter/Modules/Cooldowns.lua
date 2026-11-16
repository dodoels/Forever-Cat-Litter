-- Cooldown rows: icons above (cdTop) and below (cdBottom) the bars. They replace Blizzard's
-- Cooldown Manager display while keeping its settings as the source of what to show.
--
-- Sources per row (db.cdTop.source / db.cdBottom.source):
--   native  the game's Cooldown Manager: Essential -> top, Utility -> bottom (NativeCDM.lua),
--           minus `hidden`, plus `extra`
--   custom  the row's own `list` (spell IDs, "slot:13", "item:1234")
--   auto    native when it can be read, otherwise the built-in druid catalogue (Spells.lua)
--
-- Combat rules: cooldown timings are secret, so they reach the Cooldown widget as duration
-- objects (C_Spell.GetSpellCooldownDuration -> SetCooldownFromDurationObject) and Blizzard draws
-- the swipe and numbers. isActive / isOnGCD stay plain booleans, so "on a real cooldown" is
-- `isActive and isOnGCD ~= true` and may drive desaturation and alpha from Lua. Item cooldowns
-- are plain numbers.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local CD = ns.NewModule("Cooldowns")
local Style = ns.Style
local S = ns.Spells

-- The top row is always a single line growing both ways from the centre, so it never changes
-- height; the bottom row may wrap (it grows away from the bars, so nothing above it moves).
local ROWS = {
    cdTop = { native = "essential", catalogue = "top", up = true, single = true },
    cdBottom = { native = "utility", catalogue = "bottom", up = false },
}

local rows = {} -- rowKey -> { holder, icons = {}, entries = {}, lines = 0 }

---------------------------------------------------------------------------------------------------
-- Entry lists
---------------------------------------------------------------------------------------------------
local function FormMatches(forms, kind)
    if forms == nil or forms == "any" then
        return true
    end
    if forms == "feral" then
        return kind == "cat" or kind == "bear"
    end
    if forms == "caster" then
        return kind == "caster" or kind == "moonkin" or kind == "travel"
    end
    return forms == kind
end

local function CatalogueList(which, preview)
    local list = {}
    for _, entry in ipairs(S.COOLDOWNS) do
        if entry.row == which then
            local known = S.Known(entry.id)
            if known then
                list[#list + 1] = known
            elseif preview and #list < 6 and S.Icon(entry.id) then
                list[#list + 1] = entry.id
            end
        end
    end
    return list
end

-- Which source a row is really using right now: "native", "custom" or "catalogue".
function CD.ActiveSource(rowKey)
    local cfg = ns.db[rowKey]
    local source = cfg.source
    if source == "custom" then
        return "custom"
    end
    local native = ns.modules.NativeCDM.Spells(ROWS[rowKey].native)
    if native and #native > 0 then
        return "native", native
    end
    if source == "native" then
        return "native", {}
    end
    return "catalogue"
end

local function BuildEntries(rowKey)
    local cfg = ns.db[rowKey]
    local preview = ns.Forms.IsPreview()
    local raw = {}
    local source, native = CD.ActiveSource(rowKey)
    if source == "native" then
        for _, spellID in ipairs(native) do
            if not cfg.hidden[spellID] and not cfg.hidden[tostring(spellID)] then
                raw[#raw + 1] = spellID
            end
        end
        for _, entry in ipairs(cfg.extra) do
            raw[#raw + 1] = entry
        end
        if #raw == 0 and preview then
            raw = CatalogueList(ROWS[rowKey].catalogue, true)
        end
    elseif source == "custom" then
        for _, entry in ipairs(cfg.list) do
            raw[#raw + 1] = entry
        end
    else
        raw = CatalogueList(ROWS[rowKey].catalogue, preview)
    end

    local kind = ns.Forms.kind
    local entries, seen = {}, {}
    for _, value in ipairs(raw) do
        local entry
        if type(value) == "number" then
            local spellID = value
            if source ~= "native" then
                spellID = S.Known(value) or (preview and value) or nil
            end
            if spellID then
                -- Castable in this form? From the game data (Core/Stances.lua), for any druid
                -- spell; items, racials and unknown spells count as usable everywhere.
                local offForm = cfg.offForm ~= "show" and not S.UsableInForm(spellID, kind)
                if not (offForm and cfg.offForm == "hide") then
                    entry = { kind = "spell", id = spellID, offForm = offForm and cfg.offForm == "dim" }
                end
            end
        elseif type(value) == "string" then
            -- Parenthesised: a failed match must reach tonumber as one nil, not as no argument.
            local slot = tonumber((value:match("^slot:(%d+)$")))
            local item = tonumber((value:match("^item:(%d+)$")))
            if slot then
                entry = { kind = "slot", id = slot }
            elseif item then
                entry = { kind = "item", id = item }
            end
        end
        if entry then
            local key = entry.kind .. entry.id
            if not seen[key] then
                seen[key] = true
                entries[#entries + 1] = entry
            end
        end
    end
    return entries
end

---------------------------------------------------------------------------------------------------
-- Icons
---------------------------------------------------------------------------------------------------
local function CreateIcon(holder)
    local icon = CreateFrame("Frame", nil, holder)
    Style.CreatePanel(icon)
    -- Shaped icons (rounded, circle): a plate in the border colour behind, the icon masked to the
    -- same shape and inset by the border width on top of it.
    icon.plate = icon:CreateTexture(nil, "BACKGROUND", nil, -7)
    icon.plate:SetAllPoints(icon)
    icon.plate:Hide()
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.shade = icon:CreateTexture(nil, "ARTWORK", nil, 2)
    icon.gloss = icon:CreateTexture(nil, "ARTWORK", nil, 3)
    icon.gloss:SetBlendMode("ADD")
    icon.mask = icon:CreateMaskTexture()
    icon.masked = false
    icon.cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
    icon.cooldown:SetDrawEdge(false)
    icon.onCooldown = nil
    return icon
end

local MASKED = { "texture", "shade", "gloss" }

-- Shape, border and overlay of one icon (db.icons). Returns nothing; lays out the regions.
local function StyleIcon(icon)
    local cfg = ns.db.icons
    local style = ns.db.style
    local shape = ns.Media.IconShape(cfg.shape)
    local size = cfg.ownBorder and cfg.borderSize or style.borderSize or 0
    local color = cfg.ownBorder and cfg.borderColor or style.borderColor
    local inset
    if shape.mask then
        Style.ApplyPanel(icon, nil, 0)
        icon.fclPanel.bg:Hide()
        inset = size > 0 and Style.Pixel(icon) * size or 0
        icon.plate:SetTexture(shape.mask)
        icon.plate:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
        icon.plate:SetShown(inset > 0)
    else
        icon.fclPanel.bg:Show()
        inset = Style.ApplyPanel(icon, nil, size, color)
        icon.plate:Hide()
    end
    Style.Inset(icon.texture, icon, inset)
    Style.Inset(icon.shade, icon, inset)
    Style.Inset(icon.gloss, icon, inset)
    Style.Inset(icon.cooldown, icon, inset)

    -- The mask follows the icon's inner area.
    if icon.masked then
        for _, key in ipairs(MASKED) do
            icon[key]:RemoveMaskTexture(icon.mask)
        end
        icon.masked = false
    end
    if shape.mask then
        icon.mask:SetTexture(shape.mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        Style.Inset(icon.mask, icon, inset)
        for _, key in ipairs(MASKED) do
            icon[key]:AddMaskTexture(icon.mask)
        end
        icon.masked = true
    end

    local overlay = cfg.overlay or "none"
    icon.shade:SetTexture(ns.Media.TEXTURES .. "icon_shade")
    icon.gloss:SetTexture(ns.Media.TEXTURES .. "icon_gloss")
    icon.shade:SetShown(overlay == "shade" or overlay == "both")
    icon.gloss:SetShown(overlay == "gloss" or overlay == "both")

    local cooldown = icon.cooldown
    if cooldown.SetSwipeTexture then
        pcall(cooldown.SetSwipeTexture, cooldown, shape.mask or ns.Media.WHITE)
    end
    if cooldown.SetUseCircularEdge then
        pcall(cooldown.SetUseCircularEdge, cooldown, shape.circular and true or false)
    end
    if cooldown.SetSwipeColor then
        cooldown:SetSwipeColor(0, 0, 0, cfg.swipeAlpha or 0.7)
    end
end
CD.StyleIcon = StyleIcon

local function EntryTexture(entry)
    if entry.kind == "spell" then
        return S.Icon(entry.id)
    elseif entry.kind == "slot" then
        return GetInventoryItemTexture and GetInventoryItemTexture("player", entry.id)
    elseif entry.kind == "item" then
        if C_Item and C_Item.GetItemIconByID then
            return C_Item.GetItemIconByID(entry.id)
        end
    end
    return nil
end

local UNUSABLE = { 0.4, 0.4, 0.4 }
local NO_POWER = { 0.5, 0.5, 1 }

-- Is the spell on a real cooldown (not just the global cooldown)? Plain boolean, or nil.
local function SpellOnCooldown(spellID)
    if not (C_Spell and C_Spell.GetSpellCooldown) then
        return nil
    end
    local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
    if not ok or type(info) ~= "table" or ns.IsSecret(info) then
        return nil
    end
    local enabled, active, onGCD = info.isEnabled, info.isActive, info.isOnGCD
    if not ns.IsSecret(enabled) and enabled == false then
        return true
    end
    if ns.IsSecret(active) or ns.IsSecret(onGCD) then
        return nil
    end
    if active == nil then
        -- Older shape: plain start/duration only.
        local duration = ns.PlainNumber(info.duration)
        if duration then
            return duration > 1.5
        end
        return nil
    end
    return active and onGCD ~= true or false
end
CD.SpellOnCooldown = SpellOnCooldown

local function UpdateSpell(icon, entry, cfg)
    local spellID = entry.id
    local onCooldown = SpellOnCooldown(spellID)
    if onCooldown == nil then
        onCooldown = icon.onCooldown or false
    end
    icon.onCooldown = onCooldown
    local cooldown = icon.cooldown
    if onCooldown then
        local shown = false
        if C_Spell.GetSpellCooldownDuration and cooldown.SetCooldownFromDurationObject then
            local ok, duration = pcall(C_Spell.GetSpellCooldownDuration, spellID, true)
            if ok and duration then
                shown = pcall(cooldown.SetCooldownFromDurationObject, cooldown, duration, true)
            end
        end
        if not shown then
            local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
            local start = ok and type(info) == "table" and ns.PlainNumber(info.startTime)
            local duration = ok and type(info) == "table" and ns.PlainNumber(info.duration)
            if start and duration then
                cooldown:SetCooldown(start, duration)
            end
        end
    else
        cooldown:Clear()
    end

    local r, g, b = 1, 1, 1
    if not onCooldown and cfg.dimUnusable and C_Spell.IsSpellUsable then
        local ok, usable, noPower = pcall(C_Spell.IsSpellUsable, spellID)
        if ok and not ns.IsSecret(usable) and not ns.IsSecret(noPower) then
            if noPower then
                r, g, b = NO_POWER[1], NO_POWER[2], NO_POWER[3]
            elseif not usable then
                r, g, b = UNUSABLE[1], UNUSABLE[2], UNUSABLE[3]
            end
        end
    end
    icon.texture:SetVertexColor(r, g, b)
    return onCooldown
end

local function UpdateItem(icon, entry)
    local start, duration, enable
    if entry.kind == "slot" then
        if GetInventoryItemCooldown then
            start, duration, enable = GetInventoryItemCooldown("player", entry.id)
        end
    elseif C_Container and C_Container.GetItemCooldown then
        start, duration, enable = C_Container.GetItemCooldown(entry.id)
    end
    start, duration = ns.PlainNumber(start), ns.PlainNumber(duration)
    -- Items share a ~1.5 s lockout on use; only longer durations are real cooldowns.
    local onCooldown = start ~= nil and duration ~= nil and duration > 1.5 and enable ~= 0
    if onCooldown then
        icon.cooldown:SetCooldown(start, duration)
    else
        icon.cooldown:Clear()
    end
    icon.texture:SetVertexColor(1, 1, 1)
    icon.onCooldown = onCooldown
    return onCooldown
end

local function UpdateIcon(icon, entry, cfg)
    local onCooldown
    if ns.Forms.IsPreview() then
        onCooldown = icon.sampleCooldown and true or false
        icon.texture:SetVertexColor(1, 1, 1)
    elseif entry.kind == "spell" then
        onCooldown = UpdateSpell(icon, entry, cfg)
    else
        onCooldown = UpdateItem(icon, entry)
    end
    icon.texture:SetDesaturated(onCooldown and cfg.desaturate or false)
    local alpha
    if onCooldown then
        alpha = cfg.cooldownAlpha
    elseif cfg.hideReady then
        alpha = 0
    else
        alpha = cfg.readyAlpha
    end
    if entry.offForm then
        alpha = alpha * 0.35
    end
    icon:SetAlpha(alpha)
end

local function UpdateRow(rowKey)
    local row = rows[rowKey]
    if not row or not row.holder:IsShown() then
        return
    end
    local cfg = ns.db[rowKey]
    for index, entry in ipairs(row.entries) do
        local icon = row.icons[index]
        if icon then
            UpdateIcon(icon, entry, cfg)
        end
    end
end

local function UpdateAll()
    UpdateRow("cdTop")
    UpdateRow("cdBottom")
end
CD.UpdateAll = UpdateAll

---------------------------------------------------------------------------------------------------
-- Building and laying out a row
---------------------------------------------------------------------------------------------------
local function RowHeight(rowKey)
    local row = rows[rowKey]
    local cfg = ns.db[rowKey]
    if not (cfg.enabled and row and row.lines > 0) then
        return 0
    end
    return row.lines * cfg.size + (row.lines - 1) * cfg.gap
end

local function BuildRow(rowKey)
    local row = rows[rowKey]
    local cfg = ns.db[rowKey]
    local holder = row.holder
    local entries = cfg.enabled and BuildEntries(rowKey) or {}
    row.entries = entries

    local count = #entries
    local perRow = ROWS[rowKey].single and math.max(1, count) or math.max(1, cfg.perRow)
    local lines = math.ceil(count / perRow)
    row.lines = lines
    local size, gap = cfg.size, cfg.gap
    local width = ns.db.hud.width
    holder:SetSize(width, math.max(1, RowHeight(rowKey)))
    holder:SetShown(count > 0)

    local preview = ns.Forms.IsPreview()
    for index = 1, count do
        local icon = row.icons[index] or CreateIcon(holder)
        row.icons[index] = icon
        local entry = entries[index]
        local line = math.floor((index - 1) / perRow) -- 0 = nearest the bars
        local column = (index - 1) % perRow
        local inLine = math.min(perRow, count - line * perRow)
        local lineWidth = inLine * size + (inLine - 1) * gap
        local startX
        if cfg.align == "LEFT" then
            startX = 0
        elseif cfg.align == "RIGHT" then
            startX = width - lineWidth
        else
            startX = (width - lineWidth) / 2
        end
        local x = startX + column * (size + gap)
        icon:ClearAllPoints()
        icon:SetSize(size, size)
        if ROWS[rowKey].up then
            icon:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", x, line * (size + gap))
        else
            icon:SetPoint("TOPLEFT", holder, "TOPLEFT", x, -line * (size + gap))
        end
        StyleIcon(icon)
        Style.ApplyShadow(icon)
        icon.texture:SetTexture(EntryTexture(entry) or "Interface\\Icons\\INV_Misc_QuestionMark")
        Style.CropIcon(icon.texture)
        if icon.cooldown.SetHideCountdownNumbers then
            icon.cooldown:SetHideCountdownNumbers(not cfg.showNumbers)
        end
        if icon.cooldown.SetDrawSwipe then
            icon.cooldown:SetDrawSwipe(cfg.showSwipe)
        end
        icon.onCooldown = nil
        -- Preview: every third icon shows a sample cooldown.
        icon.sampleCooldown = preview and (index % 3 == 2)
        if icon.sampleCooldown then
            icon.cooldown:SetCooldown(GetTime() - 4, 20)
        elseif preview then
            icon.cooldown:Clear()
        end
        icon:Show()
    end
    for index = count + 1, #row.icons do
        row.icons[index]:Hide()
    end
    UpdateRow(rowKey)
end

local function BuildAll()
    BuildRow("cdTop")
    BuildRow("cdBottom")
    ns.Fire("ROWS_BUILT")
end

-- The icon showing a spell with this name (any rank), top row first; nil if it isn't in a row.
function CD.FindIcon(name)
    if not name then
        return nil
    end
    for _, rowKey in ipairs({ "cdTop", "cdBottom" }) do
        local row = rows[rowKey]
        if row.holder:IsShown() then
            for index, entry in ipairs(row.entries) do
                if entry.kind == "spell" and S.Name(entry.id) == name then
                    return row.icons[index], entry.id
                end
            end
        end
    end
    return nil
end

-- Queued work uses two functions created once: nothing is allocated per event.
local rebuildQueued, updateQueued = false, false

local function RunRebuild()
    rebuildQueued = false
    if not ns.ready then
        return
    end
    local top, bottom = RowHeight("cdTop"), RowHeight("cdBottom")
    BuildAll()
    if top ~= RowHeight("cdTop") or bottom ~= RowHeight("cdBottom") then
        ns.Fire("LAYOUT_DIRTY")
    end
end

local function QueueRebuild()
    if rebuildQueued then
        return
    end
    rebuildQueued = true
    C_Timer.After(0, RunRebuild)
end
CD.QueueRebuild = QueueRebuild

local function RunUpdate()
    updateQueued = false
    UpdateAll()
end

-- SPELL_UPDATE_COOLDOWN fires 10-17 times a second in combat: mark dirty, update once a frame.
local function QueueUpdate()
    if updateQueued then
        return
    end
    updateQueued = true
    C_Timer.After(0, RunUpdate)
end

function CD:Refresh()
    BuildAll()
end

for rowKey in pairs(ROWS) do
    local holder = CreateFrame("Frame", nil, ns.hud)
    holder:SetSize(240, 1)
    holder:Hide()
    rows[rowKey] = { holder = holder, icons = {}, entries = {}, lines = 0 }
end
CD.rows = rows

function CD:OnEnable()
    for rowKey, row in pairs(rows) do
        ns.RegisterBlock(rowKey, row.holder, function()
            return RowHeight(rowKey)
        end)
    end
    for _, event in ipairs({
        "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "SPELL_UPDATE_CHARGES", "BAG_UPDATE_COOLDOWN",
        "ACTIONBAR_UPDATE_COOLDOWN", "PLAYER_ENTERING_WORLD",
    }) do
        ns.On(event, QueueUpdate)
    end
    ns.On("SPELLS_CHANGED", QueueRebuild)
    ns.On("PLAYER_EQUIPMENT_CHANGED", QueueRebuild)
    ns.Listen("CDM_CHANGED", QueueRebuild)
    -- Rebuilt at once on a form change (not next frame), so the layout pass that follows in the
    -- same event already sees the new rows and nothing is drawn in a stale place for a frame.
    ns.Listen("FORM_CHANGED", BuildAll)
end

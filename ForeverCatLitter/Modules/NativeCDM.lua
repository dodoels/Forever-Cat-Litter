-- Bridge to Blizzard's Cooldown Manager (the CooldownViewer frames).
--
-- Reads which spells the player tracks there (Essential -> our top row, Utility -> our bottom
-- row), so the game's own Cooldown Manager settings stay the place to choose and order cooldowns,
-- and hides the native viewers our rows replace.
--
-- Taint rules (from EllesmereUI's and Catnip's notes): never Hide/Show/SetParent/move the
-- viewers or write fields on them. SetAlpha(0) and EnableMouse(false), out of combat, are safe.
-- If EllesmereUI's Cooldown Manager is running it re-parents the viewers' icons into its own bars,
-- so then we don't touch the viewers at all.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Native = ns.NewModule("NativeCDM")

local VIEWERS = {
    { name = "EssentialCooldownViewer", key = "hideEssential", category = "Essential" },
    { name = "UtilityCooldownViewer", key = "hideUtility", category = "Utility" },
    { name = "BuffIconCooldownViewer", key = "hideBuffIcon", category = "TrackedBuff" },
    { name = "BuffBarCooldownViewer", key = "hideBuffBar", category = "TrackedBar" },
}

local faded = {} -- [viewerName] = true while we hold its alpha at 0
local settingsOpen = false

function Native.Available()
    if not (C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCategorySet
            and C_CooldownViewer.GetCooldownViewerCooldownInfo and Enum.CooldownViewerCategory) then
        return false
    end
    if C_CooldownViewer.IsCooldownViewerAvailable then
        local ok, available = pcall(C_CooldownViewer.IsCooldownViewerAvailable)
        if ok and not ns.IsSecret(available) and available == false then
            return false
        end
    end
    return true
end

-- EllesmereUI's Cooldown Manager owns the native viewers when it is loaded.
function Native.EllesmereOwnsViewers()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "EllesmereUICooldownManager")
        if ok and loaded then
            return true
        end
    end
    return false
end

local function CooldownIDs(which)
    local viewerName = which == "essential" and "EssentialCooldownViewer" or "UtilityCooldownViewer"
    local viewer = _G[viewerName]
    -- The viewer's own list follows the order and category the player set in the game's settings.
    if viewer and viewer.GetCooldownIDs then
        local ok, ids = pcall(viewer.GetCooldownIDs, viewer)
        if ok and type(ids) == "table" and not ns.IsSecret(ids) and #ids > 0 then
            return ids
        end
    end
    local category = Enum.CooldownViewerCategory[which == "essential" and "Essential" or "Utility"]
    if category == nil then
        return nil
    end
    local ok, ids = pcall(C_CooldownViewer.GetCooldownViewerCategorySet, category, false)
    if ok and type(ids) == "table" and not ns.IsSecret(ids) then
        return ids
    end
    return nil
end

-- Spell IDs the native Cooldown Manager shows in a category ("essential" or "utility"), in its
-- order. nil when it can't be read (callers fall back to the built-in catalogue).
function Native.Spells(which)
    if not Native.Available() then
        return nil
    end
    local ids = CooldownIDs(which)
    if not ids then
        return nil
    end
    local spells, seen = {}, {}
    for _, cooldownID in ipairs(ids) do
        if not ns.IsSecret(cooldownID) then
            local ok, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, cooldownID)
            if ok and type(info) == "table" and not ns.IsSecret(info) then
                local spellID = ns.PlainNumber(info.overrideSpellID) or ns.PlainNumber(info.spellID)
                local known = info.isKnown
                if ns.IsSecret(known) then
                    known = true
                end
                if spellID and spellID > 0 and known ~= false and not seen[spellID] then
                    seen[spellID] = true
                    spells[#spells + 1] = spellID
                end
            end
        end
    end
    return spells
end

---------------------------------------------------------------------------------------------------
-- Hiding the native viewers
---------------------------------------------------------------------------------------------------
local function ApplyHiding()
    if not ns.ready or ns.InCombat() then
        return -- retried on PLAYER_REGEN_ENABLED
    end
    local owned = Native.EllesmereOwnsViewers()
    local active = ns.isDruid and ns.db.enabled and not owned and not settingsOpen
    for _, entry in ipairs(VIEWERS) do
        local viewer = _G[entry.name]
        if viewer and viewer.SetAlpha then
            local hide = active and ns.db.blizzard[entry.key]
            if hide then
                faded[entry.name] = true
                pcall(viewer.SetAlpha, viewer, 0)
                if viewer.EnableMouse then
                    pcall(viewer.EnableMouse, viewer, false)
                end
            elseif faded[entry.name] then
                faded[entry.name] = nil
                pcall(viewer.SetAlpha, viewer, 1)
                if viewer.EnableMouse then
                    pcall(viewer.EnableMouse, viewer, true)
                end
            end
        end
    end
end
Native.ApplyHiding = ApplyHiding

function Native:Refresh()
    ApplyHiding()
end

local changeQueued = false
local function Changed()
    if changeQueued then
        return
    end
    changeQueued = true
    C_Timer.After(0.2, function()
        changeQueued = false
        ApplyHiding()
        ns.Fire("CDM_CHANGED")
    end)
end

function Native:OnEnable()
    ns.On("PLAYER_ENTERING_WORLD", Changed)
    ns.On("PLAYER_REGEN_ENABLED", ApplyHiding)
    ns.On("COOLDOWN_VIEWER_DATA_LOADED", Changed)
    ns.On("COOLDOWN_VIEWER_TABLE_HOTFIXED", Changed)
    ns.On("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", Changed)
    -- While the game's Cooldown Manager settings are open the player needs to see the viewers.
    if EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "CooldownViewerSettings.OnShow", function()
            settingsOpen = true
            ApplyHiding()
        end, Native)
        pcall(EventRegistry.RegisterCallback, EventRegistry, "CooldownViewerSettings.OnHide", function()
            settingsOpen = false
            Changed()
        end, Native)
    end
end

-- Bridge to Blizzard's Cooldown Manager (the CooldownViewer frames).
--
-- Reads which spells the player tracks there (Essential -> our top row, Utility -> our bottom
-- row), so the game's own Cooldown Manager settings stay the place to choose and order cooldowns.
--
-- Read only. The addon does not hide or touch the game's bars: fading them from addon code did not
-- work in the Forever client (owner's test, 2026-11-17). The player turns the game's own display
-- off in the game's settings; the tracked list stays readable with the display off (same test).
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Native = ns.NewModule("NativeCDM")

function Native.Available()
    if not (C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCategorySet
            and C_CooldownViewer.GetCooldownViewerCooldownInfo and Enum.CooldownViewerCategory) then
        return false
    end
    return true
end

local VIEWER = { essential = "EssentialCooldownViewer", utility = "UtilityCooldownViewer" }
local CATEGORY = { essential = "Essential", utility = "Utility" }

local function CooldownIDs(which)
    local viewer = _G[VIEWER[which]]
    -- The viewer's own list follows the order and category the player set in the game's settings.
    if viewer and viewer.GetCooldownIDs then
        local ok, ids = pcall(viewer.GetCooldownIDs, viewer)
        if ok and type(ids) == "table" and not ns.IsSecret(ids) and #ids > 0 then
            return ids
        end
    end
    local category = Enum.CooldownViewerCategory[CATEGORY[which]]
    if category == nil then
        return nil
    end
    local ok, ids = pcall(C_CooldownViewer.GetCooldownViewerCategorySet, category, false)
    if ok and type(ids) == "table" and not ns.IsSecret(ids) then
        return ids
    end
    return nil
end

-- Spell IDs the native Cooldown Manager tracks in a category ("essential" or "utility"), in its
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
    for index = 1, #ids do
        local cooldownID = ids[index]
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

-- Is the game's own Cooldown Manager display switched on? nil if it can't be told.
function Native.DisplayEnabled()
    if C_CVar and C_CVar.GetCVarBool then
        local ok, enabled = pcall(C_CVar.GetCVarBool, "cooldownViewerEnabled")
        if ok and not ns.IsSecret(enabled) and enabled ~= nil then
            return enabled and true or false
        end
    end
    return nil
end

local changeQueued = false
local function RunChanged()
    changeQueued = false
    ns.Fire("CDM_CHANGED")
end
local function Changed()
    if changeQueued then
        return
    end
    changeQueued = true
    C_Timer.After(0.2, RunChanged)
end

function Native:OnEnable()
    ns.On("PLAYER_ENTERING_WORLD", Changed)
    ns.On("COOLDOWN_VIEWER_DATA_LOADED", Changed)
    ns.On("COOLDOWN_VIEWER_TABLE_HOTFIXED", Changed)
    ns.On("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", Changed)
    -- The player may have re-ordered things in the game's Cooldown Manager settings.
    if EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "CooldownViewerSettings.OnHide", Changed, Native)
    end
end

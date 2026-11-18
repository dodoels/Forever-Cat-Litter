-- EllesmereUI integration. Everything here is optional and guarded: without EllesmereUI the
-- addon is fully standalone. Only EllesmereUI's documented surfaces are used (PLUGINS_API.md,
-- the unlock-mode registration and GetAccentColor); nothing of theirs is hooked or replaced, and
-- no `_`-prefixed field is read.
--
--   accent  the options window and the mover take EllesmereUI's accent colour
--   plugin  a "Miao Litter" section in EllesmereUI's options with the main switches
--   unlock  the HUD is a movable element in EllesmereUI's unlock mode
--   CDM     if EllesmereUI's Cooldown Manager is loaded it owns Blizzard's viewers; NativeCDM.lua
--           then leaves them alone (see Native.EllesmereOwnsViewers)
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Integration = ns.NewModule("EllesmereUI")
local E = {}
ns.Ellesmere = E

-- EllesmereUI parts that do what Miao Litter does; both pages offer to switch them off for this
-- character (ns.SetAddonHere, Options/Onboarding.lua).
E.PARTS = {
    { addon = "EllesmereUICooldownManager", label = function() return ns.L["EllesmereUI Cooldown Manager (this character)"] end },
    { addon = "EllesmereUIResourceBars", label = function() return ns.L["EllesmereUI Resource Bars (this character)"] end },
}

local function EUI()
    return rawget(_G, "EllesmereUI")
end

function E.Loaded()
    return type(EUI()) == "table"
end

function E.ModuleLoaded(folder)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, folder)
        return ok and loaded and true or false
    end
    return false
end

-- Accent colour for our own UI: EllesmereUI's when present and wanted, else the profile's.
function ns.AccentColor()
    local eui = EUI()
    if eui and ns.db and ns.db.ellesmere.accent and type(eui.GetAccentColor) == "function" then
        local ok, r, g, b = pcall(eui.GetAccentColor)
        if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" then
            return r, g, b
        end
    end
    local c = ns.db and ns.db.colors.accent or { 1, 0.49, 0.04 }
    return c[1], c[2], c[3]
end

local unlockRegistered = false

-- While registered with EllesmereUI's unlock mode, positions are moved there, not by our handle.
function E.OwnsPosition()
    local eui = EUI()
    if not (unlockRegistered and eui and type(eui.IsUnlockModeActive) == "function") then
        return false
    end
    local ok, active = pcall(eui.IsUnlockModeActive, eui)
    return ok and active and true or false
end

local function RegisterUnlock()
    local eui = EUI()
    if unlockRegistered or not eui or not ns.db.ellesmere.unlock then
        return
    end
    if type(eui.RegisterUnlockElements) ~= "function" or type(eui.MakeUnlockElement) ~= "function" then
        return
    end
    local L = ns.L
    local ok, element = pcall(eui.MakeUnlockElement, {
        key = "ForeverCatLitter_HUD",
        label = L["Miao Litter HUD"],
        group = "Miao Litter",
        order = 1,
        noResize = true,
        getFrame = function()
            return ns.hud
        end,
        getSize = function()
            return ns.hud:GetWidth(), ns.hud:GetHeight()
        end,
        -- EllesmereUI hands over and expects offsets in UIParent units (it scales by the frame's
        -- scale itself when placing a frame); db.hud.x / y are in the HUD's own units, as SetPoint
        -- takes them. Convert both ways, or a scaled HUD lands elsewhere after a save.
        savePos = function(_, point, relPoint, x, y)
            local db = ns.db.hud
            local scale = ns.hud:GetScale() or 1
            if scale <= 0 then
                scale = 1
            end
            db.point = point or "CENTER"
            db.x, db.y = ns.Round((x or 0) / scale), ns.Round((y or 0) / scale)
        end,
        loadPos = function()
            local db = ns.db.hud
            local scale = ns.hud:GetScale() or 1
            return { point = db.point or "CENTER", relPoint = db.point or "CENTER", x = (db.x or 0) * scale, y = (db.y or 0) * scale }
        end,
        clearPos = function()
            local db = ns.db.hud
            db.point, db.x, db.y = "CENTER", ns.DEFAULTS.hud.x, ns.DEFAULTS.hud.y
        end,
        applyPos = function()
            ns.modules.Hud:ApplyPosition()
        end,
    })
    if ok and element then
        local okRegister = pcall(eui.RegisterUnlockElements, eui, { element }, ADDON)
        unlockRegistered = okRegister and true or false
    end
end

local pluginRegistered = false

local function RegisterPlugin()
    local eui = EUI()
    if pluginRegistered or not eui or not ns.db.ellesmere.plugin or type(eui.RegisterPlugin) ~= "function" then
        return
    end
    local L = ns.L
    local function Toggle(W, parent, y, text, get, set)
        local _, height = W:Toggle(parent, text, y, get, function(value)
            set(value)
            ns.RefreshAll()
        end)
        return y - height
    end
    local ok, registered = pcall(eui.RegisterPlugin, "ForeverCatLitter", {
        label = "Miao Litter",
        modules = {
            {
                key = "General",
                title = L["Miao Litter"],
                description = L["Druid HUD: resource bars, combo points, shapeshift counter, cooldowns and cat rotation hints."],
                pages = { L["General"] },
                buildPage = function(_, parent, yOffset)
                    local W = eui.Widgets
                    local y = yOffset
                    if not W then
                        return 0
                    end
                    local prebuild = type(eui.IsSearchPrebuild) == "function" and eui.IsSearchPrebuild()
                    local _, height = W:SectionHeader(parent, L["MODULES"], y)
                    y = y - height
                    local db = ns.db
                    y = Toggle(W, parent, y, L["Enable the HUD"], function() return db.enabled end, function(v) db.enabled = v end)
                    y = Toggle(W, parent, y, L["Combo points"], function() return db.combo.enabled end, function(v) db.combo.enabled = v end)
                    y = Toggle(W, parent, y, L["Shapeshift counter"], function() return db.shift.enabled end, function(v) db.shift.enabled = v end)
                    y = Toggle(W, parent, y, L["Clearcasting alert"], function() return db.omen.enabled end, function(v) db.omen.enabled = v end)
                    y = Toggle(W, parent, y, L["Cat rotation hints"], function() return db.hints.enabled end, function(v) db.hints.enabled = v end)
                    y = Toggle(W, parent, y, L["Cooldowns above the bars"], function() return db.cdTop.enabled end, function(v) db.cdTop.enabled = v end)
                    y = Toggle(W, parent, y, L["Cooldowns below the bars"], function() return db.cdBottom.enabled end, function(v) db.cdBottom.enabled = v end)
                    _, height = W:SectionHeader(parent, L["ELLESMEREUI PARTS (THIS CHARACTER)"], y)
                    y = y - height
                    for _, part in ipairs(E.PARTS) do
                        if ns.AddonOnHere(part.addon) ~= nil then
                            y = Toggle(W, parent, y, part.label(), function()
                                return ns.AddonOnHere(part.addon) == true
                            end, function(v)
                                if not ns.SetAddonHere(part.addon, v) then
                                    ns.Print(L["Could not change it from here. Use the addon list (this character)."])
                                else
                                    ns.Print(L["This character only. Reload to apply."])
                                end
                            end)
                        end
                    end
                    _, height = W:SectionHeader(parent, L["MORE"], y)
                    y = y - height
                    _, height = W:WideButton(parent, L["Open the full Miao Litter settings"], y, function()
                        if not prebuild and ns.OpenOptions then
                            if type(eui.Hide) == "function" then
                                pcall(eui.Hide, eui)
                            end
                            ns.OpenOptions()
                        end
                    end)
                    y = y - height
                    return math.abs(y - yOffset)
                end,
            },
        },
    })
    pluginRegistered = ok and registered and true or false
end

-- What the options page reports about the neighbours.
function E.Status()
    return {
        loaded = E.Loaded(),
        cooldownManager = E.ModuleLoaded("EllesmereUICooldownManager"),
        resourceBars = E.ModuleLoaded("EllesmereUIResourceBars"),
        resourceBarShown = (function()
            local bar = rawget(_G, "ERB_PrimaryBar")
            return bar and bar.IsShown and bar:IsShown() and true or false
        end)(),
        plugin = pluginRegistered,
        unlock = unlockRegistered,
    }
end

function Integration:OnEnable()
    if not E.Loaded() then
        return
    end
    ns.Try("EllesmereUI.unlock", RegisterUnlock)
    ns.Try("EllesmereUI.plugin", RegisterPlugin)
end

function Integration:Refresh()
    if E.Loaded() then
        ns.Try("EllesmereUI.unlock", RegisterUnlock)
        ns.Try("EllesmereUI.plugin", RegisterPlugin)
    end
end

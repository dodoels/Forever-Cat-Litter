-- Slash commands: /fcl and /catlitter.
local ADDON, ns = ...

local function Status()
    local L = ns.L
    local native = ns.modules.NativeCDM
    local eui = ns.Ellesmere.Status()
    ns.Print(string.format("v%s  ·  %s: %s  ·  %s: %s", ns.version, L["profile"], tostring(ns.profileName),
        L["form"], tostring(ns.Forms.real)))
    ns.Print(L["Game's Cooldown Manager readable:"], tostring(native.Available()),
        "·", L["top row source:"], tostring((ns.modules.Cooldowns.ActiveSource("cdTop"))),
        "·", L["bottom row source:"], tostring((ns.modules.Cooldowns.ActiveSource("cdBottom"))))
    ns.Print("EllesmereUI:", tostring(eui.loaded), "· CDM:", tostring(eui.cooldownManager),
        "· Resource Bars:", tostring(eui.resourceBars), "· plugin:", tostring(eui.plugin), "· unlock:", tostring(eui.unlock))
    ns.Print(L["Step curves available:"], tostring(ns.CAN_CURVE), "·", L["restricted now:"], tostring(ns.Restricted()))
    if ns.lastError then
        ns.Print("|cffff4040" .. L["last error:"] .. "|r", ns.lastError)
    end
end

local function Handle(message)
    local L = ns.L
    local command, rest = (message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if not ns.ready then
        return
    end
    if not ns.isDruid then
        ns.Print(L["This addon only does something on a druid."])
        return
    end
    if command == "" or command == "options" or command == "config" then
        ns.ToggleOptions()
    elseif command == "unlock" or command == "move" then
        ns.SetUnlocked(true)
    elseif command == "lock" then
        ns.SetUnlocked(false)
    elseif command == "preview" then
        if ns.InCombat() then
            ns.Print(L["Preview is not available in combat."])
        elseif rest == "cat" or rest == "bear" or rest == "caster" or rest == "moonkin" then
            ns.SetPreview(rest)
        else
            ns.SetPreview(nil)
        end
    elseif command == "reset" then
        ns.db.hud.point, ns.db.hud.x, ns.db.hud.y = "CENTER", ns.DEFAULTS.hud.x, ns.DEFAULTS.hud.y
        ns.RefreshAll()
        ns.Print(L["Position reset."])
    elseif command == "debug" then
        ns.debug = not ns.debug
        ns.global.debug = ns.debug
        ns.Print(L["Debug messages:"], tostring(ns.debug))
    elseif command == "status" then
        Status()
    else
        ns.Print(L["Commands: /fcl, /fcl unlock, /fcl lock, /fcl preview <form>, /fcl reset, /fcl status, /fcl debug"])
    end
end

SLASH_FOREVERCATLITTER1 = "/fcl"
SLASH_FOREVERCATLITTER2 = "/catlitter"
SlashCmdList["FOREVERCATLITTER"] = Handle

-- The addon list's settings button (AddonCompartmentFunc) is not used: one entry point is enough.

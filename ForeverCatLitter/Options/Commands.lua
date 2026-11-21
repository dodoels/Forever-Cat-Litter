-- Slash command: /miao. A complement to the settings window and the game's AddOns settings page.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local function Status()
    local L = ns.L
    local native = ns.modules.NativeCDM
    local eui = ns.Ellesmere.Status()
    ns.Print(string.format("v%s  ·  %s: %s  ·  %s: %s", ns.version, L["profile"], tostring(ns.profileName),
        L["form"], tostring(ns.Forms.real)))
    ns.Print(L["Build detected:"], tostring(ns.modules.Hints.DetectBuild()),
        "·", L["game's own cooldown display on:"], tostring(native.DisplayEnabled()))
    ns.Print(L["Game's Cooldown Manager readable:"], tostring(native.Available()),
        "·", L["top row source:"], tostring((ns.modules.Cooldowns.ActiveSource("cdTop"))),
        "·", L["bottom row source:"], tostring((ns.modules.Cooldowns.ActiveSource("cdBottom"))))
    ns.Print("EllesmereUI:", tostring(eui.loaded), "· CDM:", tostring(eui.cooldownManager),
        "· Resource Bars:", tostring(eui.resourceBars), "· plugin:", tostring(eui.plugin), "· unlock:", tostring(eui.unlock))
    ns.Print(L["Step curves available:"], tostring(ns.CAN_CURVE), "·", L["restricted now:"], tostring(ns.Restricted()))
    local mode, gameBar, listening, taken = ns.modules.CastBar.Diagnose()
    ns.Print(L["Cast bar:"], tostring(mode), "·", L["game's cast bar found:"], tostring(gameBar),
        "·", L["it still hears casts:"], tostring(listening), "·", L["events taken:"], tostring(taken))
    -- Aura timers: built, on an icon, shown; and any setup problem (for bug reports).
    local Hints = ns.modules.Hints
    local keys = {}
    for key in pairs(Hints.debuffs) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    local parts = {}
    for _, key in ipairs(keys) do
        local d = Hints.debuffs[key]
        parts[#parts + 1] = string.format("%s %s%s%s", key, d.container and "B" or "-", d.icon and "I" or "-",
            d.holder:IsVisible() and "V" or "-")
    end
    ns.Print(L["Aura timers (B built, I on an icon, V visible):"], table.concat(parts, ", "))
    -- Why a timer has no icon (player report, 2026-11-21): the switches, the form the HUD shows,
    -- and what the top row holds.
    local h = ns.db.hints
    local names = {}
    for _, entry in ipairs(ns.modules.Cooldowns.rows.cdTop.entries) do
        names[#names + 1] = entry.kind == "spell" and (tostring(entry.id) .. " " .. tostring(ns.Spells.Name(entry.id))) or tostring(entry.kind)
    end
    ns.Print("hints:", tostring(h.enabled), "· rip:", tostring(h.showRip), "· rake:", tostring(h.showRake),
        "· creature type hidden:", tostring(Hints.TargetTypeSecret()), "· shown form:", tostring(ns.Forms.kind), "· rip icon:", tostring(Hints.FindIcon(Hints.debuffs.rip.icons) ~= nil),
        "· rake icon:", tostring(Hints.FindIcon(Hints.debuffs.rake.icons) ~= nil),
        "· top row:", table.concat(names, ", "))
    local bt = Hints.bleedTarget
    ns.Print(L["Bleeds on this target:"], tostring(bt.verdict or "?"), "·", "NPC", tostring(bt.npc),
        "·", L["bleed casts:"], tostring(bt.casts or 0), "·", L["last Rip:"], tostring(bt.lastRip or "-"),
        "·", L["IMMUNE after our bleed (s):"], bt.immuneAfter and string.format("%.1f", bt.immuneAfter) or "-",
        "·", L["last combat text:"], tostring(bt.lastCombat))
    for _, problem in ipairs(Hints.problems) do
        ns.Print("  ", problem)
    end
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
        ns.Print(L["Commands: /miao, /miao unlock, /miao lock, /miao preview <form>, /miao reset, /miao status, /miao debug"])
    end
end

SLASH_FOREVERCATLITTER1 = "/miao"
SlashCmdList["FOREVERCATLITTER"] = Handle

-- The addon list's settings button (AddonCompartmentFunc) is not used: one entry point is enough.

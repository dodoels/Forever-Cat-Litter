-- Plays a druid's session in Addon Mockery Forever and checks what the HUD shows. Every error the
-- addon catches by itself (Core/Init.lua) counts as a problem here.
local D, ns = DRUID, NS
local seen = {}
local function Errors(where)
    local text = ns.lastError
    if text and not seen[text] then
        seen[text] = true
        Problem("caught by the addon (" .. where .. "): " .. text)
    end
    ns.lastError = nil
end
local passed = 0
local function Check(ok, what)
    if ok then passed = passed + 1 else Problem("CHECK " .. what) end
end
local function Send(event, ...)
    D.inCooldownEvent = event == "SPELL_UPDATE_COOLDOWN"
    fire(event, ...)
    D.inCooldownEvent = false
    Errors(event)
end
local function Run(n) for _ = 1, n or 3 do Pump(1) Errors("timers") end end
local function Shift(form)
    D.form = form
    Send("UPDATE_SHAPESHIFT_FORM") Send("UNIT_DISPLAYPOWER", "player") Run()
end
local function Combat(on)
    if on then Send("PLAYER_REGEN_DISABLED") D.combat = true else D.combat = false Send("PLAYER_REGEN_ENABLED") end
    Send("ADDON_RESTRICTION_STATE_CHANGED") Run()
end
local function Target(on) D.target = on Send("PLAYER_TARGET_CHANGED") Run() end
local function Combo(n)
    D.combo = n
    Send("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
    local bars, right = ns.modules.ComboPoints.segments, true
    for i = 1, 5 do right = right and D.Reveal(bars[i].bar._value) == n end
    return right
end

Send("ADDON_LOADED", ADDON_NAME) Send("PLAYER_LOGIN") Send("PLAYER_ENTERING_WORLD", true, false) Run(10)
Check(ns.isDruid and ns.ready, "the addon starts for a druid")
Snap("Logged in", "Caster form, out of combat.", ShownWindows())

-- The same session twice: as installed, then with every switch that is off turned on.
local function EverythingOn(t)
    local n = 0
    for key, value in pairs(t) do
        if value == false then t[key] = true n = n + 1
        elseif type(value) == "table" then n = n + EverythingOn(value) end
    end
    return n
end
local FORMS = { cat = 1, bear = 8, moonkin = 31, travel = 3 }
for _, round in ipairs({ { false, "" }, { true, "" }, { false, ", all switches on" }, { true, ", all switches on" } }) do
    local fight = round[1]
    if round[2] ~= "" and not fight then
        CHAT[#CHAT + 1] = EverythingOn(ns.db) .. " switches turned on"
        ns.RefreshAll() Run(5)
        Snap("All switches on", "Caster form, out of combat.", ShownWindows())
    end
    Target(fight) Combat(fight)
    local where = (fight and " in combat" or " out of combat") .. round[2]
    for kind, id in pairs(FORMS) do
        Shift(id)
        Check(ns.Forms.kind == kind, kind .. " form is seen" .. where)
        local main = ({ cat = 3, bear = 1 })[kind] or 0
        for _, value in ipairs({ 10, 60 }) do
            D.power[main] = value
            Send("UNIT_POWER_FREQUENT", "player", ({ [0] = "MANA", [1] = "RAGE", [3] = "ENERGY" })[main])
            Check(D.Reveal(ns.modules.ResourceBars.primary.bar._value) == value, kind .. ": main bar follows its power" .. where)
        end
        Send("SPELL_UPDATE_COOLDOWN") Send("UNIT_FLAGS", "target") Send("UNIT_COMBAT", "target", "IMMUNE") Send("UNIT_AURA", "player") Run()
    end
    Shift(nil)
    Check(ns.Forms.kind == "caster", "caster form is seen" .. where)
    Shift(1)
    for n = 0, 5 do Check(Combo(n), n .. " combo points" .. where) end
    -- powershifts, with a new target in between
    for _ = 1, 5 do Shift(nil) Shift(1) Target(false) Target(true) end
    Check(ns.Forms.kind == "cat" and Combo(3), "combo points after powershifts" .. where)
    Combat(false)
end

-- Cooldown numbers: every spell in the rows on a real cooldown, with the global cooldown running.
local CD = ns.modules.Cooldowns
local function Cooling(label, lies, event, ...)
    D.gcdFlagLies = lies
    D.cooldowns, D.gcdUntil = {}, 0
    Send("SPELL_UPDATE_COOLDOWN") Run()
    for _, row in pairs(CD.rows) do
        for _, entry in ipairs(row.displayEntries or row.entries) do
            if entry.kind == "spell" then D.cooldowns[entry.id] = { GetTime(), 60 } end
        end
    end
    D.gcdUntil = GetTime() + 1
    Send("SPELL_UPDATE_COOLDOWN") Run(1)
    if event then Send(event, ...) Run(1) end
    local icons, blank = 0, 0
    for _, row in pairs(CD.rows) do
        for index, entry in ipairs(row.displayEntries or row.entries) do
            if entry.kind == "spell" then
                icons = icons + 1
                if not row.icons[index].cooldown._drawn or not row.icons[index].onCooldown then blank = blank + 1 end
            end
        end
    end
    CHAT[#CHAT + 1] = label .. ": " .. blank .. " of " .. icons .. " icons without their countdown"
    return icons, blank
end
Target(true) Combat(true) Shift(1)
local icons, blank = Cooling("isOnGCD right", false)
Check(icons > 0 and blank == 0, "cooldown countdowns show")
icons, blank = Cooling("isOnGCD right, after UNIT_FLAGS", false, "UNIT_FLAGS", "target")
Check(blank == 0, "cooldown countdowns stay after UNIT_FLAGS")
icons, blank = Cooling("isOnGCD wrong outside its event", true)
Check(blank == 0, "cooldown countdowns show when isOnGCD is wrong outside SPELL_UPDATE_COOLDOWN")
Combat(false)
for what in pairs(D.misuse) do Problem(what) end
CHAT[#CHAT + 1] = passed .. " checks passed"
OUTPUT_CHAT = table.concat(CHAT, "\n")

-- Offline tests. Run from the repository root with a Lua 5.1 interpreter:
--     glua tests/run.lua          (gopher-lua)   or   lua5.1 tests/run.lua
-- Loads the addon against tests/wow_mock.lua and walks it through forms, combat (secret values),
-- the shapeshift counter, Clearcasting, cooldown sources, profiles and every options page.
package.path = "tests/?.lua;" .. package.path
local Mock = require("wow_mock")

-- string.format accepts secrets in the real client.
local realFormat = string.format
string.format = function(fmt, ...)
    local args = { ... }
    for i = 1, select("#", ...) do
        args[i] = Mock.Reveal(args[i])
    end
    return realFormat(fmt, unpack(args, 1, select("#", ...)))
end

local state = Mock.state
local MANA, RAGE, ENERGY = 0, 1, 3

-- A level 60 feral druid.
for _, id in ipairs({ 768, 5487, 9634, 783, 1322605, 5221, 1082, 1822, 1079, 22568, 6807, 779, 5176, 5229, 6795, 22812, 29166, 1850 }) do
    state.known[id] = true
end
state.costs[768] = { { type = MANA, cost = 700 } }
state.costs[9634] = { { type = MANA, cost = 700 } }
state.costs[5487] = { { type = MANA, cost = 700 } }
state.costs[783] = { { type = MANA, cost = 700 } }
state.costs[1322605] = { { type = MANA, cost = 700 } }
state.costs[5221] = { { type = ENERGY, cost = 60 } }
state.costs[6807] = { { type = RAGE, cost = 15 } }
state.costs[5176] = { { type = MANA, cost = 180 } }

local ns = Mock.Load("ForeverCatLitter", "ForeverCatLitter")

-- Counters live in a table, not in locals: with this many locals in one chunk gopher-lua stopped
-- updating captured local counters part-way through (FAIL lines printed but the totals froze).
local tally = { passed = 0, failed = 0 }
local function check(condition, label)
    if condition then
        tally.passed = tally.passed + 1
    else
        tally.failed = tally.failed + 1
        print("FAIL: " .. label)
    end
end

local function clean(label)
    check(ns.lastError == nil, label .. ": no Lua error (" .. tostring(ns.lastError) .. ")")
    check(#Mock.violations == 0, label .. ": no secret misuse (" .. tostring(Mock.violations[1]) .. ")")
    ns.lastError = nil
    Mock.violations = {}
end

local function setForm(id)
    state.formID = id
    Mock.Fire("UPDATE_SHAPESHIFT_FORM")
    Mock.Advance(0.05)
end

local function setCombat(on)
    state.combat = on
    Mock.Fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    Mock.Advance(0.05)
end

local function setPower(powerType, value, token)
    state.power[powerType] = value
    Mock.Fire("UNIT_POWER_FREQUENT", "player", token)
    Mock.Advance(0.01)
end

-- The digit a counter badge shows: the index of the visible FontString.
local function shownDigit(badge)
    local found
    for n, fs in pairs(badge.digits) do
        local alpha = Mock.Reveal(fs:GetAlpha())
        if alpha and alpha > 0 then
            if found then
                return "two digits lit"
            end
            found = n
        end
    end
    return found
end

---------------------------------------------------------------------------------------------------
Mock.Fire("ADDON_LOADED", "ForeverCatLitter")
Mock.Fire("PLAYER_LOGIN")
Mock.Fire("PLAYER_ENTERING_WORLD")
Mock.Advance(0.5)
clean("startup")
check(ns.ready and ns.isDruid, "addon ready on a druid")
check(type(ForeverCatLitterDB) == "table" and ForeverCatLitterDB.profiles.Default ~= nil, "saved variables created")
check(ns.hud:IsShown(), "HUD shown")

local bars, combo, shift = ns.modules.ResourceBars, ns.modules.ComboPoints, ns.modules.ShiftCounter
local cooldowns, hints = ns.modules.Cooldowns, ns.modules.Hints

-- Caster: mana on the main bar, background energy below, no combo points.
check(ns.Forms.kind == "caster", "caster form detected")
check(bars.primary.bar:GetValue() == 5000, "caster: main bar shows mana")
check(not bars.mana:IsShown(), "caster: no separate mana bar")
check(bars.energy:IsShown(), "caster: background energy bar shown")
check(not combo.frame:IsShown(), "caster: combo points hidden")
check(shownDigit(shift.shiftBadge) == 7, "caster: 5000 mana / 700 = 7 shifts")

-- Cat: energy main, mana bar, combo points, hints.
setForm(1)
clean("cat form")
check(ns.Forms.kind == "cat", "cat form detected")
check(bars.primary.bar:GetValue() == 100, "cat: main bar shows energy")
check(bars.mana:IsShown() and bars.mana.bar:GetValue() == 5000, "cat: mana bar shown with mana")
check(not bars.energy:IsShown(), "cat: no background energy bar")
check(combo.frame:IsShown(), "cat: combo points shown")
check(shift.powerBadge:IsShown() and shownDigit(shift.powerBadge) == 7, "cat: Shifting Power badge counts 7")
check(hints.frame:IsShown(), "cat: hints shown")

-- Bear: rage main, mana and background energy bars.
setForm(8)
clean("bear form")
check(ns.Forms.kind == "bear", "dire bear form detected")
check(bars.primary.bar:GetValue() == 0, "bear: main bar shows rage")
check(bars.mana:IsShown(), "bear: mana bar shown")
check(bars.energy:IsShown() and bars.energy.bar:GetValue() == 100, "bear: background energy shown")
check(not shift.powerBadge:IsShown(), "bear: no Shifting Power badge")
check(not hints.frame:IsShown(), "bear: hints hidden")

-- Combat: everything secret.
setForm(1)
state.target = true
Mock.Fire("PLAYER_TARGET_CHANGED")
setCombat(true)
clean("entering combat")
setPower(MANA, 2200, "MANA")
check(issecretvalue(bars.mana.bar:GetValue()), "combat: mana reaches the bar as a secret")
check(shownDigit(shift.shiftBadge) == 3, "combat: 2200 mana -> 3 shifts (curves)")
setPower(MANA, 699, "MANA")
check(shownDigit(shift.shiftBadge) == 0, "combat: 699 mana -> 0 shifts")
setPower(MANA, 700, "MANA")
check(shownDigit(shift.shiftBadge) == 1, "combat: exactly one cost -> 1 shift")
setPower(MANA, 8000, "MANA")
check(shownDigit(shift.shiftBadge) == 9, "combat: capped at the highest number shown")
state.comboPoints = 4
setPower(ENERGY, 80, "ENERGY")
Mock.Fire("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
clean("combat updates")
check(Mock.Reveal(hints.frame and ns.modules.Hints.UpdateAll and true), "hints update callable")

-- Hints, read back through the mock: bite lit at 4 points and 80 energy, pool not.
local function litAlpha(frame)
    return Mock.Reveal(frame:GetAlpha())
end
do
    local slots = {}
    for _, child in ipairs({ hints.frame:GetChildren() }) do
        slots[child.key] = child
    end
    check(litAlpha(slots.bite.at4) == 1, "hints: Bite lit at 80 energy (4-point threshold 75)")
    check(litAlpha(slots.pool.lit) == 0, "hints: pool dark at 80 energy")
    setPower(ENERGY, 50, "ENERGY")
    check(litAlpha(slots.bite.at4) == 0, "hints: Bite dark at 50 energy")
    check(litAlpha(slots.pool.lit) == 1, "hints: pool lit at 50 energy")
    check(litAlpha(slots.power.lit) == 1, "hints: Shifting Power lit at 50 energy (ceiling 55)")
    setPower(ENERGY, 56, "ENERGY")
    check(litAlpha(slots.power.lit) == 0, "hints: Shifting Power dark at 56 energy")
    -- Clearcasting lowers the Bite requirement (cost of Shred reads 0).
    state.costs[5221] = { { type = ENERGY, cost = 0 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(ns.Clearcast.active, "Clearcasting detected in combat through Shred's cost")
    setPower(ENERGY, 50, "ENERGY")
    check(litAlpha(slots.bite.at4) == 1, "hints: Bite lit at 50 energy with Clearcasting (threshold 45)")
    state.costs[5221] = { { type = ENERGY, cost = 60 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(not ns.Clearcast.active, "Clearcasting ends when the cost returns")
end
clean("hints and Clearcasting")

-- Cooldown rows: catalogue source without the native Cooldown Manager.
check((cooldowns.ActiveSource("cdTop")) == "catalogue", "cooldowns: catalogue source without native CDM")
check(#cooldowns.rows.cdTop.entries > 0, "cooldowns: top row has entries")
state.cooldowns[5229] = { isActive = true, isOnGCD = false }
Mock.Fire("SPELL_UPDATE_COOLDOWN", 5229)
Mock.Advance(0.05)
check(cooldowns.SpellOnCooldown(5229) == true, "cooldowns: real cooldown detected")
state.cooldowns[5229] = { isActive = true, isOnGCD = true }
check(cooldowns.SpellOnCooldown(5229) == false, "cooldowns: GCD is not a cooldown")
clean("cooldowns in combat")

setCombat(false)
clean("leaving combat")

-- Native Cooldown Manager as the source.
state.cdm = { essential = { 5229, 22812 }, utility = { 1850 } }
Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
Mock.Advance(0.5)
check((cooldowns.ActiveSource("cdTop")) == "native", "cooldowns: native source once readable")
check(#cooldowns.rows.cdTop.entries == 2 and cooldowns.rows.cdTop.entries[1].id == 5229, "cooldowns: top row mirrors Essential")
check(#cooldowns.rows.cdBottom.entries == 1, "cooldowns: bottom row mirrors Utility")
ns.db.cdTop.hidden["5229"] = true
ns.RefreshAll()
check(#cooldowns.rows.cdTop.entries == 1, "cooldowns: hidden entry left out")
ns.db.cdTop.hidden = {}
clean("native cooldown source")

-- Themes, layouts, profiles, import/export.
for _, theme in ipairs(ns.THEMES) do
    check(ns.ApplyTheme(theme.key), "theme applies: " .. theme.key)
end
for _, layout in ipairs(ns.LAYOUTS) do
    check(ns.ApplyLayout(layout.key), "layout applies: " .. layout.key)
end
clean("themes and layouts")
ns.db.hud.width = 301
ns.db.cdTop.list = { 5229, "slot:13" }
local exported = ns.ExportProfile()
check(exported:sub(1, 5) == "FCL1:", "export has the prefix")
ns.CopyProfile("Second")
ns.db.hud.width = 150
local ok = ns.ImportProfile(exported)
check(ok and ns.db.hud.width == 301, "import restores values")
check(ns.db.cdTop.list[2] == "slot:13", "import restores lists")
check(not ns.ImportProfile("garbage"), "import rejects other text")
check(not ns.ImportProfile("FCL1:{\"hud\"={\"width\"=os.exit();};}"), "import rejects code")
check(ns.DeleteProfile("Second") and ns.profileName == "Default", "profile deleted, back to Default")
clean("profiles")

-- Preview and the options window (every page builds and syncs).
for _, kind in ipairs(ns.PREVIEW_FORMS) do
    ns.SetPreview(kind, true)
    Mock.Advance(0.1)
end
clean("preview")
ns.SetPreview(nil)
ns.OpenOptions()
for _, key in ipairs({ "general", "appearance", "bars", "combo", "shift", "omen", "hints", "cooldowns", "integrations", "profiles", "about" }) do
    ns.UI.ShowPageByKey(key)
    clean("options page " .. key)
end
check(ForeverCatLitterOptions:IsShown(), "options window shown")
SlashCmdList.FOREVERCATLITTER("status")
SlashCmdList.FOREVERCATLITTER("unlock")
SlashCmdList.FOREVERCATLITTER("lock")
SlashCmdList.FOREVERCATLITTER("preview bear")
SlashCmdList.FOREVERCATLITTER("preview off")
clean("slash commands")

-- Chinese: every key resolves, language switch works.
ns.SetLanguage("zhCN")
check(ns.L["General"] == "常规" and ns.L["Cat Litter"] == "猫砂", "zhCN strings load, addon is named 猫砂")
ns.SetLanguage("zhTW")
check(ns.L["General"] == "一般" and ns.L["Scale"] == "缩放", "zhTW falls back to zhCN")
ns.SetLanguage("enUS")
check(ns.L["General"] == "General", "English is the key")

-- Curves refused in combat: the counter keeps the set built before the fight.
Mock.refuseCurvesInCombat = true
setForm(1)
setPower(MANA, 3000, "MANA")
setCombat(true)
setPower(MANA, 1500, "MANA")
check(shownDigit(shift.shiftBadge) == 2, "combat with curve creation refused: pre-built curves still count")
setCombat(false)
clean("curve refusal")

-- Cooldown conflict with EllesmereUI's Cooldown Manager.
check(ForeverCatLitterConflict == nil, "conflict: no prompt without EllesmereUI's Cooldown Manager")
state.addons.EllesmereUICooldownManager = true
ns.db.cdTop.enabled, ns.db.cdBottom.enabled = true, true
local function prompt()
    Mock.Fire("PLAYER_ENTERING_WORLD")
    Mock.Advance(4)
    return ForeverCatLitterConflict and ForeverCatLitterConflict:IsShown()
end
local function click(index)
    local button = ({ ForeverCatLitterConflict:GetChildren() })[index]
    button:GetScript("OnClick")(button)
    Mock.Advance(0.1)
end
setCombat(true)
check(not prompt(), "conflict: never prompts in combat")
setCombat(false)
Mock.Advance(0.1)
check(ForeverCatLitterConflict and ForeverCatLitterConflict:IsShown(), "conflict: prompts once combat ends")
click(3)
check(ns.db.ellesmere.cdmChoice == "both" and not ForeverCatLitterConflict:IsShown(), "conflict: keep both is remembered")
check(not prompt(), "conflict: does not ask again after keep both")
ns.db.ellesmere.cdmChoice = "ask"
check(prompt(), "conflict: asks when unanswered")
click(2)
check(ns.db.ellesmere.cdmChoice == "theirs" and not ns.db.cdTop.enabled and not ns.db.cdBottom.enabled,
    "conflict: EllesmereUI's bars chosen, our rows hidden")
check(cooldowns.rows.cdTop.lines == 0 or not cooldowns.rows.cdTop.holder:IsShown(), "conflict: top row gone from the HUD")
ns.db.cdTop.enabled, ns.db.ellesmere.cdmChoice = true, "ask"
check(prompt(), "conflict: asks again when reset")
click(1)
check(Mock.disabled and Mock.disabled.EllesmereUICooldownManager and Mock.reloaded,
    "conflict: our rows chosen, EllesmereUI's module disabled and interface reloaded")
check(prompt(), "conflict: asks again if the module is back after choosing ours")
click(3)
clean("cooldown conflict")

print(string.format("%d passed, %d failed", tally.passed, tally.failed))
if tally.failed > 0 then
    os.exit(1)
end

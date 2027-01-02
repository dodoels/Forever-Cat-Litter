-- Offline tests. Run from the repository root with a Lua 5.1 interpreter:
--     glua tests/run.lua          (gopher-lua)   or   lua5.1 tests/run.lua
-- Loads the addon against tests/wow_mock.lua and walks it through forms, combat (secret values),
-- layout stability, the shapeshift counter, Clearcasting, hints, cooldown sources, profiles and
-- every options page.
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

-- A level 60 feral druid with Shredding Attacks (Shred costs 42).
for _, id in ipairs({ 768, 5487, 9634, 783, 1322605, 5221, 1082, 1822, 1079, 22568, 6807, 779, 5176, 5229, 6795, 22812, 29166, 1850, 407995, 2912 }) do
    state.known[id] = true
end
for _, id in ipairs({ 768, 9634, 5487, 783, 1322605 }) do
    state.costs[id] = { { type = MANA, cost = 700 } }
end
state.costs[5221] = { { type = ENERGY, cost = 42 } }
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

-- Shared between sections (globals of the test, so no section captures another's locals).
bars, combo, shift, cooldowns, hints = nil, nil, nil, nil, nil

local function alphaOf(frame)
    return Mock.Reveal(frame:GetAlpha())
end

-- A frame's anchor as a comparable string.
local function anchor(frame)
    local parts = {}
    for _, point in ipairs(frame.__points) do
        parts[#parts + 1] = tostring(point[1]) .. ":" .. tostring(point[4]) .. ":" .. tostring(point[5])
    end
    return table.concat(parts, "|") .. " " .. frame:GetWidth() .. "x" .. frame:GetHeight()
end

---------------------------------------------------------------------------------------------------
local function section_0()
    Mock.Fire("ADDON_LOADED", "ForeverCatLitter")
    Mock.Fire("PLAYER_LOGIN")
    Mock.Fire("PLAYER_ENTERING_WORLD")
    Mock.Advance(0.5)
    clean("startup")
    check(ns.ready and ns.isDruid, "addon ready on a druid")
    check(type(ForeverCatLitterDB) == "table" and ForeverCatLitterDB.profiles.Default ~= nil, "saved variables created")
    check(ns.hud:IsShown(), "HUD shown")
    check(ForeverCatLitterGamePanel ~= nil and Mock.settingsCategories == 1, "page registered in the game's AddOns settings")

    bars, combo, shift = ns.modules.ResourceBars, ns.modules.ComboPoints, ns.modules.ShiftCounter
    cooldowns, hints = ns.modules.Cooldowns, ns.modules.Hints
end
section_0()

local function section_1()
    -- Caster: mana on the main bar, background energy in the second row.
    check(ns.Forms.kind == "caster", "caster form detected")
    check(bars.primary.bar:GetValue() == 5000, "caster: main bar shows mana")
    check(not bars.mana:IsShown() and bars.energy:IsShown(), "caster: second row holds background energy")
    check(shownDigit(shift.shiftBadge) == 7, "caster: 5000 mana / 700 = 7 shifts")
    -- Small cells: the other forms this druid knows (Bear and Travel; no Moonkin Form).
    check(shift.shiftBadge.spell == 768, "caster: the big badge counts Cat Form")
    check(shift.otherBadges[1].spell == 9634 and shift.otherBadges[2].spell == 783 and not shift.otherBadges[3]:IsShown(),
        "caster: small cells for Dire Bear and Travel Form")
    check(shownDigit(shift.otherBadges[1]) == 7 and shift.otherBadges[1]:GetWidth() < shift.shiftBadge:GetWidth(),
        "caster: a small cell shows its own count and is smaller")
end
section_1()

local function section_2()
    -- Layout stability: the bar group must not move or resize with the form.
    function geometry()
        return table.concat({
            anchor(bars.primary), anchor(bars.secondary), anchor(combo.frame),
            anchor(shift.shiftBadge), anchor(shift.otherBadges[1]), anchor(shift.otherBadges[2]),
            tostring(ns.modules.Layout.barTop), tostring(ns.modules.Layout.barBottom),
        }, " / ")
    end
    casterGeometry = geometry()

    setForm(1)
    clean("cat form")
    check(ns.Forms.kind == "cat", "cat form detected")
    check(bars.primary.bar:GetValue() == 100, "cat: main bar shows energy")
    check(bars.mana:IsShown() and bars.mana.bar:GetValue() == 5000 and not bars.energy:IsShown(), "cat: second row holds mana")
    check(combo.frame:IsShown(), "cat: combo row shown")
    check(shift.powerBadge:IsShown() and shownDigit(shift.powerBadge) == 7, "cat: Shifting Power badge counts 7")
    check(geometry() == casterGeometry, "layout: caster -> cat moves nothing in the bar group")

    setForm(8)
    clean("bear form")
    check(ns.Forms.kind == "bear", "dire bear form detected")
    check(bars.primary.bar:GetValue() == 0, "bear: main bar shows rage")
    check(bars.mana:IsShown() and bars.energy:IsShown(), "bear: second row holds mana and background energy")
    check(bars.mana:GetHeight() + bars.energy:GetHeight() == ns.db.secondary.height, "bear: the two halves fill the row exactly")
    check(bars.energy.bar:GetValue() == 100, "bear: background energy value")
    check(not shift.powerBadge:IsShown(), "bear: no Shifting Power badge")
    check(shift.shiftBadge.spell == 9634 and shift.otherBadges[1].spell == 768 and shift.otherBadges[2].spell == 783,
        "bear: the big badge counts Dire Bear, the small cells Cat and Travel")
    check(geometry() == casterGeometry, "layout: cat -> bear moves nothing in the bar group")
    check(combo.placeholder:IsShown() and not combo.points:IsShown(), "bear: a dark bar fills the combo row")
    ns.db.combo.offForm = "empty"
    ns.RefreshAll()
    check(combo.points:IsShown() and not combo.placeholder:IsShown() and combo.points:GetAlpha() < 1, "bear: empty points, dimmed, when chosen")
    ns.db.combo.offForm = "gap"
    ns.RefreshAll()
    check(not combo.points:IsShown() and not combo.placeholder:IsShown() and geometry() == casterGeometry, "bear: a gap when chosen, still nothing moves")
    ns.db.combo.offForm = "bar"
    ns.RefreshAll()
    setForm(31)
    check(ns.Forms.kind == "moonkin" and geometry() == casterGeometry, "layout: moonkin keeps the same geometry")
end
section_2()

local function section_3()
    -- Combat: everything secret.
    setForm(1)
    state.target = true
    Mock.Fire("PLAYER_TARGET_CHANGED")
    setCombat(true)
    clean("entering combat")
    setPower(MANA, 2200, "MANA")
    check(issecretvalue(bars.mana.bar:GetValue()), "combat: mana reaches the bar as a secret")
    check(shownDigit(shift.shiftBadge) == 3, "combat: 2200 mana -> 3 shifts (curves)")
    check(shownDigit(shift.otherBadges[1]) == 3 and shownDigit(shift.otherBadges[2]) == 3, "combat: small cells count through curves too")
    setPower(MANA, 699, "MANA")
    check(shownDigit(shift.shiftBadge) == 0, "combat: 699 mana -> 0 shifts")
    setPower(MANA, 700, "MANA")
    check(shownDigit(shift.shiftBadge) == 1, "combat: exactly one cost -> 1 shift")
    setPower(MANA, 8000, "MANA")
    check(shownDigit(shift.shiftBadge) == 9, "combat: capped at the highest number shown")
    setCombat(false)
    clean("combat counter")
end
section_3()

local function section_4()
    -- Native Cooldown Manager as the source; form filter; single-line top row.
    check((cooldowns.ActiveSource("cdTop")) == "catalogue", "cooldowns: catalogue source without native CDM")
    state.cdm = { essential = { 1322605, 1079, 1822, 22568, 407995, 2912, 22812 }, utility = { 1850, 5229, 29166 } }
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    check((cooldowns.ActiveSource("cdTop")) == "native", "cooldowns: native source once readable")
    top = cooldowns.rows.cdTop
    function ids(row)
        local list = {}
        for _, entry in ipairs(row.entries) do
            list[#list + 1] = tostring(entry.id)
        end
        return table.concat(list, ",")
    end
    check(ids(top) == "1322605,1079,1822,22568,22812", "cooldowns: cat shows what a cat can cast (Barkskin too), no Prowl or Pounce by default (" .. ids(top) .. ")")
    check(top.lines == 1, "cooldowns: top row is one line")
    catGeometry = geometry()
    setForm(8)
    check(ids(top) == "407995,22812", "cooldowns: bear shows Primal Bite and Barkskin (" .. ids(top) .. ")")
    check(geometry() == catGeometry, "layout: bars stay put when the top row changes content")
    setForm(nil)
    check(ids(top) == "2912,22812", "cooldowns: caster shows Starfire and Barkskin (" .. ids(top) .. ")")
    ns.db.cdTop.offForm = "show"
    ns.db.cdTop.extra = { 5221, 1082, 6807, 779, 5176, 6795, "slot:13", "slot:14" }
    ns.RefreshAll()
    check(#top.entries == 15 and top.lines == 1, "cooldowns: fifteen icons still make one line")
    ns.db.cdTop.offForm, ns.db.cdTop.extra = "hide", {}
    ns.db.cdTop.hidden["1079"] = true
    setForm(1)
    check(ids(top) == "1322605,1822,22568,22812", "cooldowns: hidden entry left out")
    ns.db.cdTop.hidden = {}
    ns.RefreshAll()
    check(#cooldowns.rows.cdBottom.entries == 3, "cooldowns: bottom row keeps other forms' abilities (dimmed)")
    state.cooldowns[5229] = { isActive = true, isOnGCD = false }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    check(cooldowns.SpellOnCooldown(5229) == true, "cooldowns: real cooldown detected")
    state.cooldowns[5229] = { isActive = true, isOnGCD = true }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    check(cooldowns.SpellOnCooldown(5229) == false, "cooldowns: GCD is not a cooldown")
    clean("cooldown rows")
end
section_4()

local function section_5()
    -- Hints live on the cooldown icons.
    check(hints.DetectBuild() == "shred", "hints: Shred at 42 energy means the Cat / Shred build")
    check(hints.Numbers().bite4 == 65, "hints: Cat / Shred numbers in force")
    biteIcon = cooldowns.FindIcon("Spell 22568")
    check(biteIcon ~= nil and hints.bite.at4.icon == biteIcon and hints.bite.at4:IsShown(), "hints: Bite ring sits on Bite's icon")
    check(hints.power.afford.icon == cooldowns.FindIcon("Spell 1322605"), "hints: Shifting Power ring sits on its icon")
    check(hints.debuffs.rip.container ~= nil and hints.debuffs.rip.anchoredTo == cooldowns.FindIcon("Spell 1079"), "hints: Rip timer built on Rip's icon")
    check(hints.debuffs.rake.container ~= nil, "hints: Rake timer built")
    setCombat(true)
    state.comboPoints = 4
    setPower(ENERGY, 80, "ENERGY")
    Mock.Fire("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
    check(alphaOf(hints.bite.at4) == 1 and alphaOf(hints.bite.pool) == 0, "hints: Bite lit at 80 energy (4-point number 65)")
    check(issecretvalue(hints.bite.at4.bar:GetValue()), "hints: combo points reach the gate as a secret")
    setPower(ENERGY, 50, "ENERGY")
    check(alphaOf(hints.bite.at4) == 0 and alphaOf(hints.bite.pool) == 1, "hints: pool lit at 50 energy")
    check(alphaOf(hints.power.lit) == 1, "hints: Shifting Power lit at 50 energy (ceiling 55)")
    setPower(ENERGY, 56, "ENERGY")
    check(alphaOf(hints.power.lit) == 0, "hints: Shifting Power dark at 56 energy")
end
section_5()

local function section_6()
    -- Energy bar marks.
    check(hints.ticks.bite4:IsShown() and hints.ticks.bite5:IsShown() and hints.ticks.power:IsShown(), "hints: marks shown on the energy bar")
    tickBefore = anchor(hints.ticks.bite4)
end
section_6()

local function section_7()
    -- Clearcasting lowers the Bite requirement (cost of Shred reads 0) and moves the marks.
    state.costs[5221] = { { type = ENERGY, cost = 0 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(ns.Clearcast.active, "Clearcasting detected in combat through Shred's cost")
    check(anchor(hints.ticks.bite4) ~= tickBefore, "hints: the 4-point mark moves with Clearcasting")
    check(hints.DetectBuild() == "shred", "hints: build detection ignores the free cost")
    setPower(ENERGY, 50, "ENERGY")
    check(alphaOf(hints.bite.at4) == 1, "hints: Bite lit at 50 energy with Clearcasting (number 45)")
    Mock.Advance(0.2)
    state.costs[5221] = { { type = ENERGY, cost = 42 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(not ns.Clearcast.active, "Clearcasting ends when the cost returns")
    setCombat(false)
end
section_7()

local function section_8()
    -- Hybrid build: Shred at its base cost.
    state.costs[5221] = { { type = ENERGY, cost = 60 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Fire("SPELLS_CHANGED") -- a talent change
    Mock.Advance(0.01)
    check(hints.DetectBuild() == "claw" and hints.BiteMinPoints() == 5 and not hints.ticks.bite4:IsShown(), "hints: Shred at 60 energy means Hybrid / Claw (Bite from 5 points)")
    ns.db.hints.preset = "custom"
    ns.db.hints.bite4 = 33
    check(hints.Numbers().bite4 == 33, "hints: own numbers with the custom preset")
    ns.db.hints.preset = "auto"
    state.costs[5221] = { { type = ENERGY, cost = 42 } }
    Mock.Fire("SPELLS_CHANGED")
    Mock.Advance(0.01)
    check(hints.BiteMinPoints() == 4 and hints.Numbers().bite5 == ns.GameData.cat.shred.bite5, "hints: back to Cat / Shred (Bite from 4 points)")
    clean("hints and Clearcasting")
end
section_8()

local function section_9()
    -- Themes, layouts, profiles, import/export.
    for _, theme in ipairs(ns.THEMES) do
        check(ns.ApplyTheme(theme.key), "theme applies: " .. theme.key)
    end
    for _, layout in ipairs(ns.LAYOUTS) do
        check(ns.ApplyLayout(layout.key), "layout applies: " .. layout.key)
    end
    ns.ApplyTheme("kitten")
    check(ns.db.combo.shape == "paw" and ns.db.combo.height >= 16, "kitten theme: paws are large")
    ns.ApplyTheme("feral")
    ns.ApplyLayout("classic")
    clean("themes and layouts")
    ns.db.hud.width = 301
    ns.db.cdTop.list = { 5229, "slot:13" }
    exported = ns.ExportProfile()
    check(exported:sub(1, 5) == "FCL1:", "export has the prefix")
    ns.CopyProfile("Second")
    ns.db.hud.width = 150
    ok = ns.ImportProfile(exported)
    check(ok and ns.db.hud.width == 301, "import restores values")
    check(ns.db.cdTop.list[2] == "slot:13", "import restores lists")
    check(not ns.ImportProfile("garbage"), "import rejects other text")
    check(not ns.ImportProfile("FCL1:{\"hud\"={\"width\"=os.exit();};}"), "import rejects code")
    check(ns.DeleteProfile("Second") and ns.profileName == "Default", "profile deleted, back to Default")
    ns.db.hud.width = 240
    ns.RefreshAll()
    clean("profiles")
end
section_9()

local function section_10()
    -- Preview and the options window (every page builds and syncs).
    for _, kind in ipairs(ns.PREVIEW_FORMS) do
        ns.SetPreview(kind, true)
        Mock.Advance(0.1)
    end
    clean("preview")
    ns.SetPreview(nil)
    ns.OpenOptions()
    for _, key in ipairs({ "welcome", "general", "appearance", "bars", "shift", "omen", "hints", "cooldowns", "tracked", "trackedbars", "sounds", "integrations", "profiles", "experimental", "about" }) do
        ns.UI.ShowPageByKey(key)
        clean("options page " .. key)
    end
    check(ForeverCatLitterOptions:IsShown(), "options window shown")

    -- The sidebar in groups (owner, 2026-12-03), General and Appearance on one page.
    local order = {}
    for _, entry in ipairs(ns.UI.Sidebar()) do
        order[#order + 1] = entry.divider and "|" or entry.key
    end
    check(table.concat(order, " ") == "welcome | general | bars cooldowns tracked trackedbars omen shift | hints sounds | integrations profiles | experimental about",
        "options: the sidebar's groups, in order")

    -- Shapeshift fix (owner, 2026-12-07): which macros are reshifts, and when a press is split.
    local Fix = ns.ShiftFix
    local forms = { ["Bear Form"] = 1, ["Aquatic Form"] = 2, ["Cat Form"] = 3, ["Travel Form"] = 4 }
    local function ours(body) return Fix.Check(Fix.Parse(body), forms) end
    local cat = Fix.Parse("#showtooltip\n/cast !Cat Form\n/equip Idol of Ferocity")
    check(cat and ours("#showtooltip\n/cast !Cat Form\n/equip Idol of Ferocity") and cat.extra[1] == "/equip Idol of Ferocity",
        "shift fix: the owner's cat macro, with its idol line kept for the press")
    check(Fix.Decide("!Cat Form", forms, 3) == "Cat Form" and not Fix.Decide("!Cat Form", forms, 1)
        and not Fix.Decide("!Cat Form", forms, 0), "shift fix: split only when already in that form")
    check(ours("/cast [swimming] !Aquatic Form; [outdoors] !Travel Form; !Cat Form"),
        "shift fix: any condition is fine, the game reads it at the press")
    check(ours("/cast [form:3] !Cat Form; [form:1] !Bear Form"), "shift fix: one key for every form")
    local cancel = Fix.Parse("/cancelform\n/cast Bear Form")
    check(ours("/cancelform\n/cast Bear Form") and cancel.cancel and Fix.Decide("Bear Form", forms, 3, true) == "Bear Form",
        "shift fix: /cancelform then /cast is split in any form")
    check(not ours("/cast !Rejuvenation"), "shift fix: only form spells")
    check(ours("#showtooltip\n/cast  [mod:shift]Swift Zhevra;[swimming] !Aquatic Form; [noswimming] !Travel Form;")
        and not Fix.Decide("Swift Zhevra", forms, 4), "shift fix: the owner's travel macro, a mount on Shift left alone")
    check(not ours("/cancelform\n/join World\n/dismount"), "shift fix: a macro that only cancels is not touched")
    check(not ours("/cast Cat Form"), "shift fix: a plain cast toggles, not ours")
    check(not ours("/cast !Cat Form\n/cast Shred"), "shift fix: one /cast line only")
    check(not ours("/cast !Cat Form\n/script print(1)"), "shift fix: unknown lines leave the macro alone")
    check(not ours("#showtooltip\n/startattack [nostealth]\n/cast [stealth] Ravage; [form:3] Claw"),
        "shift fix: an attack macro is not touched")
    check(ns.db.shiftFix.enabled == false, "shift fix: off by default")
    ns.db.shiftFix.enabled = true
    ns.RefreshAll()
    ns.UI.ShowPageByKey("experimental")
    ns.db.shiftFix.enabled = false
    ns.RefreshAll()
    clean("shift fix switched on and off")
    local Queue = ns.SpellQueue
    check(ns.db.spellQueue.enabled == false and state.cvars.SpellQueueWindow == "400", "spell queue: off by default, game untouched")
    check(Queue.Value() == 400, "spell queue: the game's default until moved")
    state.cvars.SpellQueueWindow = "300"
    ns.db.spellQueue.enabled = true
    ns.RefreshAll()
    check(state.cvars.SpellQueueWindow == "400", "spell queue: switched on, the default applies")
    ns.UI.ShowPageByKey("experimental")
    ns.db.spellQueue.value = 150
    ns.RefreshAll()
    check(state.cvars.SpellQueueWindow == "150", "spell queue: the slider value applies")
    ns.db.spellQueue.value = 999
    check(Queue.Value() == 400, "spell queue: clamped to 400")
    ns.db.spellQueue.value = 150
    setCombat(true)
    ns.db.spellQueue.value = 200
    ns.RefreshAll()
    check(state.cvars.SpellQueueWindow == "150", "spell queue: not written in combat")
    setCombat(false)
    check(state.cvars.SpellQueueWindow == "200", "spell queue: written when combat ends")
    ns.db.spellQueue.enabled = false
    ns.RefreshAll()
    check(state.cvars.SpellQueueWindow == "300", "spell queue: switched off, the player's value is back")
    ns.db.spellQueue.enabled = true
    ns.RefreshAll()
    Mock.Fire("PLAYER_LOGOUT")
    check(state.cvars.SpellQueueWindow == "300", "spell queue: put back at logout")
    ns.db.spellQueue.enabled = false
    ns.db.spellQueue.value = nil
    state.cvars.SpellQueueWindow = "400"
    ns.RefreshAll()
    clean("spell queue switched on and off")
    -- Spell names have their own font (player request, 2026-12-20).
    local function fontOf(text)
        local probe = CreateFrame("Frame"):CreateFontString(nil, "OVERLAY")
        ns.Style.SetFont(probe, 12, text)
        return (probe:GetFont())
    end
    local oldFont = ns.db.style.font
    ns.db.style.font = "inter"
    check(ns.db.style.textFont == "default" and fontOf(true) == ns.Media.TextFont() and fontOf(false) == ns.Media.Font("inter"),
        "name font: the game's font by default, whatever the number font is")
    ns.db.style.textFont = "fira"
    check(fontOf(true) == ns.Media.Font("fira") and fontOf(false) == ns.Media.Font("inter"), "name font: its own choice")
    ns.db.style.textFont = "lsm:Gone"
    check(fontOf(true) == ns.Media.TextFont(), "name font: a font that is gone falls back to the game's")
    ns.db.style.textFont = "default"
    ns.db.style.font = oldFont
    ns.RefreshAll()
    clean("name font")
    ns.UI.ShowPageByKey("appearance")
    local general
    for _, entry in ipairs(ns.UI.Sidebar()) do
        if entry.key == "general" then
            general = entry
        end
    end
    check(general.page and general.page.frame:IsShown() and #general.builds == 3,
        "options: the old Appearance page opens General and Appearance, built from three parts")

    -- The welcome page's map: each part opens its page.
    ns.UI.ShowPageByKey("welcome")
    local welcome = ns.UI.Sidebar()[1]
    local regions = welcome.page.mapRegions
    local keys = {}
    for _, region in ipairs(regions) do
        keys[#keys + 1] = region.key
        check(#region.hots > 0, "welcome map: " .. region.key .. " has a place on the map")
    end
    check(table.concat(keys, " ") == "tracked cooldowns hints omen bars shift trackedbars", "welcome map: the parts")
    regions[5].hots[1]:GetScript("OnEnter")(regions[5].hots[1])
    check(regions[5].hots[1].fill:IsShown() and regions[5].hots[2].fill:IsShown() and regions[5].arrow:IsShown(),
        "welcome map: pointing at a part lights all of it and its label")
    regions[5].hots[1]:GetScript("OnLeave")(regions[5].hots[1])
    check(not regions[5].hots[2].fill:IsShown(), "welcome map: and it goes out again")
    regions[6].label:GetScript("OnClick")(regions[6].label)
    local shown
    for _, entry in ipairs(ns.UI.Sidebar()) do
        if entry.key == "shift" then
            shown = entry.page and entry.page.frame:IsShown()
        end
    end
    check(shown, "welcome map: clicking a part opens its page")

    -- Sections fold (owner, 2026-12-03) and the rest moves up.
    ns.UI.ShowPageByKey("general")
    local page = general.page
    local headers = {}
    for _, item in ipairs(page.items) do
        if item.frame.section then
            headers[#headers + 1] = item
        end
    end
    local function top(frame)
        return frame.__points[1][5]
    end
    local first, second = headers[1], headers[2]
    local inFirst
    for _, item in ipairs(page.items) do
        if item.section == first.frame.section then
            inFirst = inFirst or item
        end
    end
    check(first.frame.section.collapsed and second.frame.section.collapsed and not inFirst.frame:IsShown(),
        "sections: they start folded, the page is a list of its parts")
    check(not welcome.page.items[1].frame.section.collapsed and welcome.page.items[1].frame.section.sign:GetText() == "",
        "sections: the welcome page doesn't fold")
    local secondTop, height = top(second.frame), page.frame:GetHeight()
    first.frame:GetScript("OnClick")(first.frame)
    check(not first.frame.section.collapsed and inFirst.frame:IsShown() and first.frame:IsShown(),
        "sections: a click on its title opens a section")
    check(top(second.frame) < secondTop and page.frame:GetHeight() > height, "sections: what follows moves down")
    first.frame:GetScript("OnClick")(first.frame)
    check(not inFirst.frame:IsShown() and top(second.frame) == secondTop and page.frame:GetHeight() == height,
        "sections: a second click folds it again")
    first.frame:GetScript("OnClick")(first.frame)
    ns.UI.RebuildPage("general")
    local rebuilt
    for _, item in ipairs(general.page.items) do
        if item.frame.section then
            rebuilt = rebuilt or item.frame.section
        end
    end
    check(not rebuilt.collapsed, "sections: a rebuilt page keeps what was opened")

    -- Owner, 2026-12-04: a plain line after each title; "what this is" and EllesmereUI don't fold.
    check(first.frame.about and first.frame.about:GetText() ~= nil and first.frame.about:GetText() ~= "",
        "sections: a line after the title says what the section is for")
    local function firstHeader(key)
        ns.UI.ShowPageByKey(key)
        for _, entry in ipairs(ns.UI.Sidebar()) do
            if entry.key == key then
                for _, item in ipairs(entry.page.items) do
                    if item.frame.section then
                        return item.frame.section
                    end
                end
            end
        end
    end
    for _, key in ipairs({ "tracked", "trackedbars", "integrations", "sounds" }) do
        local section = firstHeader(key)
        check(section and not section.collapsed and section.sign:GetText() == "", "sections: the first part of " .. key .. " doesn't fold")
    end

    -- Closing and opening again starts on the welcome page.
    ns.UI.ShowPageByKey("cooldowns")
    ForeverCatLitterOptions:Hide()
    ns.OpenOptions()
    check(ns.UI.Sidebar()[1].page.frame:IsShown(), "options: opening the window again starts on the welcome page")
    ns.UI.ShowPageByKey("cooldowns")
    ns.OpenOptions()
    local cooldownsShown
    for _, entry in ipairs(ns.UI.Sidebar()) do
        if entry.key == "cooldowns" then
            cooldownsShown = entry.page.frame:IsShown()
        end
    end
    check(cooldownsShown, "options: but not while it is still open")
    clean("options sidebar and map")
    check(SLASH_FOREVERCATLITTER1 == "/miao" and SLASH_FOREVERCATLITTER2 == nil, "the command is /miao")
    SlashCmdList.FOREVERCATLITTER("status")
    SlashCmdList.FOREVERCATLITTER("unlock")
    SlashCmdList.FOREVERCATLITTER("lock")
    SlashCmdList.FOREVERCATLITTER("preview bear")
    SlashCmdList.FOREVERCATLITTER("preview off")
    clean("slash commands")
end
section_10()

local function section_11()
    -- Languages.
    ns.SetLanguage("zhCN")
    check(ns.L["General"] == "常规" and ns.L["Miao Litter"] == "猫砂", "zhCN strings load, addon is named 猫砂")
    check(ns.AuthorName() == "@SOSO财高八抖", "Chinese author name")
    ns.SetLanguage("zhTW")
    check(ns.L["General"] == "一般" and ns.L["Scale"] == "缩放", "zhTW falls back to zhCN")
    ns.SetLanguage("enUS")
    check(ns.L["General"] == "General" and ns.AuthorName() == "@Elspeth", "English is the key; English author name")
    check(ns.Links()[2].url == "https://wowsims.com/forever", "English simulator link")
    check(ns.Links()[4].url == "https://discord.com/invite/classicdruid", "Druid Discord link")
    ns.SetLanguage("zhCN")
    check(ns.Links()[2].url == "https://wowsimscn.com" and ns.Links()[1].note == "野德一站式攻略站", "Chinese simulator link and site note")
    ns.SetLanguage("enUS")
end
section_11()

local function section_12()
    -- Curves refused in combat: the counter keeps the set built before the fight.
    Mock.refuseCurvesInCombat = true
    setForm(1)
    setPower(MANA, 3000, "MANA")
    setCombat(true)
    setPower(MANA, 1500, "MANA")
    check(shownDigit(shift.shiftBadge) == 2, "combat with curve creation refused: pre-built curves still count")
    setCombat(false)
    Mock.refuseCurvesInCombat = false
    clean("curve refusal")
end
section_12()

local function section_13()
    -- A 0.1.0 profile is brought to the 1.0.0 shape.
        local old = { version = 1, profiles = { Default = {
            hud = { order = { "cdTop", "hints", "combo", "primary", "mana", "energy", "cdBottom" } },
            cdTop = { offForm = "dim" }, omen = { glow = true }, hints = { preset = "shred" },
            mana = { height = 9 }, blizzard = { hideEssential = true },
        } } }
        local saved = ForeverCatLitterDB
        ForeverCatLitterDB = old
        ns.InitDatabase()
        local p = old.profiles.Default
        check(old.version == 12 and p.hud.order[2] == "combo" and p.hud.order[4] == "secondary", "migration: block order reset")
        check(p.cdTop.offForm == "hide" and p.omen.sides and not p.omen.glow and p.hints.preset == "auto", "migration: new defaults taken")
        check(p.secondary.height == 9 and p.blizzard == nil, "migration: row height carried over, dead settings dropped")
        -- A 1.0.0 profile: per-row icon behaviour and the second row's master switches.
        old = { version = 2, profiles = { Default = {
            cdTop = { hideReady = true, readyAlpha = 0.5 }, mana = { enabled = false, showIn = { cat = true, bear = true } },
        } } }
        ForeverCatLitterDB = old
        ns.InitDatabase()
        p = old.profiles.Default
        check(old.version == 12 and p.icons.hideReady == true and p.icons.readyAlpha == 0.5, "migration: icon behaviour taken from the top row")
        -- 1.7.3: Prowl and Pounce out of the top row again (owner, 2026-11-21); older saves get none.
        old = { version = 8, profiles = { A = { cdTop = { extra = {} } } } }
        ForeverCatLitterDB = old
        ns.InitDatabase()
        check(#old.profiles.A.cdTop.extra == 0, "migration: a save from before 1.7.1 gets no Prowl or Pounce")
        old = { version = 9, profiles = {
            A = { cdTop = { extra = { 5215, 9005 } } },
            B = { cdTop = { extra = { 9913, 22812, 9827 } }, cdBottom = { extra = { 9005 } } },
        } }
        ForeverCatLitterDB = old
        ns.InitDatabase()
        local a, b = old.profiles.A.cdTop.extra, old.profiles.B.cdTop.extra
        check(#a == 0, "migration: Prowl and Pounce taken out of the top row")
        check(#b == 1 and b[1] == 22812 and old.profiles.B.cdBottom.extra[1] == 9005,
            "migration: other extras and the bottom row are left alone")
        check(p.mana.enabled and not p.mana.showIn.cat and not p.mana.showIn.bear, "migration: mana switched off becomes no form ticked")
        -- 1.7.9: a colour per combo point; the arcs' own width, height and colour (players, 2026-11-23).
        old = { version = 10, profiles = {
            A = { colors = { combo = { 0.1, 0.2, 0.3, 1 }, comboLast = { 0.9, 0.8, 0.7, 1 } }, combo = { useLastColor = true },
                omen = { sideScale = 1.5, glowColor = { 0.5, 0.4, 0.3, 1 } } },
            B = { colors = { combo = { 0.1, 0.2, 0.3, 1 }, comboLast = { 0.9, 0.8, 0.7, 1 } }, combo = { useLastColor = false } },
            C = { colors = { mana = { 0, 0, 1, 1 } } },
        } }
        ForeverCatLitterDB = old
        ns.InitDatabase()
        a, b = old.profiles.A, old.profiles.B
        local c = old.profiles.C
        check(a.colors.combo1[3] == 0.3 and a.colors.combo4[3] == 0.3 and a.colors.combo5[1] == 0.9, "migration: points 1-4 keep the points colour, 5 the fifth's")
        check(a.colors.combo == nil and a.colors.comboLast == nil and a.combo.useLastColor == nil, "migration: the old colour settings are gone")
        check(b.colors.combo5[1] == 0.1, "migration: fifth colour switched off: all five the same")
        check(c.colors.combo1[1] == 0.92 and c.colors.combo5[1] == 1, "migration: untouched colours take the new defaults")
        check(a.omen.sideWidth == 1.5 and a.omen.sideHeight == 1.5 and a.omen.sideScale == nil, "migration: arc size becomes width and height")
        check(a.omen.sideColor[1] == 0.5 and c.omen.sideColor[1] == 0.3, "migration: arcs keep the alert's colour")
        ForeverCatLitterDB = saved
        ns.InitDatabase()
        ns.SelectProfile()
        ns.RefreshAll()
    clean("migration")
end
section_13()

local function section_14()
    -- Welcome (first login, nothing to turn off): once per account.
    ns.global.welcomed = nil
    Mock.Fire("PLAYER_ENTERING_WORLD")
    Mock.Advance(4)
    check(ForeverCatLitterWelcome and ForeverCatLitterWelcome:IsShown(), "welcome: shown on the first login")
    check(ForeverCatLitterWelcome.body:GetText():find("SharedMedia", 1, true) ~= nil, "welcome: carries the SharedMedia tip")
    local openButton = ForeverCatLitterWelcome.rows[1].button
    openButton:GetScript("OnClick")(openButton)
    check(ns.global.welcomed and not ForeverCatLitterWelcome:IsShown() and ForeverCatLitterOptions and ForeverCatLitterOptions:IsShown(),
        "welcome: opens the settings and is remembered")
    ForeverCatLitterOptions:Hide()
    Mock.Fire("PLAYER_ENTERING_WORLD")
    Mock.Advance(4)
    check(not ForeverCatLitterWelcome:IsShown(), "welcome: not shown again")

    -- Onboarding: one prompt, everything for this character only.
    local function prompt()
        Mock.Fire("PLAYER_ENTERING_WORLD")
        Mock.Advance(4)
        return ForeverCatLitterOnboarding and ForeverCatLitterOnboarding:IsShown()
    end
    local function click(index)
        local button = ForeverCatLitterOnboarding.rows[index].button
        button:GetScript("OnClick")(button)
        Mock.Advance(0.1)
    end
    check(not prompt(), "onboarding: nothing to turn off, no prompt")

    -- The usual case: the game's display and EllesmereUI's Cooldown Manager and Resource Bars on.
    state.installed.EllesmereUICooldownManager, state.installed.EllesmereUIResourceBars = true, true
    state.addons.EllesmereUICooldownManager, state.addons.EllesmereUIResourceBars = true, true
    state.cvars.cooldownViewerEnabled = true
    ns.db.cdTop.enabled, ns.db.cdBottom.enabled = true, true
    setCombat(true)
    check(not prompt(), "onboarding: never in combat")
    setCombat(false)
    Mock.Advance(0.1)
    check(ForeverCatLitterOnboarding and ForeverCatLitterOnboarding:IsShown(), "onboarding: asks once combat ends")
    local body = ForeverCatLitterOnboarding.body:GetText()
    check(body:find("EllesmereUI Cooldown Manager", 1, true) and body:find("EllesmereUI Resource Bars", 1, true)
        and body:find("game's own Cooldown Manager", 1, true), "onboarding: lists all three")
    click(2) -- not now
    check(not ForeverCatLitterOnboarding:IsShown() and ns.db.onboarding == "ask", "onboarding: not now closes and asks later")
    click(1) -- confirm (the button works even with the dialog hidden)
    local tester = Mock.addonState.EllesmereUICooldownManager
    check(tester.Tester == false and tester["0"] == nil, "onboarding: EllesmereUI CDM off for this character only")
    check(Mock.addonState.EllesmereUIResourceBars.Tester == false and Mock.addonsSaved and Mock.reloaded,
        "onboarding: Resource Bars off too, list saved, interface reloaded")
    check(ns.db.onboarding == "done" and ns.db.native.hide, "onboarding: remembered; the game's display will be hidden")

    -- After the reload EllesmereUI's parts are gone: the game's display is switched off here and
    -- put back at logout.
    state.addons.EllesmereUICooldownManager, state.addons.EllesmereUIResourceBars = false, false
    Mock.Fire("PLAYER_ENTERING_WORLD")
    Mock.Advance(4)
    check(state.cvars.cooldownViewerEnabled == false and ns.global.nativeRestore.Tester, "native: hidden on this druid, noted for this character")
    check(not ForeverCatLitterOnboarding:IsShown(), "onboarding: nothing left to ask")
    Mock.Fire("PLAYER_LOGOUT")
    check(state.cvars.cooldownViewerEnabled == true and ns.global.nativeRestore.Tester == nil, "native: put back at logout")
    -- A flag another character left behind (its session ended without a logout) is not acted on here.
    ns.global.nativeRestore.Someone = true
    state.cvars.cooldownViewerEnabled = false
    ns.db.native.hide = false
    Mock.Fire("PLAYER_LOGOUT")
    check(state.cvars.cooldownViewerEnabled == false, "native: another character's flag never switches this one's display")
    ns.global.nativeRestore.Someone = nil
    state.cvars.cooldownViewerEnabled = true
    ns.db.native.hide = true
    Mock.Fire("PLAYER_ENTERING_WORLD")
    Mock.Advance(4)
    check(state.cvars.cooldownViewerEnabled == false, "native: hidden again on the next login")
    check(ns.SetNativeHidden(false) and state.cvars.cooldownViewerEnabled == true, "native: the Cooldowns page switch shows it again")
    ns.SetNativeHidden(true)
    setCombat(true)
    state.cvars.cooldownViewerEnabled = true
    ns.ApplyNativeHide()
    check(state.cvars.cooldownViewerEnabled == true, "native: never switched in combat")
    setCombat(false)
    check(state.cvars.cooldownViewerEnabled == false, "native: switched once combat ends")

    -- "Keep them, don't ask"
    ns.db.onboarding, ns.db.native.hide = "ask", false
    Mock.Fire("PLAYER_LOGOUT")
    ForeverCatLitterOnboarding:Hide()
    check(#ns.OverlappingDisplays() == 1, "onboarding: the game's display counts again once not hidden")
    ns.ShowOnboarding()
    click(3)
    check(ns.db.onboarding == "never" and not ForeverCatLitterOnboarding:IsShown(), "onboarding: never is remembered")

    -- EllesmereUI page switches: this character only.
    state.addons.EllesmereUICooldownManager = true
    check(ns.SetAddonHere("EllesmereUICooldownManager", true) and ns.AddonOnHere("EllesmereUICooldownManager"),
        "parts: switched back on for this character")
    check(ns.AddonOnHere("NotInstalled") == nil, "parts: an addon that isn't installed offers no switch")
    ns.OpenOptions("integrations")
    ns.UI.RebuildPage("integrations")
    state.addons.EllesmereUICooldownManager = false
    ns.db.onboarding = "never"
    clean("onboarding")
    -- Setup reminder: known hint abilities missing from the Cooldown Manager.
    local saved = state.cdm
    state.cdm = { essential = { 1322605, 1079 }, utility = {} }
    -- What the Cooldown Manager can track: Rip, Rake, Shifting Power; not Ferocious Bite (instant).
    state.cdmCatalogue = { essential = { 1322605, 1079, 1822 }, utility = {} }
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    local missing = ns.MissingTrackedSpells()
    local text = missing and table.concat(missing, ",") or "nil"
    check(missing and #missing > 0 and not text:find("Spell 1079", 1, true) and text:find("Spell 1822", 1, true) ~= nil,
        "setup: Rake known and untracked is listed, Rip tracked is not (" .. text .. ")")
    check(not text:find("Spell 22568", 1, true), "setup: Ferocious Bite can't be tracked, so it is never asked for")
    Mock.Fire("PLAYER_ENTERING_WORLD")
    Mock.Advance(4)
    check(ForeverCatLitterSetup and ForeverCatLitterSetup:IsShown() and ForeverCatLitterSetup.body:GetText():find("Spell 1822", 1, true) ~= nil,
        "setup: reminder shown with the missing abilities")
    local first = ForeverCatLitterSetup.rows[1].button.__points[1]
    check(first and -first[5] > 60 + ForeverCatLitterSetup.body:GetStringHeight(), "setup: buttons sit below the text")
    local button = ForeverCatLitterSetup.rows[3].button
    button:GetScript("OnClick")(button)
    check(ns.db.native.setupReminder == false and not ForeverCatLitterSetup:IsShown(), "setup: don't remind me is remembered")
    ns.db.native.setupReminder = true
    state.cdm = saved
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    ns.OpenOptions("cooldowns")
    ns.UI.RebuildPage("cooldowns")
    clean("setup reminder")
end
section_14()

local function section_cast_sounds()
    -- Cast sounds.
    local played = {}
    PlaySoundFile = function(path, channel)
        played[#played + 1] = path .. "|" .. tostring(channel)
        return true, 1
    end
    local Sounds = ns.modules.CastSounds
    check(Sounds.NormalizePath([[C:\Games\World of Warcraft\_forever_\Interface\AddOns\MiaoSounds\rip.ogg]]) == [[Interface\AddOns\MiaoSounds\rip.ogg]],
        "sounds: a full Windows path is cut down to the part from Interface")
    check(Sounds.NormalizePath(' "Interface/AddOns/MiaoSounds/a.wav" ') == [[Interface\AddOns\MiaoSounds\a.wav]],
        "sounds: forward slashes and quotes are cleaned")
    check(Sounds.CheckPath("x.flac") == "extension" and Sounds.CheckPath("x.OGG") == "ok" and Sounds.CheckPath("x.mp3") == "ok"
        and Sounds.CheckPath("x.wav") == "ok" and Sounds.CheckPath("") == "empty", "sounds: .ogg, .wav and .mp3 only")

    state.names[1079], state.names[9896] = "Rip", "Rip"
    state.names[5185] = "Healing Touch"
    state.known[9896] = true
    ns.db.sounds.rules = {
        { enabled = true, spell = 1079, path = [[Interface\AddOns\MiaoSounds\rip.ogg]], when = "success", channel = "SFX", note = "rip" },
        { enabled = true, spell = 5185, path = [[Interface\AddOns\MiaoSounds\ht.wav]], when = "start", channel = "Master", note = "" },
        { enabled = false, spell = 1079, path = [[Interface\AddOns\MiaoSounds\off.ogg]], when = "success", channel = "Master", note = "" },
        { enabled = true, spell = 1079, path = [[Interface\AddOns\MiaoSounds\bad.flac]], when = "success", channel = "Master", note = "" },
    }
    ns.RefreshAll()
    setCombat(true)
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid-1", 9896)
    check(#played == 1 and played[1] == [[Interface\AddOns\MiaoSounds\rip.ogg|SFX]],
        "sounds: a higher rank of Rip plays Rip's sound, on its channel, in combat (" .. tostring(played[1]) .. ")")
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid-1", 9896)
    check(#played == 1, "sounds: the same rule does not play twice in the same moment")
    Mock.Advance(0.5)
    Mock.Fire("UNIT_SPELLCAST_START", "player", "guid-2", 1079)
    check(#played == 1, "sounds: a success rule ignores the cast start")
    Mock.Fire("UNIT_SPELLCAST_START", "player", "guid-3", 5185)
    check(#played == 2 and played[2]:find("ht.wav", 1, true), "sounds: a start rule plays on cast start")
    Mock.Advance(0.5)
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid-4", Mock.Secret(1079))
    check(#played == 2, "sounds: a secret spell ID is ignored")
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid-5", 5221)
    check(#played == 2, "sounds: other spells play nothing")
    ns.db.sounds.enabled = false
    ns.RefreshAll()
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid-6", 1079)
    check(#played == 2, "sounds: the master switch turns every sound off")
    ns.db.sounds.enabled = true
    ns.RefreshAll()

    -- Owner, 2026-12-04: when a cooldown is ready, and when the target starts casting.
    local keep, playedBefore, targetBefore = ns.db.sounds.rules, played, state.target
    played = {}
    state.names[99001] = "Test Ready Spell"
    state.known[99001] = true
    ns.db.sounds.rules = {
        { enabled = true, spell = 99001, path = [[Interface\AddOns\MiaoSounds\ready.ogg]], when = "ready", channel = "Master", note = "" },
        { enabled = true, spell = 0, path = [[Interface\AddOns\MiaoSounds\kick.ogg]], when = "target", channel = "Master", note = "" },
    }
    ns.RefreshAll()
    state.cooldowns[99001] = { isActive = true, isOnGCD = true }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    state.cooldowns[99001] = { isActive = false }
    Mock.Advance(0.3)
    check(#played == 0, "sounds: the global cooldown ending is not a cooldown being ready")
    state.cooldowns[99001] = { isActive = true, isOnGCD = false }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    Mock.Advance(1)
    check(#played == 0, "sounds: nothing while the cooldown runs")
    state.cooldowns[99001] = { isActive = false }
    Mock.Advance(0.3)
    check(#played == 1 and played[1]:find("ready.ogg", 1, true), "sounds: the cooldown is ready, in combat")
    Mock.Advance(1)
    check(#played == 1, "sounds: once per cooldown")
    state.target = true
    Mock.Fire("UNIT_SPELLCAST_START", "target", "guid-7", Mock.Secret(12345))
    check(#played == 2 and played[2]:find("kick.ogg", 1, true), "sounds: a hostile target starts casting, its spell secret")
    Mock.Advance(0.5)
    state.target = false
    Mock.Fire("UNIT_SPELLCAST_START", "target", "guid-8", 12345)
    check(#played == 2, "sounds: not for a target you can't attack")
    Mock.Advance(0.5)
    Mock.Fire("UNIT_SPELLCAST_START", "player", "guid-9", 99001)
    check(#played == 2, "sounds: your own casts are not the target's")
    ns.db.sounds.rules, played = keep, playedBefore
    state.cooldowns[99001], state.known[99001], state.names[99001], state.target = nil, nil, nil, targetBefore
    ns.RefreshAll()
    setCombat(false)
    clean("cast sounds")

    -- The page lists the rules and is rebuilt when the list changes.
    ns.OpenOptions("sounds")
    ns.UI.RebuildPage("sounds")
    table.insert(ns.db.sounds.rules, Sounds.NewRule())
    ns.db.sounds.rules[#ns.db.sounds.rules].when = "target"
    ns.UI.RebuildPage("sounds")
    local soundHeaders = 0
    for _, entry in ipairs(ns.UI.Sidebar()) do
        if entry.key == "sounds" then
            for _, item in ipairs(entry.page.items) do
                if item.frame.section and item.frame.section.id == "sound" .. #ns.db.sounds.rules then
                    soundHeaders = soundHeaders + 1
                end
            end
        end
    end
    check(soundHeaders == 1, "sounds: each added sound has its own section, kept by its place in the list")
    check(#Sounds.SpellChoices() > 5, "sounds: the spell list offers the spells this druid knows")
    clean("cast sounds page")

    -- Rules survive export and import.
    local text = ns.ExportProfile()
    ns.db.sounds.rules = {}
    check(ns.ImportProfile(text) and #ns.db.sounds.rules == 5 and ns.db.sounds.rules[1].note == "rip"
        and ns.db.sounds.rules[1].channel == "SFX", "sounds: rules come back through export and import")
    clean("cast sounds import")
end
section_cast_sounds()

local function section_bear_moonkin()
    -- Bear and moonkin hints, the elemental X and icon shapes.
    setCombat(false)
    local HF = ns.modules.HintsForms
    for _, id in ipairs({ 407995, 1238069, 1238070 }) do state.names[id] = "Primal Bite" end
    for _, id in ipairs({ 1328617, 1235827 }) do state.names[id] = "Lacerate" end
    state.known[22842] = true
    state.costs[407995] = { { type = RAGE, cost = 15 } }
    state.known[1235827] = true -- Lacerate: Enrage is for when rage is short of it
    state.costs[1235827] = { { type = RAGE, cost = 15 } }
    state.cdm = { essential = { 1322605, 1079, 1822, 22568, 407995, 2912, 22812 }, utility = { 1850, 5229, 29166, 6807, 22842 } }
    ns.db.cdTop.enabled, ns.db.cdBottom.enabled = true, true
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    check(ns.db.hints.bear.enrage == false and ns.db.hints.bear.maulRage == 0, "bear: Enrage hint off and no Maul floor by default (upstream PR 1256)")
    ns.db.hints.bear.enrage = true -- the player's own choice: the hint itself still works
    setForm(8)
    local defs = HF.defs
    check(defs.primalBite.frame.icon ~= nil and defs.primalBite.frame.icon == cooldowns.FindIcon("Primal Bite"), "bear: Primal Bite ring on its icon")
    check(defs.maul.frame.icon ~= nil and defs.enrage.frame.icon ~= nil and defs.frenzied.frame.icon ~= nil, "bear: Maul, Enrage, Frenzied Regeneration rings attached")
    check(defs.innervate.frame.icon == nil and defs.biteNotThere == nil, "bear: no moonkin rings in Bear Form")
    check(HF.ticks.maul:IsShown() and HF.ticks.primalBite:IsShown(), "bear: Maul and Primal Bite marks on the rage bar")
    local maulMark = defs.maul.frame:GetRegions()
    state.target = true
    Mock.Fire("PLAYER_TARGET_CHANGED")
    setCombat(true)
    setPower(RAGE, 10, "RAGE")
    check(alphaOf(defs.primalBite.frame.ring) == 0 and alphaOf(defs.enrage.frame.ring) == 1, "bear: 10 rage: Enrage lit, Primal Bite dark")
    check(alphaOf(defs.maul.frame.ring) == 0, "bear: 10 rage: Maul dark")
    setPower(RAGE, 25, "RAGE")
    check(alphaOf(defs.primalBite.frame.ring) == 1 and alphaOf(defs.enrage.frame.ring) == 0, "bear: 25 rage: Primal Bite lit")
    check(alphaOf(defs.maul.frame.ring) == 0 and HF.MaulRage() == 30, "bear: Primal Bite ready keeps rage for it (Maul at 30)")
    setPower(RAGE, 31, "RAGE")
    check(alphaOf(defs.maul.frame.ring) == 1 and not maulMark:IsShown(), "bear: unqueued Maul lit at 31 rage")
    state.currentSpell = 6808
    Mock.Fire("ACTIONBAR_UPDATE_STATE")
    check(maulMark:IsVisible() and alphaOf(defs.maul.frame.ring) == 0, "bear: a queued Maul rank replaces the border with a check")
    setPower(RAGE, 5, "RAGE")
    check(maulMark:IsVisible(), "bear: the check remains when rage falls below the queue threshold")
    -- The check and the border have a switch each (owner, 2026-12-24).
    ns.db.hints.bear.maulQueued = false
    ns.RefreshAll()
    check(not maulMark:IsShown() and alphaOf(defs.maul.frame.ring) == 0, "bear: check switched off: nothing on a queued Maul")
    ns.db.hints.bear.maulQueued, ns.db.hints.bear.maul = true, false
    ns.RefreshAll()
    check(maulMark:IsVisible(), "bear: the check works with the border switched off")
    state.currentSpell = nil
    Mock.Fire("ACTIONBAR_UPDATE_STATE")
    setPower(RAGE, 60, "RAGE")
    check(not maulMark:IsShown() and alphaOf(defs.maul.frame.ring) == 0, "bear: border switched off: dark with rage to spare")
    ns.db.hints.bear.maul = true
    state.currentSpell = 6808
    ns.RefreshAll()
    Mock.Fire("ACTIONBAR_UPDATE_STATE")
    setPower(RAGE, 5, "RAGE")
    state.targetDead = true
    Mock.Fire("UNIT_FLAGS", "target")
    check(not maulMark:IsVisible() and not defs.maul.frame:IsShown(), "bear: neither Maul indicator on a dead target")
    state.targetDead = nil
    state.currentSpell = nil
    Mock.Fire("PLAYER_TARGET_CHANGED")
    setPower(RAGE, 31, "RAGE")
    check(not maulMark:IsShown() and alphaOf(defs.maul.frame.ring) == 1, "bear: recommendation returns after Maul is unqueued")
    state.target = false
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(not defs.maul.frame:IsShown(), "bear: no Maul recommendation without a target")
    state.cooldowns[407995] = { isActive = true, isOnGCD = false }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    Mock.Advance(0.05)
    check(not defs.primalBite.frame:IsShown() and HF.MaulRage() == 15, "bear: Primal Bite on cooldown: its ring goes, Maul back to its cost")
    ns.db.hints.bear.maulRage = 40
    check(HF.MaulRage() == 40, "bear: the player's own Maul floor still counts")
    ns.db.hints.bear.maulRage = 0
    state.cooldowns[407995] = nil
    state.health = 28
    Mock.Fire("UNIT_HEALTH", "player")
    check(alphaOf(defs.frenzied.frame.ring) == 1, "bear: Frenzied Regeneration lit at 28% health")
    state.health = 29
    Mock.Fire("UNIT_HEALTH", "player")
    check(alphaOf(defs.frenzied.frame.ring) == 0, "bear: Frenzied Regeneration dark at 29% health")
    ns.db.hints.bear.enrage = false
    state.health = 100
    Mock.Fire("UNIT_HEALTH", "player")
    check(alphaOf(defs.frenzied.frame.ring) == 0, "bear: Frenzied Regeneration dark at full health")
    clean("bear hints")
    setCombat(false)

    -- Elemental target: an X over Rip and Rake.
    setForm(1)
    state.target = true
    state.creatureType = { "Elemental", 4 }
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(hints.immune.rip:IsShown() and hints.immune.rake:IsShown() and hints.immune.rip.question:IsShown(), "cat: elemental target: a ? on Rip and Rake")
    state.creatureType = { "Elemental" } -- no type ID: compared by name
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(hints.immune.rip:IsShown(), "cat: elemental recognised by its name")
    state.creatureType = { "Undead", 6 }
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(hints.immune.rip:IsShown(), "cat: undead target: X")
    state.creatureType = { "机械" }
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(hints.immune.rake:IsShown(), "cat: mechanical (Chinese name, no ID): X")
    ns.db.hints.immuneMechanical = false
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(not hints.immune.rake:IsShown(), "cat: mechanical switched off: no X")
    ns.db.hints.immuneMechanical = true
    state.creatureType = { "Beast", 1 }
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(not hints.immune.rip:IsShown() and not hints.immune.rake:IsShown(), "cat: beast target: no X")
    state.cdm.essential[#state.cdm.essential + 1] = 1235827
    state.known[1235827] = true
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    state.creatureType = { "Elemental", 4 }
    setForm(8)
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(hints.immune.lacerate:IsShown() and not hints.immune.rip:IsShown(), "bear: elemental target: X on Lacerate")
    check(hints.debuffs.lacerate.anchoredTo == cooldowns.FindIcon("Lacerate"), "bear: Lacerate timer on its icon")
    check(hints.debuffs.lacerate.container.__button.__stacks ~= nil, "bear: Lacerate timer shows its stacks too")
    check(hints.debuffs.rip.container.__button.__stacks ~= nil, "every aura timer gets a stack count")
    ns.db.hints.showStacks = false
    check(hints.NeedsReload(), "stacks switch asks for a reload (buttons are fixed after setup)")
    ns.db.hints.showStacks = true
    state.creatureType = nil
    -- Faerie Fire: its time left on the target in Bear and in Cat Form (player report 2026-11-18).
    setCombat(false)
    state.cdm.utility[#state.cdm.utility + 1] = 770
    state.known[770] = true
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    local ffIcon = hints.FindIcon(ns.GameData.ranks.FaerieFire)
    check(ffIcon ~= nil and hints.debuffs.faerieFire.anchoredTo == ffIcon and hints.debuffs.faerieFire.holder:IsShown(),
        "bear: Faerie Fire timer on its icon")
    setForm(1)
    Mock.Advance(0.3)
    check(hints.debuffs.faerieFire.anchoredTo == hints.FindIcon(ns.GameData.ranks.FaerieFire)
        and hints.debuffs.faerieFire.holder:IsShown(), "cat: Faerie Fire timer on its icon too")
    ns.db.hints.faerieFireIn.cat = false
    ns.RefreshAll()
    Mock.Advance(0.1)
    check(not hints.debuffs.faerieFire.holder:IsShown(), "cat: Faerie Fire timer has its own switch")
    ns.db.hints.faerieFireIn.cat = true
    ns.RefreshAll()
    -- Player report, 2026-12-29: its cooldown number and its time left were on top of each other.
    do
        Mock.Advance(0.1)
        local icon = hints.FindIcon(ns.GameData.ranks.FaerieFire)
        local text = icon.cooldown:GetCountdownFontString()
        local _, own = text:GetFont()
        check(ns.db.hints.faerieFireCooldown == "CENTER" and text:GetParent() == icon.cooldown and not icon.fclNumbers,
            "Faerie Fire: cooldown number untouched by default")
        ns.db.hints.faerieFireCooldown = "BOTTOM"
        ns.RefreshAll()
        Mock.Advance(0.1)
        local _, small = text:GetFont()
        check(text:GetParent() == icon.numberFrame and icon.numberFrame:GetParent() == icon.cooldown and small <= own,
            "Faerie Fire: cooldown number at the bottom, inside the cooldown")
        ns.RefreshAll()
        Mock.Advance(0.1)
        check(icon.fclNumbers == "BOTTOM" and text:GetParent() == icon.numberFrame, "Faerie Fire: it stays there after a rebuild")
        ns.db.hints.faerieFireIn.cat = false
        ns.RefreshAll()
        Mock.Advance(0.1)
        local _, back = text:GetFont()
        check(text:GetParent() == icon.cooldown and back == own, "Faerie Fire: back in the middle without the timer")
        ns.db.hints.faerieFireIn.cat = true
        ns.db.hints.faerieFireCooldown = "HIDE"
        ns.RefreshAll()
        Mock.Advance(0.1)
        check(icon.cooldown.__hideNumbers == true, "Faerie Fire: cooldown number hidden")
        ns.db.hints.faerieFireCooldown = "CENTER"
        ns.RefreshAll()
        Mock.Advance(0.1)
        check(not icon.cooldown.__hideNumbers and text:GetParent() == icon.cooldown, "Faerie Fire: and shown again")
    end
    -- Caster and Travel Form have no hints of their own, Faerie Fire's timer still shows there.
    for _, form in ipairs({ false, 3, 31 }) do
        setForm(form or nil)
        Mock.Advance(0.3)
        check(hints.debuffs.faerieFire.holder:IsVisible() and hints.debuffs.faerieFire.anchoredTo == hints.FindIcon(ns.GameData.ranks.FaerieFire),
            "Faerie Fire timer in form " .. tostring(form))
    end
    ns.db.hints.faerieFireIn.caster = false
    setForm(nil)
    ns.RefreshAll()
    Mock.Advance(0.1)
    check(not hints.debuffs.faerieFire.holder:IsShown(), "caster: Faerie Fire timer has its own switch")
    ns.db.hints.faerieFireIn.caster = true
    ns.db.hints.bear.enabled = false
    setForm(8)
    Mock.Advance(0.3)
    -- Timers are basic monitoring, not rotation hints (owner, 2026-11-21): a form's hint switch
    -- leaves them alone; each timer has its own switch.
    check(hints.debuffs.faerieFire.holder:IsShown() and hints.debuffs.lacerate.holder:IsShown(),
        "bear: hints off keeps the Faerie Fire and Lacerate timers")
    ns.db.hints.bear.enabled = true
    ns.db.hints.enabled = false
    setForm(1)
    ns.RefreshAll()
    Mock.Advance(0.3)
    check(hints.debuffs.rip.holder:IsShown() and hints.debuffs.rake.holder:IsShown()
        and hints.debuffs.faerieFire.holder:IsShown(), "cat: hints off keeps the Rip, Rake and Faerie Fire timers")
    check(not hints.debuffs.lacerate.holder:IsShown(), "cat: no Lacerate timer in Cat Form")
    ns.db.hints.showRip = false
    ns.RefreshAll()
    check(not hints.debuffs.rip.holder:IsShown() and hints.debuffs.rake.holder:IsShown(), "cat: Rip's own switch turns its timer off")
    ns.db.hints.showRip = true
    ns.db.hints.enabled = true
    ns.db.hints.moonkin.enabled = false
    setForm(31)
    ns.RefreshAll()
    Mock.Advance(0.3)
    check(not hints.debuffs.eclipse.holder:IsShown(), "moonkin: Eclipse's border is a hint and goes with the hint switch")
    ns.db.hints.moonkin.enabled = true
    ns.RefreshAll()
    setCombat(true)
    setForm(1)
    clean("bleed immunity")

    -- Moonkin.
    state.known[24858] = true
    setForm(31)
    check(ns.Forms.kind == "moonkin", "moonkin form detected")
    check(defs.innervate.frame.icon ~= nil and defs.primalBite.frame.icon == nil, "moonkin: Innervate ring attached, bear rings gone")
    check(hints.debuffs.eclipse.container ~= nil and hints.debuffs.eclipse.anchoredTo == cooldowns.FindIcon("Spell 2912"), "moonkin: Eclipse border built on Starfire")
    check(HF.ticks.innervate:IsShown(), "moonkin: Innervate mark on the mana bar")
    setCombat(true)
    setPower(MANA, 5000, "MANA")
    check(alphaOf(defs.innervate.frame.ring) == 0, "moonkin: Innervate dark at 62% mana")
    setPower(MANA, 3000, "MANA")
    check(alphaOf(defs.innervate.frame.ring) == 1, "moonkin: Innervate lit at 37% mana")
    clean("moonkin hints")
    setCombat(false)
    setPower(MANA, 5000, "MANA")

    -- The aura timers' swipe takes the icon shape they were built with (player report,
    -- 2026-11-25: round icons kept a square swipe). Built square here: a plain swipe.
    local auraSwipes, plainSwipes = 0, 0
    for _, frame in ipairs(Mock.frames) do
        if frame.__kind == "Cooldown" and frame.__parent and frame.__parent.__kind == "AuraButton" then
            auraSwipes = auraSwipes + 1
            if frame.__swipe == ns.Media.WHITE and frame.__circular == false then
                plainSwipes = plainSwipes + 1
            end
        end
    end
    check(auraSwipes > 0 and plainSwipes == auraSwipes, "icons: aura timer swipes take the shape they were built with")

    -- Icon shapes.
    ns.db.icons.shape = "circle"
    ns.db.icons.overlay = "both"
    ns.RefreshAll()
    local icon = cooldowns.rows.cdTop.icons[1]
    check(icon.fclPlate:IsShown() and icon.texture.__masks[icon.fclMask], "icons: circle masks the icon and shows the border plate")
    check(icon.fclShade:IsShown() and icon.fclGloss:IsShown(), "icons: shade and gloss overlays")
    check(shift.shiftBadge.fclFill:IsShown() and shift.shiftBadge.icon.__masks[shift.shiftBadge.fclMask], "icons: the shapeshift counter takes the circle too")
    check(tostring(defs.innervate.frame.ring.texture:GetTexture()):find("hint_ring_circle", 1, true) ~= nil, "icons: hint rings follow the circle shape")
    check(hints.NeedsReload(), "icons: aura timers built square ask for a reload")
    ns.db.icons.shape, ns.db.icons.overlay = "square", "none"
    ns.RefreshAll()
    check(not icon.fclPlate:IsShown() and not icon.fclGloss:IsShown() and not (icon.texture.__masks or {})[icon.fclMask], "icons: back to square")
    ns.OpenOptions("hints")
    ns.UI.RebuildPage("hints")
    ns.OpenOptions("cooldowns")
    ns.UI.RebuildPage("cooldowns")
    clean("icon shapes")
    setForm(1)
end
section_bear_moonkin()

local function section_game_data()
    -- Core/GameData.lua (generated from wowsims) feeds the presets, defaults and spell lookups.
    local GD = ns.GameData
    check(type(GD) == "table" and GD.source:find("forever", 1, true) ~= nil, "game data: generated file loaded")
    check(ns.HINT_PRESETS == GD.cat and GD.cat.shred.bite4 > 0 and GD.cat.claw.power > 0, "game data: cat presets come from the APL")
    check(ns.DEFAULTS.hints.bear.frenziedHealth == GD.bear.frenziedHealth and ns.DEFAULTS.hints.moonkin.innervateMana == GD.moonkin.innervateMana,
        "game data: bear and moonkin defaults come from the APL")
    -- Upstream PR 1256 (head 829fd7932d): the numbers the hints take from it.
    check(GD.cat.shred.bite4 == 65 and GD.cat.shred.ripWindow == 4 and GD.cat.claw.bite4 == 75 and GD.cat.claw.ripWindow == 4
        and GD.cat.shred.power == 53 and GD.cat.shred.bite5 == 60 and GD.cat.shred.bite4cc == 45 and GD.bear.frenziedHealth == 28
        and GD.bear.barkskinHealth == 60 and GD.moonkin.innervateMana == 40, "game data: numbers of upstream PR 1256")
    local ok = true
    for name, ranks in pairs(GD.ranks) do
        if type(ranks) ~= "table" or #ranks == 0 then
            ok = false
            print("no ranks for " .. name)
        end
    end
    check(ok and GD.ranks.Rip[1] == 1079, "game data: every spell has its ranks")
end
section_game_data()

local function section_position()
    -- Changing an option must not move a HUD that something else placed (EllesmereUI anchors).
    local hud = ns.hud
    hud:ClearAllPoints()
    hud:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 321, -123) -- placed by another mover
    local placed = anchor(hud)
    ns.db.style.borderSize = 2
    ns.RefreshAll()
    check(anchor(hud) == placed, "position: an option change leaves the HUD where it was put")
    ns.db.style.borderSize = 1
    ns.db.hud.x = ns.db.hud.x + 10
    ns.RefreshAll()
    check(anchor(hud) ~= placed and hud.__points[1][4] == ns.db.hud.x, "position: changing the position settings moves it")
    ns.db.hud.x = ns.db.hud.x - 10
    ns.RefreshAll()

    -- EllesmereUI's unlock mode works in UIParent units; the HUD's own offsets are scaled.
    local element
    EllesmereUI = {
        MakeUnlockElement = function(opts) return opts end,
        RegisterUnlockElements = function(_, list) element = list[1] end,
        IsUnlockModeActive = function() return EllesmereUI.active end,
        active = true,
    }
    ns.db.ellesmere.unlock = true
    ns.db.hud.scale = 2
    ns.RefreshAll()
    check(element ~= nil, "position: registered with EllesmereUI's unlock mode")
    if element then
        element.savePos("ForeverCatLitter_HUD", "CENTER", "CENTER", 100, -300)
        check(ns.db.hud.x == 50 and ns.db.hud.y == -150, "position: EllesmereUI's offsets saved in the HUD's own units")
        local pos = element.loadPos("ForeverCatLitter_HUD")
        check(pos.x == 100 and pos.y == -300, "position: and handed back in EllesmereUI's units")
        -- Outside its unlock mode (its layouts re-applied at login / loading screens) it can't
        -- move the HUD back (ShiFty, 2026-11-25).
        EllesmereUI.active = false
        element.savePos("ForeverCatLitter_HUD", "CENTER", "CENTER", 0, -340)
        element.clearPos("ForeverCatLitter_HUD")
        check(ns.db.hud.x == 50 and ns.db.hud.y == -150, "position: EllesmereUI can't write it outside its unlock mode")
    end
    EllesmereUI = nil

    -- Logout / reload keeps where the HUD really is, even if something else moved it.
    ns.db.hud.scale = 1
    ns.RefreshAll()
    local hud2 = ns.hud
    hud2.GetCenter = function() return 960 + 200, 540 - 100 end
    local uiCenter = UIParent.GetCenter
    UIParent.GetCenter = function() return 960, 540 end
    Mock.Fire("PLAYER_LOGOUT")
    check(ns.db.hud.x == 200 and ns.db.hud.y == -100, "position: logout stores where the HUD actually is")
    hud2.GetCenter, UIParent.GetCenter = nil, uiCenter
    ns.db.hud.scale, ns.db.hud.x, ns.db.hud.y = 1, 0, -170
    ns.RefreshAll()
    clean("position")
end
section_position()

local function section_health_travel_shift()
    -- Health bar: off by default; on, it is a fixed-height block that never moves with the form.
    local HB = ns.modules.HealthBar
    setForm(1)
    check(not ns.db.health.enabled and not HB.frame:IsShown(), "health: off by default")
    ns.db.health.enabled, ns.db.health.text = true, "both"
    ns.RefreshAll()
    Mock.Advance(0.05)
    check(HB.frame:IsShown() and HB.frame:GetHeight() == ns.db.health.height, "health: shown when switched on")
    local order = ns.modules.Layout.Order()
    local at = {}
    for index, key in ipairs(order) do at[key] = index end
    check(at.health == at.secondary + 1, "health: sits under the second row by default")
    local catPlace = anchor(HB.frame)
    setForm(8)
    check(anchor(HB.frame) == catPlace, "health: does not move on a shapeshift")
    setCombat(true)
    state.healthValue = 4000
    Mock.Fire("UNIT_HEALTH", "player")
    check(issecretvalue(HB.bar:GetValue()) and HB.text:GetText() ~= "", "health: secret health reaches the bar and the text")
    setCombat(false)
    state.healthValue = nil
    -- 2026-12-23: a low bar (5-7) still shows its text, as the option says.
    ns.db.health.height = 6
    ns.RefreshAll()
    check(HB.text:GetText() ~= "", "health: text shown on a bar 6 high")
    ns.db.health.height = 4
    ns.RefreshAll()
    check(HB.text:GetText() == "", "health: no text below a height of 5")
    ns.db.health.height = 8
    ns.RefreshAll()
    -- An order saved before the health bar existed gets it in its default place.
    ns.db.hud.order = { "cdTop", "combo", "primary", "secondary", "cdBottom" }
    order = ns.modules.Layout.Order()
    check(order[1] == "buffs" and order[6] == "health" and order[7] == "swing" and order[8] == "cdBottom",
        "health, swing: added after the second row to an old order; the tracked buffs line on top")
    ns.db.health.enabled, ns.db.health.text = false, "none"
    ns.RefreshAll()
    clean("health bar")

    -- Background energy in Travel Form, by default.
    check(ns.DEFAULTS.energy.showIn.travel == true, "travel: background energy on by default")
    setForm(3)
    check(ns.Forms.kind == "travel" and bars.energy:IsShown(), "travel: background energy shown")
    setForm(1)

    -- Shapeshift cost: a cheaper or free shift is picked up when the buff or gear changes it.
    setForm(nil)
    local shiftSpell = shift.shiftBadge.spell
    state.power[0] = 5000
    state.costs[shiftSpell] = { { type = MANA, cost = 500 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.05)
    check(shownDigit(shift.shiftBadge) == 9, "shift: a cheaper shift (idol, talent) is counted (5000 / 500 = 10, shown as 9+)")
    state.costs[shiftSpell] = { { type = MANA, cost = 0 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.05)
    check(shownDigit(shift.shiftBadge) == 9, "shift: a free shift (Rune of Metamorphosis) shows the top count")
    state.costs[shiftSpell] = { { type = MANA, cost = 700 } }
    Mock.Fire("PLAYER_EQUIPMENT_CHANGED")
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.05)
    check(shownDigit(shift.shiftBadge) == 7, "shift: back to the normal cost (5000 / 700 = 7)")
    clean("shift costs")
end
section_health_travel_shift()

local function section_swing_gcd()
    local Swing, Gcd = ns.modules.Swing, ns.modules.GcdBorder
    -- Swing timer: Cat and Bear by default, fills over the swing, Maul colour while queued.
    setForm(1)
    check(Swing.line:IsShown(), "swing: shown in Cat Form")
    setForm(nil)
    check(Swing.line:IsShown(), "swing: shown in caster form (it melees too)")
    setForm(31)
    check(not Swing.line:IsShown(), "swing: hidden in Moonkin Form")
    setForm(8)
    check(Swing.line:IsShown(), "swing: shown in Bear Form")
    setCombat(true)
    Mock.Fire("PLAYER_SWING", 2.5, 16)
    Mock.Advance(1.25)
    local value = Swing.line:GetValue()
    check(value and value > 0.4 and value < 0.6, "swing: half way after half the swing (" .. tostring(value) .. ")")
    Mock.Advance(2)
    check(Swing.line:GetValue() == 1 and Swing.line:GetScript("OnUpdate") == nil, "swing: full and idle after the swing")
    state.names[6807] = "Maul"
    state.currentSpell = "Maul"
    Mock.Fire("ACTIONBAR_UPDATE_STATE")
    check(Swing.MaulQueued(), "swing: Maul queued is seen")
    state.currentSpell = nil
    Mock.Fire("ACTIONBAR_UPDATE_STATE")
    check(not Swing.MaulQueued(), "swing: and no longer once it went off")
    setCombat(false)
    ns.db.swing.enabled = false
    ns.RefreshAll()
    check(not Swing.line:IsShown(), "swing: can be switched off")
    ns.db.swing.enabled = true
    ns.RefreshAll()
    clean("swing timer")

    -- GCD trail: starts when the GCD turns active, runs around the border, stops after its length.
    setForm(1)
    check(Gcd.holder:IsShown(), "gcd: on by default")
    setCombat(true)
    state.cooldowns[29515] = { isActive = true, isOnGCD = true }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    Mock.Advance(0.25)
    check(Gcd.edges[1]:IsShown() and not Gcd.edges[3]:IsShown(), "gcd: a quarter in, the trail is on the top edge")
    check(Gcd.head:IsShown(), "gcd: a glowing dot leads the line")
    local r, g, b = Gcd.ContrastColor(ns.db.colors.energy)
    check(b > r and b > 0.9, "gcd: against yellow energy the highlight is blue")
    r, g, b = Gcd.ContrastColor(ns.db.colors.mana)
    check(r > b and r > 0.9, "gcd: against blue mana the highlight is warm")
    check(ns.DEFAULTS.gcd.thickness == 1, "gcd: thin by default")
    Mock.Advance(0.6)
    check(Gcd.edges[3]:IsShown(), "gcd: later it reaches the bottom edge")
    Mock.Advance(0.3)
    check(not Gcd.edges[1]:IsShown() and Gcd.holder:GetScript("OnUpdate") == nil, "gcd: gone after 1.0 s in Cat Form")
    -- Back to back: the next GCD starts just before our trail ends, so the GCD never reads
    -- inactive; the cast of an on-GCD spell starts the new trail.
    Mock.Fire("SPELL_UPDATE_COOLDOWN", 5221)
    Mock.Advance(0.1)
    check(Gcd.edges[1]:IsShown(), "gcd: a new GCD with no trail running starts one")
    Mock.Advance(0.85)
    Mock.Fire("SPELL_UPDATE_COOLDOWN", 5221) -- next GCD starts while the trail is finishing
    Mock.Advance(0.1)
    check(not Gcd.edges[1]:IsShown(), "gcd: the old trail ended")
    state.cooldowns[5221] = { isActive = true, isOnGCD = true }
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 5221)
    Mock.Advance(0.05)
    check(Gcd.edges[1]:IsShown(), "gcd: the back-to-back GCD gets its trail from the cast")
    Mock.Advance(1.2)
    state.cooldowns[6807] = { isActive = false, isOnGCD = false }
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 6807)
    Mock.Advance(0.05)
    check(not Gcd.edges[1]:IsShown(), "gcd: an off-GCD spell (Maul) starts no trail")
    state.cooldowns[29515] = nil
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    setCombat(false)
    ns.db.gcd.enabled = false
    ns.RefreshAll()
    check(not Gcd.holder:IsShown(), "gcd: can be switched off")
    ns.db.gcd.enabled = true
    ns.RefreshAll()
    clean("gcd trail")
end
section_swing_gcd()

local function section_shift_forms()
    -- Form order and switches for the shapeshift counter.
    setForm(nil)
    local layoutBefore = anchor(shift.otherBadges[1])
    check(shift.otherBadges[1].kind == "bear" and shift.otherBadges[2].kind == "moonkin" and shift.otherBadges[3].kind == "travel", "forms: small cells in the default order")
    ns.db.shift.formOrder = { "travel", "cat", "bear", "moonkin" }
    ns.RefreshAll()
    check(shift.shiftBadge.spell == 783 and shift.otherBadges[1].kind == "cat" and shift.otherBadges[2].kind == "bear" and shift.otherBadges[3].kind == "moonkin",
        "forms: in caster form the first form of the order is the big one, the rest follow in order")
    ns.db.shift.formShow.bear = false
    ns.RefreshAll()
    check(shift.otherBadges[1].kind == "cat" and shift.otherBadges[2].kind == "moonkin" and not shift.otherBadges[3]:IsShown(), "forms: a form switched off gets no cell")
    setForm(8)
    check(shift.shiftBadge.spell ~= 9634 and shift.shiftBadge.spell ~= 5487, "forms: in Bear Form with bear off, the big badge counts another form")
    check(shift.otherBadges[1]:IsShown() and shift.otherBadges[2]:IsShown() and not shift.otherBadges[3]:IsShown(), "forms: same number of cells in every form")
    ns.db.shift.formOrder = { "cat", "bear", "moonkin", "travel" }
    ns.db.shift.formShow.bear = true
    ns.db.shift.formOrder[#ns.db.shift.formOrder] = nil -- an old saved order missing a form
    ns.RefreshAll()
    check(#shift.FormOrder() == 4, "forms: a saved order missing a form is repaired")
    ns.db.shift.formOrder = { "cat", "bear", "moonkin", "travel" }
    setForm(nil)
    check(anchor(shift.otherBadges[1]) == layoutBefore, "forms: back to the same place")
    ns.OpenOptions("shift")
    ns.UI.RebuildPage("shift")
    clean("shift forms")
end
section_shift_forms()

local function section_shifting_power()
    -- The Shifting Power cell: only with the talent, the setting on, in Cat Form.
    setForm(1)
    check(shift.powerBadge:IsShown(), "power: shown as a cat with the talent")
    state.known[1322605] = nil
    Mock.Fire("SPELLS_CHANGED")
    Mock.Advance(0.1)
    check(not shift.powerBadge:IsShown(), "power: hidden without the talent")
    state.known[1322605] = true
    Mock.Fire("SPELLS_CHANGED")
    Mock.Advance(0.1)
    check(shift.powerBadge:IsShown(), "power: back once the talent is learned")
    ns.db.shift.showPower = false
    ns.RefreshAll()
    check(not shift.powerBadge:IsShown(), "power: hidden when switched off")
    ns.db.shift.showPower = true
    ns.RefreshAll()
    setForm(8)
    check(not shift.powerBadge:IsShown(), "power: not in Bear Form")
    -- Its cost follows the same modifiers as the shifts (db2: they cover Shifting Power too).
    setForm(1)
    state.power[0] = 5000
    state.costs[1322605] = { { type = MANA, cost = 1000 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.05)
    check(shownDigit(shift.powerBadge) == 5, "power: 5000 mana / 1000 = 5")
    state.costs[1322605] = { { type = MANA, cost = 600 } } -- e.g. Natural Shapeshifter, the idol
    Mock.Fire("PLAYER_EQUIPMENT_CHANGED")
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.05)
    check(shownDigit(shift.powerBadge) == 8, "power: a cheaper Shifting Power is counted (5000 / 600 = 8)")
    state.costs[1322605] = { { type = MANA, cost = 700 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.05)
    clean("shifting power")
end
section_shifting_power()

local function section_bar_group()
    -- Every optional row on: nothing in the bar group moves or resizes in any form.
    local Swing = ns.modules.Swing
    ns.db.health.enabled = true
    ns.db.swing.position = "bottom"
    ns.db.energy.showIn.moonkin = false
    ns.RefreshAll()
    local function blocks()
        local parts = {}
        for _, frame in ipairs({ bars.primary, bars.secondary, combo.frame, ns.modules.HealthBar.frame, Swing.row,
            shift.shiftBadge, shift.otherBadges[1] }) do
            parts[#parts + 1] = anchor(frame) .. (frame:IsShown() and "+" or "-")
        end
        return table.concat(parts, " / ") .. " " .. tostring(ns.modules.Layout.barBottom)
    end
    setForm(nil)
    local reference = blocks()
    for _, form in ipairs({ 1, 8, 31, 3, false }) do
        setForm(form or nil)
        check(blocks() == reference, "bar group: nothing moves in form " .. tostring(form))
    end
    local order = ns.modules.Layout.Order()
    local at = {}
    for index, key in ipairs(order) do at[key] = index end
    check(at.secondary < at.health and at.health < at.swing and at.swing < at.cdBottom, "bar group: second row, health, swing, then the bottom icons")
    -- Moonkin with background energy off: the second row shows its dark bar; the swing row stays, empty.
    setForm(31)
    check(bars.placeholder:IsShown() and not bars.mana:IsShown() and not bars.energy:IsShown(), "bar group: empty second row filled by a dark bar")
    check(Swing.row:IsShown() and not Swing.line:IsShown(), "bar group: the swing row stays, empty, where there is no swing")
    ns.db.secondary.empty = "gap"
    ns.RefreshAll()
    check(not bars.placeholder:IsShown(), "bar group: or a gap, when chosen")
    ns.db.secondary.empty = "bar"
    setForm(1)
    check(Swing.line:IsShown() and Swing.line:GetParent() == Swing.row, "swing: in its own row as a cat")
    ns.db.swing.position = "inside"
    ns.RefreshAll()
    check(not Swing.row:IsShown() and Swing.line:GetParent() == bars.primary, "swing: back inside the main bar when chosen")
    ns.db.swing.position = "bottom"
    ns.db.health.enabled = false
    ns.db.energy.showIn.moonkin = false
    ns.RefreshAll()
    clean("bar group")
end
section_bar_group()

local function section_cast_bar()
    local CB = ns.modules.CastBar
    check(ns.DEFAULTS.castbar.enabled == false, "cast bar: off by default")
    ns.db.castbar.enabled = true
    ns.RefreshAll()
    setForm(nil)
    check(not CB.frame:IsShown(), "cast bar: hidden while not casting")
    local before = anchor(bars.primary)
    setCombat(true)
    state.casting = { name = "Wrath", texture = "icon:5176", start = Mock.time, length = 2 }
    Mock.Fire("UNIT_SPELLCAST_START", "player", "cast-1", 5176)
    Mock.Advance(0.5)
    check(CB.frame:IsShown() and CB.bar.__timer and CB.bar.__timer[2] == Enum.StatusBarTimerDirection.ElapsedTime,
        "cast bar: a cast fills from the game's duration object")
    check(CB.timeText:GetText() ~= "" and CB.nameText:GetText() == "Wrath", "cast bar: name and time, secrets passed to the text")
    check(anchor(bars.primary) == before, "cast bar: takes no room, nothing moves")
    state.casting = nil
    Mock.Fire("UNIT_SPELLCAST_STOP", "player", "cast-1", 5176)
    Mock.Advance(1.2)
    check(not CB.frame:IsShown(), "cast bar: gone when the cast ends")
    state.casting = { name = "Tranquility", texture = "icon:740", start = Mock.time, length = 8, channel = true }
    Mock.Fire("UNIT_SPELLCAST_CHANNEL_START", "player", "cast-2", 740)
    Mock.Advance(0.1)
    check(CB.frame:IsShown() and CB.bar.__timer[2] == Enum.StatusBarTimerDirection.RemainingTime, "cast bar: a channel drains")
    -- A stop event while the cast still reads as running: the late re-check hides it.
    Mock.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "cast-2", 740)
    state.casting = nil
    Mock.Advance(1.2)
    check(not CB.frame:IsShown(), "cast bar: the re-check after a stop catches a late end")
    -- "replace" (default): the game's bar stops hearing casts; given back exactly when switched.
    PlayerCastingBarFrame = CreateFrame("Frame", nil, UIParent)
    local game = PlayerCastingBarFrame
    for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_START" }) do
        game:RegisterUnitEvent(event, "player")
    end
    ns.RefreshAll()
    check(ns.db.castbar.mode == "replace" and not game:IsEventRegistered("UNIT_SPELLCAST_START")
        and not game:IsEventRegistered("UNIT_SPELLCAST_CHANNEL_START"), "replace: the game's cast bar no longer hears casts")
    check(not game:IsEventRegistered("UNIT_SPELLCAST_INTERRUPTED"), "replace: an event it didn't have isn't added")
    -- Something gives it its events back mid-session: the next cast start takes them again.
    game:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    state.casting = { name = "Wrath", texture = "icon:5176", start = Mock.time, length = 2 }
    Mock.Fire("UNIT_SPELLCAST_START", "player", "cast-5", 5176)
    Mock.Advance(0.1)
    check(not game:IsEventRegistered("UNIT_SPELLCAST_START"), "replace: events given back by something else are taken again")
    local mode, found, listening, takenCount = CB.Diagnose()
    check(mode == "replace" and found and listening == false and takenCount == 3, "replace: /miao status can report it")
    SlashCmdList.FOREVERCATLITTER("status")
    state.casting = nil
    Mock.Fire("UNIT_SPELLCAST_STOP", "player", "cast-5", 5176)
    Mock.Advance(1.2)
    ns.db.castbar.mode = "auto"
    ns.RefreshAll()
    check(game:IsEventRegistered("UNIT_SPELLCAST_START") and game:IsEventRegistered("UNIT_SPELLCAST_CHANNEL_START")
        and not game:IsEventRegistered("UNIT_SPELLCAST_INTERRUPTED"), "replace: switching away gives back exactly what was taken")
    ns.db.castbar.mode = "replace"
    ns.RefreshAll()
    ns.db.castbar.enabled = false
    ns.RefreshAll()
    check(game:IsEventRegistered("UNIT_SPELLCAST_START"), "replace: switching the cast bar off gives the events back")
    ns.db.castbar.enabled = true
    -- Another addon silenced the game's bar before us: we leave it silenced.
    game:UnregisterEvent("UNIT_SPELLCAST_START")
    game:UnregisterEvent("UNIT_SPELLCAST_STOP")
    game:UnregisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    ns.db.castbar.mode = "auto"
    ns.RefreshAll()
    ns.db.castbar.mode = "replace"
    ns.RefreshAll()
    ns.db.castbar.mode = "auto"
    ns.RefreshAll()
    check(not game:IsEventRegistered("UNIT_SPELLCAST_START"), "replace: a bar another addon silenced is not brought back")

    -- "auto": steps aside while the game's own shows; "always" doesn't.
    PlayerCastingBarFrame.IsVisible = function() return true end
    state.casting = { name = "Wrath", texture = "icon:5176", start = Mock.time, length = 2 }
    Mock.Fire("UNIT_SPELLCAST_START", "player", "cast-4", 5176)
    Mock.Advance(0.1)
    check(not CB.frame:IsShown(), "cast bar: steps aside while the game's own shows")
    ns.db.castbar.mode = "always"
    Mock.Fire("UNIT_SPELLCAST_START", "player", "cast-4", 5176)
    Mock.Advance(0.1)
    check(CB.frame:IsShown(), "cast bar: always mode shows it anyway")
    ns.db.castbar.mode = "auto"
    PlayerCastingBarFrame.IsVisible = function() return false end
    Mock.Fire("UNIT_SPELLCAST_START", "player", "cast-4", 5176)
    Mock.Advance(0.1)
    check(CB.frame:IsShown(), "cast bar: shows when the game's own is hidden (by another addon)")
    PlayerCastingBarFrame = nil
    ns.db.castbar.mode = "replace"
    ns.RefreshAll()
    state.casting = nil
    Mock.Fire("UNIT_SPELLCAST_STOP", "player", "cast-4", 5176)
    Mock.Advance(1.2)
    setCombat(false)
    ns.db.castbar.enabled = false
    state.casting = { name = "Wrath", texture = "icon:5176", start = Mock.time, length = 2 }
    Mock.Fire("UNIT_SPELLCAST_START", "player", "cast-3", 5176)
    Mock.Advance(0.1)
    check(not CB.frame:IsShown(), "cast bar: can be switched off")
    state.casting = nil
    ns.db.castbar.enabled = true
    ns.RefreshAll()
    -- HUD hidden out of combat (player's choice): the cast bar still shows, the game's is gone.
    ns.db.hud.visibility = "combat"
    ns.RefreshAll()
    Mock.Advance(0.1)
    check(not ns.hud:IsShown(), "cast bar: (setup) HUD hidden out of combat")
    state.casting = { name = "Hearthstone", texture = "icon:8690", start = Mock.time, length = 10 }
    Mock.Fire("UNIT_SPELLCAST_START", "player", "cast-6", 8690)
    Mock.Advance(0.1)
    check(CB.frame:IsVisible() and (CB.frame:GetAlpha() or 1) == 1, "cast bar: shows while the HUD is hidden out of combat")
    state.casting = nil
    Mock.Fire("UNIT_SPELLCAST_STOP", "player", "cast-6", 8690)
    Mock.Advance(1.2)
    ns.db.hud.visibility = "always"
    -- The whole addon switched off: no cast bar, and the game's gets its events back.
    PlayerCastingBarFrame = CreateFrame("Frame", nil, UIParent)
    PlayerCastingBarFrame:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ns.RefreshAll()
    check(not PlayerCastingBarFrame:IsEventRegistered("UNIT_SPELLCAST_START"), "cast bar: (setup) replacing")
    ns.db.enabled = false
    ns.RefreshAll()
    state.casting = { name = "Wrath", texture = "icon:5176", start = Mock.time, length = 2 }
    Mock.Fire("UNIT_SPELLCAST_START", "player", "cast-7", 5176)
    Mock.Advance(0.1)
    check(not CB.frame:IsShown() and PlayerCastingBarFrame:IsEventRegistered("UNIT_SPELLCAST_START"),
        "cast bar: addon off gives the game's cast bar back")
    state.casting = nil
    Mock.Fire("UNIT_SPELLCAST_STOP", "player", "cast-7", 5176)
    Mock.Advance(1.2)
    ns.db.enabled = true
    PlayerCastingBarFrame = nil
    ns.RefreshAll()
    clean("cast bar")
end
section_cast_bar()

local function section_caster_clearcasting()
    -- 1.6.1: a caster-form player got no Clearcasting alert.
    state.auras[16870] = nil
    state.known[8921] = true -- Moonfire
    state.costs[8921] = { { type = MANA, cost = 120 } }
    state.costs[5176] = { { type = MANA, cost = 180 } }
    Mock.Fire("SPELLS_CHANGED") -- Moonfire learned
    -- 2026-12-08: Moonfire / Insect Swarm timers go by the forms that can cast them.
    local D = ns.modules.Hints.debuffs
    check(D.moonfire.castable and D.insectSwarm.castable and not D.moonfire.form,
        "dot timers: by castable form, not moonkin only")
    check(ns.Spells.UsableInForm(8921, "caster") and ns.Spells.UsableInForm(5570, "caster")
        and not ns.Spells.UsableInForm(8921, "cat"), "dot timers: caster and moonkin cast them, cat does not")
    setForm(nil)
    setCombat(false)
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(not ns.Clearcast.active, "caster: no Clearcasting to begin with")

    -- Out of combat the aura wins even when the watched costs don't read 0.
    state.auras[16870] = true
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(ns.Clearcast.active, "caster: Clearcasting from the aura out of combat although Wrath still costs mana")
    state.auras[16870] = nil
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(not ns.Clearcast.active, "caster: ends with the aura out of combat")

    -- In combat any watched ability reading 0 counts, not only the first one.
    setCombat(true)
    state.costs[8921] = { { type = MANA, cost = 0 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(ns.Clearcast.active, "caster: Clearcasting in combat through Moonfire's cost while Wrath still costs mana")
    state.costs[8921] = { { type = MANA, cost = 120 } }
    Mock.Fire("UNIT_AURA", "player")
    Mock.Advance(0.01)
    check(not ns.Clearcast.active, "caster: ends in combat when the costs return")
    setCombat(false)
    clean("caster Clearcasting")
end
section_caster_clearcasting()

local function section_powershift()
    -- A powershift can read form ID nil while the new form is up (CurseForge, 2026-11-20).
    local realID = GetShapeshiftFormID
    setForm(nil)
    check(ns.Forms.kind == "caster", "powershift: caster to begin with")
    state.formID = 8 -- Dire Bear up, rage power
    GetShapeshiftFormID = function() return nil end
    Mock.Fire("UPDATE_SHAPESHIFT_FORM")
    Mock.Advance(0.05)
    check(ns.Forms.kind == "bear", "powershift: form ID nil but rage power means Bear, not caster")
    GetShapeshiftFormID = realID
    setForm(nil)
    check(ns.Forms.kind == "caster", "powershift: a real caster form still reads caster")
    clean("powershift")
end
section_powershift()

local function section_bleed_verdict()
    -- Owner, 2026-11-20: a ? on doubtful types until our bleeds tell. In game: a refused Rip reports
    -- IMMUNE on the target's combat feedback, a refused Rake doesn't; our timer buttons can't be read.
    local hints = ns.modules.Hints
    local RAKE = ns.GameData.ranks.Rake[1]
    local RIP = ns.GameData.ranks.Rip[1]
    local function target(guid, creature)
        state.target = true
        state.targetGUID = guid
        state.creatureType = creature
        Mock.Fire("PLAYER_TARGET_CHANGED")
        Mock.Advance(0.05)
    end
    local function cast(id)
        Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", id)
    end
    local function feedback(event)
        Mock.Fire("UNIT_COMBAT", "target", event, "", 0, 1)
    end
    setForm(1)
    setCombat(true)

    target("Creature-0-1-2-3-1001-0000000001", { "Undead", 6 })
    local x = hints.immune.rake
    check(x:IsShown() and x.question:IsShown() and not x.texture:IsShown(), "bleed: undead target starts with a ?, not an X")

    -- Rake alone can't tell (its hit lands either way).
    cast(RAKE)
    feedback("WOUND")
    Mock.Advance(1.5)
    check(hints.bleedTarget.verdict == nil and x.question:IsShown(), "bleed: a Rake with no IMMUNE keeps the ?")

    -- A Rip that lands: the ? goes, and this kind of enemy is remembered.
    cast(RIP)
    Mock.Advance(1.5)
    check(hints.bleedTarget.verdict == "takes" and not x:IsShown(), "bleed: a Rip with no IMMUNE clears the ?")
    target("Creature-0-1-2-3-1002-0000000002", { "Undead", 6 })
    check(x:IsShown() and x.question:IsShown(), "bleed: another kind of undead starts with a ? again")
    target("Creature-0-1-2-3-1001-0000000003", { "Undead", 6 })
    check(not x:IsShown(), "bleed: the same kind of enemy is remembered (NPC ID)")

    -- Seen in game: a Rip that landed, then Rake within the second, then our white hits dodged.
    target("Creature-0-1-2-3-1006-0000000008", { "Undead", 6 })
    cast(RIP)
    Mock.Advance(0.5)
    cast(RAKE)
    feedback("WOUND")
    Mock.Advance(0.3)
    feedback("DODGE")
    Mock.Advance(1)
    check(hints.bleedTarget.verdict == "takes" and not x:IsShown(), "bleed: Rake and a white dodge after a landed Rip don't hold it back")

    -- A dodged Rip says nothing.
    target("Creature-0-1-2-3-1003-0000000004", { "Elemental", 4 })
    cast(RIP)
    feedback("DODGE")
    Mock.Advance(1.5)
    check(hints.bleedTarget.verdict == nil and x.question:IsShown(), "bleed: a dodged Rip keeps the ?")

    -- IMMUNE right after our Rip: X at once, and remembered.
    cast(RIP)
    Mock.Advance(0.1)
    feedback("IMMUNE")
    check(hints.bleedTarget.verdict == "immune" and x.texture:IsShown() and not x.question:IsShown(), "bleed: IMMUNE after our Rip: X at once")
    Mock.Advance(1.5)
    check(hints.bleedTarget.verdict == "immune", "bleed: the Rip's timer doesn't undo the X")
    target("Creature-0-1-2-3-1003-0000000005", { "Elemental", 4 })
    check(x.texture:IsShown(), "bleed: the X is remembered for that kind of enemy")

    -- IMMUNE arriving just before the cast event still counts; IMMUNE with no cast of ours doesn't.
    target("Creature-0-1-2-3-1004-0000000006", { "Mechanical", 9 })
    feedback("IMMUNE")
    Mock.Advance(2)
    check(not x.texture:IsShown(), "bleed: an IMMUNE without our bleed cast means nothing")
    feedback("IMMUNE")
    cast(RAKE)
    check(hints.bleedTarget.verdict == "immune", "bleed: IMMUNE just before our cast event counts")

    -- No readable GUID: decided for this target only.
    target(nil, { "Undead", 6 })
    check(x.question:IsShown(), "bleed: unreadable GUID: a ? to begin with")
    cast(RIP)
    Mock.Advance(1.5)
    check(not x:IsShown(), "bleed: unreadable GUID: a Rip that lands clears it")
    target(nil, { "Undead", 6 })
    check(x.question:IsShown(), "bleed: unreadable GUID: not remembered past the target")

    -- Dungeons: the creature type is secret (restricted map). No mark at all: the IMMUNE on the
    -- target can be a group member's (owner, 2026-11-21: an X on a target our Rake was bleeding).
    target(nil, { Mock.secret("Elemental"), (Mock.secret(4)) })
    check(hints.TargetTypeSecret() and not x:IsShown(), "bleed: hidden creature type: no ?")
    cast(RIP)
    Mock.Advance(0.1)
    feedback("IMMUNE")
    Mock.Advance(1.5)
    check(hints.bleedTarget.verdict == nil and not x:IsShown(), "bleed: hidden creature type: an IMMUNE after our Rip gives no X")

    -- A beast never gets a mark.
    target("Creature-0-1-2-3-1005-0000000007", { "Beast", 1 })
    check(not x:IsShown(), "bleed: beast target: no mark")
    setCombat(false)
    state.creatureType = nil
    state.targetGUID = nil
    Mock.Fire("PLAYER_TARGET_CHANGED")
    clean("bleed verdict")
end
section_bleed_verdict()

local function section_power_tick()
    -- Owner, 2026-11-21: Shifting Power's mark only while it's ready or within N seconds of it.
    local hints = ns.modules.Hints
    local tick = hints.ticks.power
    local SP = ns.Spells.SHIFTING_POWER
    state.known[SP] = true
    state.cooldowns[SP] = nil
    setCombat(false)
    setForm(1)
    ns.RefreshAll()
    Mock.Advance(0.2)
    check(tick:IsShown() and tick:GetAlpha() == 1, "power tick: shows while Shifting Power is ready")
    state.cooldowns[SP] = { isActive = true, start = Mock.time, duration = 20 }
    Mock.Advance(0.2)
    hints.UpdatePowerTick() -- the OnUpdate looks again every 0.1 s (0.016 per step here)
    check(tick:IsShown() and tick:GetAlpha() == 0, "power tick: hidden while the cooldown is long")
    Mock.Advance(17.5)
    hints.UpdatePowerTick() -- the OnUpdate looks again every 0.1 s
    check(tick:GetAlpha() == 1, "power tick: back within 3 seconds of ready")
    state.cooldowns[SP] = { isActive = true, start = Mock.time, duration = 20 }
    setCombat(true)
    hints.UpdatePowerTick()
    check(true, "power tick: a secret remaining time goes to SetAlpha without error")
    setCombat(false)
    ns.db.hints.powerTickNear = false
    hints.UpdatePowerTick()
    check(tick:GetAlpha() == 1, "power tick: always shown with the option off")
    ns.db.hints.powerTickNear = true
    state.cooldowns[SP] = nil
    clean("power tick")
end
section_power_tick()

local function section_combo_colours()
    -- Players, 2026-11-23: each combo point its own colour; by default the fifth stands out.
    local combo = ns.modules.ComboPoints
    ns.RefreshAll()
    local seg = combo.segments
    local r1 = seg[1].bar:GetStatusBarColor()
    local r4 = seg[4].bar:GetStatusBarColor()
    local r5 = seg[5].bar:GetStatusBarColor()
    check(r1 == 0.92 and r4 == 0.92 and r5 == 1, "combo colours: default, points 1-4 alike and the fifth different")
    ns.db.colors.combo3 = { 0.1, 0.9, 0.1, 1 }
    ns.RefreshAll()
    local r3, g3 = seg[3].bar:GetStatusBarColor()
    check(r3 == 0.1 and g3 == 0.9 and seg[2].bar:GetStatusBarColor() == 0.92, "combo colours: one point changed on its own")
    ns.db.colors.combo3 = { 0.92, 0.12, 0.1, 1 }
    ns.RefreshAll()
    clean("combo colours")
end
section_combo_colours()

local function section_arcs()
    -- Players, 2026-11-23: the Clearcasting arcs' width, height and colour.
    local omen = ns.db.omen
    ns.RefreshAll()
    local left
    for _, frame in ipairs(Mock.frames) do
        if frame.__texture and tostring(frame.__texture):find("omen_side") and not left then
            left = frame
        end
    end
    check(left ~= nil, "arcs: found")
    if left then
        local w, h = left:GetSize()
        omen.sideWidth, omen.sideHeight = 2, 0.5
        omen.sideColor = { 1, 0, 0, 1 }
        ns.RefreshAll()
        local w2, h2 = left:GetSize()
        local r, g = left:GetVertexColor()
        check(math.abs(w2 - 2 * w) < 0.01 and math.abs(h2 - 0.5 * h) < 0.01, "arcs: width and height each scale")
        check(r == 1 and g == 0, "arcs: their own colour")
        omen.sideWidth, omen.sideHeight = 1, 1
        omen.sideColor = { 0.3, 0.68, 1, 1 }
        ns.RefreshAll()
    end
    clean("arcs")
end
section_arcs()

local function section_offsets()
    -- Player request, 2026-11-24: offsets for the cooldown rows, the shapeshift counter and the
    -- Clearcasting arcs. 0 by default; a moved row keeps its room, so nothing else moves.
    local function point(frame)
        local p = frame.__points[1]
        return p and p[4], p and p[5]
    end
    ns.RefreshAll()
    ns.modules.Layout.Apply()
    local top = ns.modules.Cooldowns.rows.cdTop.holder
    local x0, y0 = point(top)
    local primaryBefore = { point(ns.modules.ResourceBars.primary) }
    local comboBefore = { point(ns.modules.ComboPoints.frame) }
    check(x0 == 0, "offsets: none by default")
    ns.db.cdTop.x, ns.db.cdTop.y = 40, -300
    ns.RefreshAll()
    ns.modules.Layout.Apply()
    local x1, y1 = point(top)
    local px, py = point(ns.modules.ResourceBars.primary)
    local cx, cy = point(ns.modules.ComboPoints.frame)
    check(x1 == 40 and y1 == y0 - 300, "offsets: the top row moves")
    check(px == primaryBefore[1] and py == primaryBefore[2] and cx == comboBefore[1] and cy == comboBefore[2], "offsets: nothing else moves")
    ns.db.cdTop.x, ns.db.cdTop.y = 0, 0

    local badge = ns.modules.ShiftCounter.shiftBadge
    if badge then
        ns.modules.Layout.Apply()
        local bx, by = point(badge)
        ns.db.shift.x, ns.db.shift.y = -25, 60
        ns.modules.Layout.Apply()
        local bx2, by2 = point(badge)
        check(bx2 == bx - 25 and by2 == by + 60, "offsets: the shapeshift counter moves")
        ns.db.shift.x, ns.db.shift.y = 0, 0
    end

    local left
    for _, frame in ipairs(Mock.frames) do
        if frame.__texture and tostring(frame.__texture):find("omen_side") and not left then
            left = frame
        end
    end
    ns.modules.Layout.Apply()
    local ax, ay = point(left)
    ns.db.omen.sideSpread, ns.db.omen.sideY = 30, 20
    ns.modules.Layout.Apply()
    local ax2, ay2 = point(left)
    check(ax2 == ax - 30 and ay2 == ay + 20, "offsets: the arcs spread and move")
    ns.db.omen.sideSpread, ns.db.omen.sideY = 0, 0
    ns.RefreshAll()
    ns.modules.Layout.Apply()
    clean("offsets")
end
section_offsets()

local function section_keybinds()
    -- Player request, 2026-11-24: keybinds on the cooldown icons; owner: an option, off by default.
    local CD = ns.modules.Cooldowns
    setCombat(false)
    setForm(1)
    state.target = nil
    state.bonusBar = 1 -- Cat Form: Action Bar 1 shows page 7 (slots 73-84)
    state.actionSlots = { [1822] = { 75 } }
    state.bindings = { ACTIONBUTTON3 = "3", MULTIACTIONBAR1BUTTON1 = "SHIFT-1" }
    ns.RefreshAll()
    local top = CD.rows.cdTop
    local index
    for i, entry in ipairs(top.entries) do
        if entry.id == 1822 then index = i end
    end
    local icon = index and top.icons[index]
    check(icon ~= nil and not ns.db.icons.keybind and not icon.keyText:IsShown(), "keybinds: off by default")
    ns.db.icons.keybind = true
    ns.RefreshAll()
    check(icon.keyText:IsShown() and icon.keyText:GetText() == "3", "keybinds: the main bar's key for the form's page")
    state.actionSlots = { [1822] = { 61, 99 } } -- Bottom Left bar, and Bear's page
    ns.RefreshAll()
    check(icon.keyText:GetText() == "s1", "keybinds: a side bar beats another form's page")
    state.bindings.MULTIACTIONBAR1BUTTON1 = "CTRL-Q"
    Mock.Fire("UPDATE_BINDINGS")
    Mock.Advance(0.05)
    check(icon.keyText:GetText() == "cQ", "keybinds: follow a changed binding")
    -- Short names (owner, 2026-11-26: "s-空格键" overflowed the icon).
    check(CD.ShortKey("SHIFT-SPACE") == "sSp" and CD.ShortKey("CTRL-ALT-BUTTON4") == "caM4"
        and CD.ShortKey("NUMPAD5") == "N5" and CD.ShortKey("MOUSEWHEELUP") == "WU" and CD.ShortKey("-") == "-",
        "keybinds: long keys shortened")
    -- Still too wide: smaller, down to 6 (the mock's text is 40 wide).
    icon:SetSize(30, 30)
    ns.db.icons.keybindSize = 14
    CD.ApplyKeybinds()
    local _, fitted = icon.keyText:GetFont()
    check(fitted == 6, "keybinds: too wide text made smaller")
    ns.db.icons.keybindSize = 11
    state.actionSlots = {}
    Mock.Fire("ACTIONBAR_SLOT_CHANGED", 61)
    Mock.Advance(0.05)
    check(not icon.keyText:IsShown(), "keybinds: none when the ability left the bars")
    ns.db.icons.keybind = false
    state.actionSlots, state.bindings, state.bonusBar = nil, nil, nil
    ns.RefreshAll()
    clean("keybinds")
end
section_keybinds()

local function section_countdown_size()
    -- Owner, 2026-11-26: the countdown numbers' size; 0 keeps the game's own.
    local icon = ns.modules.Cooldowns.rows.cdTop.icons[1]
    local fontString = icon and icon.cooldown:GetCountdownFontString()
    local _, own = fontString:GetFont()
    ns.db.icons.countdownSize = 20
    ns.RefreshAll()
    local _, size = fontString:GetFont()
    check(size == 20, "countdown: numbers take the size")
    ns.db.icons.countdownSize = 0
    ns.RefreshAll()
    _, size = fontString:GetFont()
    check(size == own, "countdown: 0 puts the game's size back")
    -- Player request, 2026-12-24: their font too; the game's own by default.
    local ownFont, _, ownFlags = fontString:GetFont()
    check(ns.db.style.countdownFont == "default" and ownFont == "Fonts/FRIZQT__.TTF", "countdown: the game's font by default")
    local look = ns.Style.CountdownLook()
    ns.db.style.countdownFont = "fira"
    ns.RefreshAll()
    local font, sameSize, flags = fontString:GetFont()
    check(font == ns.Media.Font("fira") and sameSize == own and flags == ownFlags, "countdown: numbers take the font, size and outline stay")
    check(ns.Style.CountdownLook() ~= look, "countdown: another font asks the aura timers for a reload")
    ns.db.style.countdownFont = "default"
    ns.RefreshAll()
    check(fontString:GetFont() == ownFont, "countdown: Game Default puts the game's font back")
    clean("countdown")
end
section_countdown_size()

local function section_row_opacity()
    -- HORSE, 2026-11-28: hiding ready icons under Both rows hid the top row too. A row can have
    -- its own opacity; and the timers / hint borders on an icon can fade with it (off by default).
    local CDm = ns.modules.Cooldowns
    ns.RefreshAll()
    local top, bottom = CDm.rows.cdTop.icons[1], CDm.rows.cdBottom.icons[1]
    ns.db.icons.readyAlpha = 0
    ns.RefreshAll()
    CDm.UpdateAll()
    check(top:GetAlpha() == 0 and (not bottom or bottom:GetAlpha() == 0), "row opacity: Both rows applies to both by default")
    ns.db.cdTop.ownAlpha = true
    CDm.UpdateAll()
    check(top:GetAlpha() == 1 and (not bottom or bottom:GetAlpha() == 0), "row opacity: a row with its own keeps it")
    ns.db.cdTop.ownAlpha = false

    -- A frame on the top icon, as the hints attach them.
    local hints = ns.modules.Hints
    local parent = CreateFrame("Frame", nil, ns.hud)
    local ring = CreateFrame("Frame", nil, parent)
    hints.Follow(ring, top)
    CDm.UpdateAll()
    check(top:GetAlpha() == 0 and ring.fclWrap:GetAlpha() == 1, "row opacity: timers and borders stay shown by default")
    ns.db.icons.overlaysFollow = true
    CDm.UpdateAll()
    check(ring.fclWrap:GetAlpha() == 0 and ring:GetParent() == ring.fclWrap, "row opacity: and fade with the icon when asked")
    hints.Follow(ring, nil)
    CDm.UpdateAll()
    check(ring.fclWrap:GetAlpha() == 1 and not (top.fclFollowers or {})[ring.fclWrap], "row opacity: a frame moved off the icon stops following it")
    ns.db.icons.overlaysFollow, ns.db.icons.readyAlpha = false, 1
    ns.RefreshAll()
    clean("row opacity")
end
section_row_opacity()

local function section_combat_start()
    -- Nidjo, 2026-11-28: on PLAYER_REGEN_DISABLED the lockdown flag is still false, so the HUD
    -- stayed hidden (and kept the idle opacity) until a target change.
    local saved = { ns.db.hud.visibility, ns.db.hud.alphaCombat, ns.db.hud.alphaIdle }
    ns.db.hud.visibility = "combat"
    ns.db.hud.alphaCombat, ns.db.hud.alphaIdle = 1, 0.3
    state.combat = false
    ns.RefreshAll()
    check(not ns.hud:IsShown(), "combat start: (setup) hidden out of combat")
    Mock.Fire("PLAYER_REGEN_DISABLED") -- lockdown not on yet
    check(ns.hud:IsShown() and ns.hud:GetAlpha() == 1, "combat start: shown with the combat opacity on the event itself")
    Mock.Fire("PLAYER_REGEN_ENABLED")
    check(not ns.hud:IsShown(), "combat start: hidden again when combat ends")
    ns.db.hud.visibility = "always"
    ns.RefreshAll()
    check(ns.hud:GetAlpha() == 0.3, "combat start: idle opacity out of combat")
    state.unitCombat = true -- a /reload in combat
    Mock.Fire("PLAYER_ENTERING_WORLD")
    check(ns.hud:GetAlpha() == 1, "combat start: entering the world in combat takes the combat opacity")
    state.unitCombat = nil
    Mock.Fire("PLAYER_ENTERING_WORLD")
    ns.db.hud.visibility, ns.db.hud.alphaCombat, ns.db.hud.alphaIdle = saved[1], saved[2], saved[3]
    ns.RefreshAll()
    clean("combat start")
end
section_combat_start()

local function section_combo_target()
    -- Player report, 2026-11-29: after a target swap, a Rake on the new target showed no point
    -- when the count was the same as on the old target (no power event; COMBO_TARGET_CHANGED).
    local combo = ns.modules.ComboPoints
    setCombat(false)
    setForm(1)
    state.comboPoints = 0 -- read on the swap: nothing on the new target yet
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(combo.segments[1].bar:GetValue() == 0, "combo target: (setup) no points on the new target")
    state.comboPoints = 1 -- the Rake landed; the power value itself did not change
    Mock.Fire("COMBO_TARGET_CHANGED")
    check(combo.segments[1].bar:GetValue() == 1, "combo target: the point on the new target shows")
    state.comboPoints = 2
    Mock.Fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
    check(combo.segments[2].bar:GetValue() == 2, "combo target: the slower power event updates the row too")
    state.comboPoints = 0
    Mock.Fire("PLAYER_TARGET_CHANGED")
    clean("combo target")
end
section_combo_target()

local function section_gcd_swipe()
    -- Nidjo's suggestion, 2026-11-29: spell icons sweep for the GCD (on by default), in their own
    -- colour, without numbers or flash; a longer own cooldown wins; nothing else about the icon
    -- changes.
    local CDm = ns.modules.Cooldowns
    setCombat(false)
    ns.RefreshAll()
    local icon, id
    for index, entry in ipairs(CDm.rows.cdTop.entries) do
        if entry.kind == "spell" and not id then
            icon, id = CDm.rows.cdTop.icons[index], entry.id
        end
    end
    local cd = icon.cooldown
    check(ns.db.icons.gcdSwipe == true, "gcd swipe: on by default")
    state.cooldowns[id] = { isActive = true, isOnGCD = true }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    CDm.UpdateAll()
    check(cd.__durationObject ~= nil and cd.__durationObject.ignoreGCD == false, "gcd swipe: a spell the GCD holds sweeps for it")
    check(cd.__hideNumbers == true and cd.__bling == false and cd.__swipeColor[4] == ns.db.icons.gcdSwipeColor[4], "gcd swipe: own colour, no numbers, no flash")
    check(icon.onCooldown == false and icon:GetAlpha() == ns.db.icons.readyAlpha, "gcd swipe: the icon still counts as ready")
    check(CDm.SpellOnCooldown(id) == false, "gcd swipe: the hints' cooldown test is unchanged")
    state.cooldowns[id] = { isActive = true, isOnGCD = false, start = Mock.time, duration = 30 }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    CDm.UpdateAll()
    check(cd.__durationObject.ignoreGCD == true and cd.__hideNumbers == (not ns.db.icons.showNumbers) and cd.__bling == true
        and cd.__swipeColor[4] == ns.db.icons.swipeAlpha, "gcd swipe: a real cooldown gets its own look back")
    state.cooldowns[id] = { isActive = false }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    CDm.UpdateAll()
    check(cd.__durationObject == nil, "gcd swipe: nothing on a ready spell off the GCD")
    ns.db.icons.gcdSwipe = false
    state.cooldowns[id] = { isActive = true, isOnGCD = true }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    CDm.UpdateAll()
    check(cd.__durationObject == nil, "gcd swipe: off by its switch")
    ns.db.icons.gcdSwipe = true
    state.cooldowns[id] = nil
    ns.RefreshAll()
    check(cd.__bling == true and icon.fclGCDLook == nil, "gcd swipe: a rebuild drops the GCD look")
    clean("gcd swipe")
end
section_gcd_swipe()

local function section_cooldown_event()
    -- 1.9.8 (Discord, 2026-12-25: no numbers on cooldowns): isOnGCD is only right while
    -- SPELL_UPDATE_COOLDOWN is answered, so a wrong reading elsewhere must change nothing.
    local CDm = ns.modules.Cooldowns
    ns.RefreshAll()
    local icon, id
    for index, entry in ipairs(CDm.rows.cdTop.entries) do
        if entry.kind == "spell" and not id then
            icon, id = CDm.rows.cdTop.icons[index], entry.id
        end
    end
    local cd = icon.cooldown
    state.cooldowns[id] = { isActive = true, isOnGCD = false, start = Mock.time, duration = 30 }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    state.cooldowns[id].isOnGCD = true
    Mock.Advance(0.1)
    check(icon.onCooldown == true and cd.__durationObject.ignoreGCD == true, "cooldown event: the countdown shows though the flag changed by the next frame")
    Mock.Fire("SPELL_UPDATE_USABLE")
    Mock.Advance(0.1)
    check(icon.onCooldown == true and cd.__durationObject.ignoreGCD == true, "cooldown event: it stays after other events")
    state.cooldowns[id] = { isActive = false }
    Mock.Fire("SPELL_UPDATE_USABLE")
    Mock.Advance(0.1)
    check(icon.onCooldown == false and cd.__durationObject == nil, "cooldown event: an ended cooldown is gone without waiting for the event")
    state.cooldowns[id] = { isActive = true, isOnGCD = true }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    state.cooldowns[id].isOnGCD = false
    Mock.Advance(0.1)
    check(icon.onCooldown == false and cd.__durationObject.ignoreGCD == false, "cooldown event: the GCD doesn't turn into a cooldown a frame later")
    state.cooldowns[id] = nil
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    ns.RefreshAll()
    clean("cooldown event")
end
section_cooldown_event()

local function section_guard()
    -- Timer code: the first error is kept for /miao status and handed on once, never raised.
    -- (Counted in a table: glua loses track of a local that an error passed through.)
    local before, count = ns.lastError, { handed = 0, ran = 0 }
    geterrorhandler = function() return function() count.handed = count.handed + 1 end end
    local guarded = ns.Guard("test timer", function(value)
        count.ran = count.ran + 1
        if value then error("boom") end
        return "ok"
    end)
    check(guarded() == "ok", "guard: passes the result on")
    for _ = 1, 3 do C_Timer.After(0, function() guarded(true) end) end
    Mock.Advance(0.1)
    check(count.ran == 4 and count.handed == 1, "guard: a failing timer keeps running and reports once")
    check(ns.lastError ~= nil and ns.lastError:find("test timer: ", 1, true) == 1 and ns.lastError:find("boom", 1, true) ~= nil, "guard: the error is kept for /miao status")
    ns.lastError, geterrorhandler = before, nil
    clean("guard")
end
section_guard()

local function section_five_second()
    -- Player request, 2026-12-01: the bar showing mana is shaded for five seconds after mana is
    -- spent, the shade withdrawing as the time passes.
    local rule, bars = ns.modules.FiveSecond, ns.modules.ResourceBars
    local MANA_TYPE, ENERGY_TYPE = Enum.PowerType.Mana, Enum.PowerType.Energy
    local shade = rule.shade
    setCombat(false)
    setForm(1) -- Cat: mana is the second row's bar
    ns.RefreshAll()
    check(ns.db.fiveSecond.enabled == false, "five-second rule: off by default")
    ns.db.fiveSecond.enabled = true
    ns.RefreshAll()
    check(not shade:IsShown(), "five-second rule: nothing shown at rest")
    state.costs[5221] = { { type = ENERGY_TYPE, cost = 60 } }
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-5sr-1", 5221)
    check(not shade:IsShown(), "five-second rule: an energy ability starts nothing")
    state.costs[768] = { { type = MANA_TYPE, cost = 300 } }
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-5sr-2", 768)
    check(shade:IsShown() and shade:GetParent() == bars.mana and shade:GetValue() == 1, "five-second rule: a mana cost shades the mana bar")
    Mock.Advance(2.5)
    check(math.abs(shade:GetValue() - 0.5) < 0.01, "five-second rule: half gone after 2.5 s")
    setForm(nil) -- caster: mana is the main bar; the time carries over
    check(shade:IsShown() and shade:GetParent() == bars.primary, "five-second rule: follows mana to the main bar on a shapeshift")
    Mock.Advance(3)
    check(not shade:IsShown() and shade:GetScript("OnUpdate") == nil, "five-second rule: gone and idle after five seconds")
    ns.db.fiveSecond.enabled = false
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-5sr-3", 768)
    check(not shade:IsShown(), "five-second rule: off by its switch")
    ns.db.fiveSecond.enabled = false
    state.costs[5221], state.costs[768] = nil, nil
    setForm(1)
    ns.RefreshAll()
    clean("five-second rule")
end
section_five_second()

local function section_tracked()
    -- Owner, 2026-12-03: the Cooldown Manager's Tracked Buffs and Tracked Bars as part of the HUD,
    -- off by default; the druid's own procs and the player's additions by spell ID.
    local tracked, layout = ns.modules.Tracked, ns.modules.Layout
    local buffs, bars = tracked.blocks.buffs, tracked.blocks.bars
    local function anchorY(frame)
        local p = frame.__points[1]
        return p and p[5]
    end
    setCombat(false)
    setForm(1)
    ns.RefreshAll()
    layout.Apply()
    check(ns.db.buffs.enabled == false and ns.db.bars.enabled == false, "tracked: both off by default")
    check(not buffs.holder:IsShown() and not bars.holder:IsShown() and buffs.container == nil and bars.container == nil,
        "tracked: nothing shown and nothing built while off")
    local topBefore = anchorY(ns.modules.Cooldowns.rows.cdTop.holder)
    local primaryBefore = anchorY(ns.modules.ResourceBars.primary)

    -- Buffs: a block on top; the rest of the stack stays where it was.
    ns.db.buffs.enabled = true
    ns.RefreshAll()
    layout.Apply()
    check(buffs.holder:IsShown() and buffs.container ~= nil, "tracked buffs: built when switched on")
    check(anchorY(ns.modules.Cooldowns.rows.cdTop.holder) == topBefore and anchorY(ns.modules.ResourceBars.primary) == primaryBefore,
        "tracked buffs: the line sits on top; nothing under it moves")
    check(anchorY(buffs.holder) > topBefore, "tracked buffs: above the top cooldown row")
    local set = buffs.container.__candidates.includeSpellIDs
    check(next(set) == nil and buffs.container.__maxFrames == 0,
        "tracked buffs: nothing built in; with nothing ticked in the Cooldown Manager nothing shows")
    local button = buffs.container.__button
    check(button and button.__icon ~= nil and button.__stacks ~= nil and button.__pandemic ~= nil,
        "tracked buffs: the engine drives the icon, the stack count and the about-to-expire border")

    -- The Cooldown Manager's list, additions by ID, hiding.
    state.cdmTracked = { buff = { { spellID = 5217, linked = { 5218 } } } }
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    set = buffs.container.__candidates.includeSpellIDs
    check(set[5217] and set[5218] and not set[408255] and not set[16886],
        "tracked buffs: exactly the Cooldown Manager's entries with their linked auras")
    -- The Cooldown Manager looks at the player, then the target (owner, 2026-12-04).
    local target = buffs.target
    check(buffs.container.__unit == "player" and buffs.container.__filter == "HELPFUL",
        "tracked buffs: the player's helpful auras")
    check(target and target.__unit == "target" and target.__filter == "HARMFUL|PLAYER"
        and target.__candidates.includeSpellIDs[5217] and target.__maxFrames == ns.db.buffs.max,
        "tracked buffs: and the player's own harmful auras on the target, from the same list")
    check(buffs.container.__button:GetWidth() == ns.db.buffs.size and buffs.container.__button:GetHeight() == ns.db.buffs.size
        and target.__button:GetWidth() == ns.db.buffs.size,
        "tracked buffs: a button has the icon's size (the container doesn't size them; 0x0 showed nothing)")
    check(target.__points[1][1] == "TOPLEFT" and target.__points[1][2] == buffs.container and target.__points[1][3] == "TOPRIGHT",
        "tracked buffs: the target's follow the player's")
    local rereads = target.__rereads or 0
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check((target.__rereads or 0) == rereads + 1, "tracked buffs: a new target is read again")
    check(buffs.container.__maxFrames == ns.db.buffs.max and buffs.container.__groupLayout.elementWidth == ns.db.buffs.size,
        "tracked buffs: count and size follow the settings")
    table.insert(ns.db.buffs.extra, 13494)
    ns.db.buffs.hidden[5217] = true
    ns.RefreshAll()
    set = buffs.container.__candidates.includeSpellIDs
    check(set[13494] and not set[5217] and not set[5218], "tracked buffs: an added ID shows, a hidden entry doesn't")
    ns.db.buffs.extra = {}
    ns.RefreshAll()
    check(buffs.container.__maxFrames == 0, "tracked buffs: an empty list shows nothing, not every buff")
    ns.db.buffs.hidden = {}
    state.cdmTracked = nil

    -- A form switched off hides the icons and keeps the room.
    ns.db.buffs.showIn.cat = false
    ns.RefreshAll()
    layout.Apply()
    check(not buffs.live:IsShown() and buffs.holder:IsShown() and anchorY(ns.modules.Cooldowns.rows.cdTop.holder) == topBefore,
        "tracked buffs: a form switched off hides them, the room stays")
    ns.db.buffs.showIn.cat = true

    -- In combat nothing is built or re-anchored; it waits for the end of combat.
    ns.db.bars.enabled = true
    setCombat(true)
    ns.RefreshAll()
    check(bars.container == nil, "tracked bars: not built in combat")
    setCombat(false)
    check(bars.container ~= nil, "tracked bars: built when combat ends")
    local bar = bars.container.__button
    check(bar and bar.__durationBar ~= nil and bar.__spellName ~= nil and bar.__durationText ~= nil and bar.__icon ~= nil,
        "tracked bars: the engine drives the bar, the name, the time left and the icon")
    check(next(bars.container.__candidates.includeSpellIDs) == nil, "tracked bars: nothing built in either")
    check(bars.target and bars.target.__unit == "target" and bars.target.__points[1][2] == bars.container
        and bars.target.__points[1][3] == (ns.db.bars.grow == "UP" and "TOPLEFT" or "BOTTOMLEFT"),
        "tracked bars: the target's bars follow the player's")
    check(bars.container.__button:GetWidth() == (ns.db.bars.width > 0 and ns.db.bars.width or ns.db.hud.width)
        and bars.container.__button:GetHeight() == math.max(6, ns.db.bars.height),
        "tracked bars: a button has the bar's size")

    -- The bars hang under the HUD, past the cast bar when it is there too; or above.
    local castWas = ns.db.castbar.enabled
    ns.db.castbar.enabled = false
    ns.RefreshAll()
    layout.Apply()
    local under = anchorY(bars.holder)
    check(under < layout.bottom, "tracked bars: under the HUD")
    ns.db.castbar.enabled = true
    ns.RefreshAll()
    layout.Apply()
    check(anchorY(bars.holder) < under, "tracked bars: past the cast bar's place")
    ns.db.castbar.enabled = false
    ns.db.bars.place = "ABOVE"
    ns.RefreshAll()
    layout.Apply()
    check(anchorY(bars.holder) > layout.top, "tracked bars: or above it")
    ns.db.bars.place = "BELOW"

    -- Fixed places (a player, 2026-12-24): off by default; a place per entry in the Cooldown
    -- Manager's order, the player's additions last; no reload to switch.
    check(ns.db.buffs.fixed == false and ns.db.bars.fixed == false and buffs.slots == nil and bars.slots == nil,
        "fixed places: off by default, nothing built")
    state.cdmTracked = { buff = { { spellID = 5217, linked = { 5218 } }, { spellID = 16886 } } }
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    ns.db.buffs.extra = { 13494 }
    ns.db.buffs.fixed = true
    setCombat(true)
    ns.RefreshAll()
    check(buffs.slots == nil, "fixed places: not built in combat")
    setCombat(false)
    local own, theirs = buffs.slots and buffs.slots.player, buffs.slots and buffs.slots.target
    check(own and own.__unit == "player" and theirs.__unit == "target" and own.__enabled and not buffs.container.__enabled
        and buffs.container.__maxFrames == 0, "fixed places: their own containers; the flowing ones are off")
    local one, two, three = own.__slots.place1, own.__slots.place2, own.__slots.place3
    check(one.candidates.includeSpellIDs[5217] and one.candidates.includeSpellIDs[5218] and not one.candidates.includeSpellIDs[16886]
        and two.candidates.includeSpellIDs[16886] and three.candidates.includeSpellIDs[13494] and not own.__slots.place4,
        "fixed places: one entry each, in order, additions last")
    check(one.filter == "HELPFUL" and theirs.__slots.place1.filter == "HARMFUL|PLAYER", "fixed places: the same filters")
    local size, gap = ns.db.buffs.size, ns.db.buffs.gap
    check(two.button.__points[1][2] == buffs.places[2] and theirs.__slots.place2.button.__points[1][2] == buffs.places[2]
        and buffs.places[2].__points[1][4] - buffs.places[1].__points[1][4] == size + gap
        and buffs.places[1].__points[1][4] == -(3 * size + 2 * gap) / 2 and two.button:GetWidth() == size,
        "fixed places: side by side, centred, anchored and sized")
    rereads = theirs.__rereads or 0
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check((theirs.__rereads or 0) == rereads + 1, "fixed places: a new target is read again")
    ns.db.buffs.hidden[5217] = true
    ns.RefreshAll()
    check(one.candidates.includeSpellIDs[16886] and two.enabled and not three.enabled and not theirs.__slots.place3.enabled,
        "fixed places: a hidden entry gives up its place")
    ns.db.buffs.hidden = {}
    local mostWas = ns.db.buffs.max
    ns.db.buffs.max = 1
    ns.RefreshAll()
    check(one.enabled and not two.enabled and not three.enabled, "fixed places: no more than the most shown")
    ns.db.buffs.max = mostWas
    ns.db.buffs.fixed = false
    ns.RefreshAll()
    check(not own.__enabled and not theirs.__enabled and not one.enabled and buffs.container.__enabled
        and buffs.container.__maxFrames == mostWas, "fixed places: switched off, the line flows again")
    ns.db.buffs.extra = {}
    state.cdmTracked = nil
    ns.db.bars.extra, ns.db.bars.fixed = { 5217, 13494 }, true
    ns.RefreshAll()
    local slot = bars.slots and bars.slots.player.__slots.place2
    check(slot and slot.button.__durationBar ~= nil and slot.button.__points[1][2] == bars.places[2]
        and bars.places[2].__points[1][5] == -(math.max(6, ns.db.bars.height) + ns.db.bars.gap),
        "fixed places: the bars too, one under the other")
    check(tracked.Diagnose()[2]:find("fixed places 2", 1, true) ~= nil, "fixed places: named in the status")
    ns.db.bars.extra, ns.db.bars.fixed = {}, false
    ns.RefreshAll()

    -- A look the buttons weren't built with asks for a reload.
    check(not tracked.NeedsReload(), "tracked: built with the current look")
    ns.db.bars.showName = false
    check(tracked.NeedsReload(), "tracked: a changed look asks for a reload")
    ns.db.bars.showName = true

    -- Preview: samples drawn with plain frames.
    ns.SetPreview("cat")
    ns.RefreshAll()
    check(buffs.demo:IsShown() and #buffs.samples > 0 and buffs.samples[1]:IsShown() and not buffs.live:IsShown(),
        "tracked buffs: preview shows samples")
    check(bars.demo:IsShown() and #bars.samples > 0 and bars.samples[1].part.name:GetText() ~= nil, "tracked bars: preview shows samples")
    ns.SetPreview(nil)
    ns.RefreshAll()
    check(not buffs.demo:IsShown() and buffs.live:IsShown(), "tracked: preview off puts the real ones back")

    ns.db.castbar.enabled = castWas
    ns.db.buffs.enabled, ns.db.bars.enabled = false, false
    ns.RefreshAll()
    layout.Apply()
    check(not buffs.holder:IsShown() and not bars.holder:IsShown() and anchorY(ns.modules.Cooldowns.rows.cdTop.holder) == topBefore,
        "tracked: switched off again, the HUD is as it was")
    clean("tracked")
end
section_tracked()

local function section_range()
    -- Player request, 2026-11-21: abilities out of range turn grey (a hint, its own switch).
    local CD = ns.modules.Cooldowns
    setCombat(false)
    setForm(1)
    state.target = true
    ns.RefreshAll()
    local top = CD.rows.cdTop
    local index
    for i, entry in ipairs(top.entries) do
        if entry.id == 1822 then index = i end
    end
    check(index ~= nil and state.rangeArmed and state.rangeArmed[1822], "range: the row's spells are armed for range events")
    local icon = top.icons[index]
    state.outOfRange = { [1822] = true }
    Mock.Fire("SPELL_RANGE_CHECK_UPDATE", 1822, false, true)
    Mock.Advance(0.05)
    local r, g, b = icon.texture:GetVertexColor()
    check(r ~= nil and r > g and g < 0.5, "range: out of range tints the icon")
    state.outOfRange = { [1822] = false }
    Mock.Fire("SPELL_RANGE_CHECK_UPDATE", 1822, true, true)
    Mock.Advance(0.05)
    r, g, b = icon.texture:GetVertexColor()
    check(r == 1 and g == 1 and b == 1, "range: back in range, back to white")
    state.outOfRange = { [1822] = true }
    setCombat(true)
    Mock.Fire("SPELL_RANGE_CHECK_UPDATE", 1822, false, true)
    Mock.Advance(0.05)
    r, g, b = icon.texture:GetVertexColor()
    check(r == 1, "range: a secret answer reads as in range")
    setCombat(false)
    ns.db.hints.outOfRange = false
    ns.RefreshAll()
    Mock.Fire("SPELL_RANGE_CHECK_UPDATE", 1822, false, true)
    Mock.Advance(0.05)
    r = icon.texture:GetVertexColor()
    check(r == 1 and not state.rangeArmed[1822], "range: switched off, no tint and nothing armed")
    ns.db.hints.outOfRange = true
    state.outOfRange = nil
    ns.RefreshAll()
    clean("range")
end
section_range()

local function section_roar_in_list()
    -- Owner, 2026-11-23: Demoralizing Roar in the druid list (the Cooldown Manager offers it only
    -- as a bar), never in a row by default.
    local entry = ns.Spells.CatalogueEntry(99)
    check(entry ~= nil and entry.row == nil and entry.forms == "bear", "roar: in the druid list, no default row")
end
section_roar_in_list()

local function section_starfire_in_list()
    -- Pelluma, 2026-11-28: Eclipse's border needs a Starfire icon; the Cooldown Manager has none.
    local entry = ns.Spells.CatalogueEntry(2912)
    check(entry ~= nil and entry.row == nil and entry.forms == "caster", "starfire: in the druid list, no default row")
    local inRow = false
    for _, rowKey in ipairs({ "cdTop", "cdBottom" }) do
        for _, e in ipairs(ns.modules.Cooldowns.rows[rowKey].entries) do
            if e.id == 2912 then inRow = true end
        end
    end
    check(not inRow, "starfire: not in a row unless the player adds it")
end
section_starfire_in_list()

local function section_clearcast_sound()
    -- Owner, 2026-11-22: a fixed sound of the player's own on Clearcasting's proc.
    local played = {}
    local saved = PlaySoundFile
    PlaySoundFile = function(path, channel)
        played[#played + 1] = path .. "|" .. tostring(channel)
        return true, 1
    end
    ns.db.sounds.clearcast = { enabled = true, path = [[Interface\AddOns\MiaoSounds\cc.ogg]], channel = "SFX" }
    ns.Fire("CLEARCAST_CHANGED", true, true)
    check(played[1] == [[Interface\AddOns\MiaoSounds\cc.ogg|SFX]], "clearcast sound: plays on a new proc")
    ns.Fire("CLEARCAST_CHANGED", false)
    ns.Fire("CLEARCAST_CHANGED", true, false)
    check(#played == 1, "clearcast sound: not when the proc was already up (reload, login)")
    ns.db.sounds.clearcast.enabled = false
    ns.Fire("CLEARCAST_CHANGED", true, true)
    check(#played == 1, "clearcast sound: off by its switch")
    ns.db.sounds.clearcast = { enabled = false, path = "", channel = "Master" }
    PlaySoundFile = saved
    clean("clearcast sound")
end
section_clearcast_sound()

local function section_barkskin_forms()
    -- Player report, 2026-11-21: Barkskin faded in Cat and Bear Form; on Forever it's every form.
    for _, kind in ipairs({ "cat", "bear", "moonkin", "travel", "caster" }) do
        check(ns.Spells.UsableInForm(22812, kind), "barkskin: usable in " .. kind)
    end
    check(not ns.Spells.UsableInForm(29166, "cat"), "barkskin: other caster spells still fade (Innervate in Cat Form)")
end
section_barkskin_forms()

local function section_mana_text()
    -- Owner, 2026-11-20 (CurseForge report): mana text shows on the default 6-high row.
    local bars = ns.modules.ResourceBars
    ns.db.mana.text = "value"
    ns.db.secondary.height = 6
    ns.db.energy.showIn.caster = false
    setForm(1)
    ns.RefreshAll()
    check(bars.mana.textMode == "value", "mana text: shown on a 6-high row")
    local _, fontSize = bars.mana.text:GetFont()
    check(fontSize and fontSize <= 9, "mana text: smaller font on a low row")
    ns.db.secondary.height = 4
    ns.RefreshAll()
    check(bars.mana.textMode == "none", "mana text: dropped below a height of 5")
    ns.db.secondary.height = 6
    ns.db.mana.text = "none"
    ns.db.energy.showIn.caster = true
    ns.RefreshAll()
    clean("mana text")
end
section_mana_text()

local function section_hint_off_alpha()
    -- Seen in game 2026-11-20: a hint turned off gave SetAlpha(false), the error stopped the target
    -- change, and the ? on the bleeds never showed.
    local hints = ns.modules.Hints
    ns.db.hints.showPool = false
    ns.db.hints.showBite = false
    setForm(1)
    setCombat(true)
    ns.RefreshAll()
    state.target = true
    state.targetGUID = "Creature-0-1-2-3-2001-0000000001"
    state.creatureType = { "Undead", 6 }
    local ok, err = pcall(Mock.Fire, "PLAYER_TARGET_CHANGED")
    check(ok, "hint off: target change runs without an error " .. tostring(err))
    check(hints.immune.rake:IsShown() and hints.immune.rake.question:IsShown(), "hint off: the ? still shows")
    ns.db.hints.showPool = true
    ns.db.hints.showBite = true
    setCombat(false)
    state.creatureType = nil
    state.targetGUID = nil
    Mock.Fire("PLAYER_TARGET_CHANGED")
    ns.RefreshAll()
    clean("hint off alpha")
end
section_hint_off_alpha()

local function section_pounce()
    -- Owner, 2026-11-20: Pounce is a bleed; its bleed is another spell, so the game's Cooldown
    -- Manager can't show its time.
    local hints = ns.modules.Hints
    local cooldowns = ns.modules.Cooldowns
    local POUNCE, BLEED = 9005, 9007
    state.cdm.utility[#state.cdm.utility + 1] = POUNCE
    state.known[POUNCE] = true
    setForm(1)
    setCombat(false)
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    ns.RefreshAll()
    Mock.Advance(0.5)
    local icon = cooldowns.FindIcon("Spell " .. POUNCE)
    check(icon ~= nil and hints.debuffs.pounce.container ~= nil and hints.debuffs.pounce.anchoredTo == icon, "pounce: bleed timer built on the Pounce icon")
    local wanted = hints.debuffs.pounce.ranks
    check(wanted[1] == BLEED, "pounce: the timer follows the bleed's spell, not Pounce's")
    state.target = true
    state.targetGUID = "Creature-0-1-2-3-3001-0000000001"
    state.creatureType = { "Undead", 6 }
    Mock.Fire("PLAYER_TARGET_CHANGED")
    Mock.Advance(0.05)
    check(hints.immune.pounce:IsShown() and hints.immune.pounce.question:IsShown(), "pounce: a ? on Pounce too")
    -- Its IMMUNE may be the stun's: no verdict from Pounce.
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", POUNCE)
    Mock.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 1)
    Mock.Advance(1.5)
    check(hints.bleedTarget.verdict == nil, "pounce: an IMMUNE after Pounce decides nothing")
    state.creatureType = nil
    state.targetGUID = nil
    Mock.Fire("PLAYER_TARGET_CHANGED")
    table.remove(state.cdm.utility)
    Mock.Fire("COOLDOWN_VIEWER_DATA_LOADED")
    Mock.Advance(0.5)
    clean("pounce")
end
section_pounce()

local function section_tenths()
    -- Owner, 2026-11-20: an option for one decimal on the countdown numbers; off by default.
    local cooldowns = ns.modules.Cooldowns
    local hints = ns.modules.Hints
    setForm(1)
    ns.RefreshAll()
    local icon = cooldowns.rows.cdTop.icons[1]
    check(ns.db.icons.tenthsBelow == 0 and icon.cooldown:GetCountdownMillisecondsThreshold() == 0, "tenths: off by default, the game's own")
    ns.db.icons.tenthsBelow = 10
    ns.RefreshAll()
    check(icon.cooldown:GetCountdownMillisecondsThreshold() == 10, "tenths: cooldown icons show a decimal below 10 s")
    check(hints.NeedsReload(), "tenths: the aura timers ask for a /reload")
    ns.db.icons.tenthsBelow = 0
    ns.RefreshAll()
    check(icon.cooldown:GetCountdownMillisecondsThreshold() == 0, "tenths: back to the game's own")
    clean("tenths")
end
section_tenths()

local function section_others_mark()
    -- Owner, 2026-11-20: shared debuffs count anyone's; someone else's gets a green + the size of the ?.
    local hints = ns.modules.Hints
    local ff = hints.debuffs.faerieFire
    check(ff.container ~= nil and ff.container.__filter == "HARMFUL", "others: Faerie Fire's timer counts anyone's")
    local others = ff.othersContainer
    check(others ~= nil and others.__filter == "HARMFUL|!PLAYER", "others: a second timer for someone else's only")
    local plus = others and others.__button and others.__button.othersPlus
    check(plus ~= nil and plus:GetText() == "+", "others: its button shows a +")
    check(others and others.__maxFrames == 1, "others: on by default")
    check(hints.debuffs.demoRoar.shared == true, "others: Demoralizing Roar too (built once its icon is in a row)")
    check(hints.debuffs.rip.othersContainer == nil, "others: not on our own bleeds")
    local function has(list, id)
        for _, v in ipairs(list) do
            if v == id then
                return true
            end
        end
        return false
    end
    check(has(hints.debuffs.demoRoar.ranks, 11556) and has(hints.debuffs.demoRoar.ranks, 19285)
        and has(hints.debuffs.demoRoar.ranks, 440667) and has(hints.debuffs.demoRoar.ranks, 9898),
        "others: Roar's timer counts Demoralizing Shout, Hex of Weakness and Vindication (same slot in the sim)")
    check(has(ff.ranks, 11717) and has(ff.ranks, 770), "others: Faerie Fire's timer counts Curse of Recklessness")
    ns.db.hints.othersMark = false
    Mock.Fire("PLAYER_TARGET_CHANGED")
    check(others.__maxFrames == 0, "others: switched off")
    ns.db.hints.othersMark = true
    Mock.Fire("PLAYER_TARGET_CHANGED")
    clean("others mark")
end
section_others_mark()

local function section_bear_timers()
    local row = ns.modules.Cooldowns.rows.cdTop
    ns.db.cdTop.enabled = true
    ns.db.cdTop.source = "custom"
    ns.db.cdTop.list = {}
    ns.db.cdBottom.enabled = false
    local bear = ns.db.hints.bear
    local roarTimer = ns.modules.Hints.debuffs.demoRoar
    check(bear.forceRoar == false and bear.stoneshieldTimer == false and bear.maulQueued == true, "bear slots: both icons off by default, Maul's check on")
    -- Owner, 2026-12-24: no icon in a row unless the player asks for it.
    setForm(8)
    check(#row.displayEntries == 0 and next(row.timerIcons) == nil, "bear slots: switched off, nothing is added in Bear Form")
    local knewRoar = state.known[99]
    state.known[99] = true
    ns.db.cdTop.list = { 99 }
    ns.RefreshAll()
    local own = row.icons[1]
    check(#row.displayEntries == 1 and not row.displayEntries[1].timer and roarTimer.icon == own and roarTimer.holder:IsShown(),
        "bear slots: switched off, a Roar icon the player added keeps its own timer")
    bear.forceRoar = true
    ns.RefreshAll()
    check(#row.displayEntries == 1 and row.displayEntries[1].timer == "demoRoar" and row.icons[1] == row.timerIcons.demoRoar
        and not own:IsShown() and not roarTimer.holder:IsShown(), "bear slots: switched on, it takes that icon's place, one timer only")
    check(#row.entries == 1 and not row.entries[1].timer, "bear slots: the player's list is left alone")
    bear.forceRoar = false
    ns.RefreshAll()
    check(#row.displayEntries == 1 and row.icons[1] == own and own:IsShown() and not row.timerIcons.demoRoar:IsShown() and roarTimer.holder:IsShown(),
        "bear slots: switched off again, the player's icon is back")
    ns.db.cdTop.list = {}
    state.known[99] = knewRoar
    setForm(1)
    bear.forceRoar, bear.stoneshieldTimer = true, true
    ns.RefreshAll()
    local roar, potion = row.timerIcons.demoRoar, row.timerIcons.stoneshield
    check(not roar:IsShown() and not potion:IsShown(), "bear slots stay hidden in Cat Form")
    setCombat(true)
    state.target = true
    setForm(8)
    check(roar:IsShown() and potion:IsShown() and #row.entries == 0, "bear slots appear on a combat shift with an empty cooldown list")
    local function container(icon, filter)
        for _, child in ipairs({ icon:GetChildren() }) do
            if child.__filter == filter then return child end
        end
    end
    local debuff = container(roar, "HARMFUL")
    local other = container(roar, "HARMFUL|!PLAYER")
    local buff = container(potion, "HELPFUL")
    check(debuff and debuff.__unit == "target" and debuff.__maxFrames == 1, "one AP reduction debuff on the target")
    check(other and other.__unit == "target" and other.__maxFrames == 1, "another player's shared debuff still gets a plus")
    local ids = debuff.__candidates.includeSpellIDs
    check(ids[9898] and ids[11556] and ids[440667] and ids[19285], "AP slot filters Roar, Shout, Vindication and existing equivalents")
    check(buff and buff.__unit == "player" and buff.__candidates.includeSpellIDs[17540], "Stoneshield watches the player's armor aura")
    check(debuff.__button.__icon and debuff.__button.__durationCooldown and buff.__button.__icon and buff.__button.__durationCooldown,
        "both active auras have a Blizzard icon and countdown binding")
    check(roar.texture.__vertex[2] == 0.25 and potion.texture.__vertex[1] == 0.45, "inactive icons distinguish missing AP reduction from an inactive potion")
    local rereads = debuff.__rereads or 0
    state.target = false
    Mock.Fire("PLAYER_TARGET_CHANGED")
    Mock.Advance(0.05)
    check(debuff.__rereads == rereads + 1 and roar.texture.__vertex[1] == 0.45, "target change refreshes AP aura and clears the warning")
    setForm(1)
    check(not roar:IsShown() and not potion:IsShown(), "bear slots disappear when leaving form")
    setCombat(false)
    bear.forceRoar, bear.stoneshieldTimer = false, false
    ns.RefreshAll()
    clean("bear timers")
end
section_bear_timers()

-- Blizzard's list code in small: the parts of its three mixins NativeCDM.lua runs on a copy.
-- saved = { order = { cooldown IDs }, category = { [id] = category }, alerts = { [id] = list } }
local layoutVersion = 0
local function mockCDMCopy(saved)
    CreateFromMixins = function(mixin)
        local object = {}
        for key, value in pairs(mixin) do object[key] = value end
        return object
    end
    layoutVersion = layoutVersion + 1
    C_CooldownViewer.GetLayoutData = function() return "1|" .. layoutVersion end
    CooldownViewerDataStoreSerializationMixin = { Init = function(self, manager, storage)
        assert(storage and storage:GetSerializedData() == "1|" .. layoutVersion, "the copy reads the saved layout")
        manager.layout = saved
        manager:SetHasPendingChanges(true)
    end }
    CooldownViewerLayoutManagerMixin = {
        Init = function() end,
        NotifyListeners = function() error("the copy sent the game's event") end,
        SetHasPendingChanges = function() error("the copy sent the game's event") end,
        SwitchToBestLayoutForSpec = function() end,
        GetAlerts = function(self, id) return self.layout.alerts and self.layout.alerts[id] end,
    }
    CooldownViewerSettingsDataProviderMixin = {
        SetLayoutManager = function(self, manager) self.manager = manager end,
        MarkDirty = function(self) self.dirty = true end,
        GetDisplayData = function(self) return self.data end,
        CheckBuildDisplayData = function(self)
            if saved.broken then error("not readable") end
            local data = { orderedCooldownIDs = {}, cooldownInfoByID = {} }
            local function add(id, category)
                if data.cooldownInfoByID[id] then return end
                local info = C_CooldownViewer.GetCooldownViewerCooldownInfo(id)
                info.category = saved.category and saved.category[id] or category
                data.cooldownInfoByID[id] = info
                table.insert(data.orderedCooldownIDs, id)
            end
            local place = {}
            for category = 0, 3 do
                for _, id in ipairs(C_CooldownViewer.GetCooldownViewerCategorySet(category, false)) do
                    place[id] = place[id] or category
                end
            end
            for _, id in ipairs(saved.order or {}) do add(id, place[id]) end
            for category = 0, 3 do
                for _, id in ipairs(C_CooldownViewer.GetCooldownViewerCategorySet(category, false)) do add(id, category) end
            end
            self.data = data
        end,
    }
    return function()
        CreateFromMixins, C_CooldownViewer.GetLayoutData = nil, nil
        CooldownViewerDataStoreSerializationMixin, CooldownViewerLayoutManagerMixin = nil, nil
        CooldownViewerSettingsDataProviderMixin = nil
    end, function() layoutVersion = layoutVersion + 1 end
end

local function section_cdm_copy()
    -- Reading the game's own list object tainted it: SetHiddenGroupBuffs blocked in our name (2026-12-28).
    local Native = ns.modules.NativeCDM
    local savedCdm, savedTracked = state.cdm, state.cdmTracked
    local touched = 0
    local function trap() touched = touched + 1 return {} end
    local names = { "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer", "BuffBarCooldownViewer" }
    for _, name in ipairs(names) do _G[name] = { GetCooldownIDs = trap } end
    CooldownViewerSettings = { GetLayoutManager = trap, GetDataProvider = trap }
    state.cdm = { essential = { 5217, 1079 }, utility = { 22812 } }
    state.cdmTracked = { buff = { { spellID = 16870 }, { spellID = 777001 } }, bar = {} }
    local layout = { order = { 1079, 5217, 777001, 16870 }, category = { [22812] = 0 }, alerts = { [1079] = { { 1, 5, 1 } } } }
    local drop, changed = mockCDMCopy(layout)
    local function list(ids) return table.concat(ids or { "nil" }, " ") end
    Mock.Advance(1)
    check(list(Native.Spells("essential")) == "1079 5217 22812", "cdm copy: the player's order and rows")
    local tracked = Native.Tracked("buff")
    check(tracked[1].id == 777001 and tracked[2].id == 16870, "cdm copy: tracked buffs in the player's order")
    check(#Native.Alerts(1079) == 1 and Native.Alerts(5217) == nil, "cdm copy: the player's alerts")
    layout.order = { 5217, 1079 }
    changed()
    Mock.Advance(0.1)
    check(list(Native.Spells("essential")) == "5217 1079 22812", "cdm copy: a saved change is picked up")
    layout.broken = true
    Mock.Advance(0.1)
    check(list(Native.Spells("essential")) == "5217 1079 22812", "cdm copy: unreadable, the last good list stays")
    ns.RefreshAll()
    check(touched == 0, "cdm copy: the game's own objects are never asked")
    drop()
    for _, name in ipairs(names) do _G[name] = nil end
    CooldownViewerSettings = nil
    state.cdm, state.cdmTracked = savedCdm, savedTracked
end

local function section_cdm_sounds()
    -- A player, 2026-12-25: the Cooldown Manager's sound alerts went silent with its display hidden.
    local Alerts = ns.modules.CdmAlerts
    local saved = { cdm = state.cdm, tracked = state.cdmTracked, display = state.cvars.cooldownViewerEnabled,
        known = state.known[5217], info = C_CooldownViewer.GetCooldownViewerCooldownInfo }
    check(ns.db.sounds.inheritCDM == false, "cdm sounds: off by default")
    setCombat(false)
    setForm(1)
    Enum.CooldownViewerAlertEventType = { Available = 1, PandemicTime = 2, OnCooldown = 3, ChargeGained = 4, OnAuraApplied = 5, OnAuraRemoved = 6 }
    Enum.CooldownViewerAlertType = { Sound = 1, Visual = 2 }
    Enum.CooldownViewerSound = { TextToSpeech = 0, Cat = 1 }
    Enum.UnitAuraSoundTrigger = { Added = 0, ApplicationsIncreased = 1, Removed = 2 }
    CooldownViewerSoundData = { [1] = { { soundEnum = 1, soundKitID = 316401 } } }
    local alerts = {
        [5217] = { { 1, 1, 1 }, { 1, 3, 0 }, { 2, 1, 1 } }, -- ready: cat; on cooldown: spoken; a glow
        [16870] = { { 1, 5, 0 }, { 1, 6, 1 } }, -- Clearcasting: spoken when up, cat when gone
        [1079] = { { 1, 5, 1 }, { 1, 2, 1 } }, -- Rip on the target: cat; about to run out
        [777001] = { { 1, 5, 1 }, { 1, 6, 0 } }, -- a trinket's proc: cat; spoken when gone
    }
    local dropCopy = mockCDMCopy({ alerts = alerts })
    C_CooldownViewer.GetCooldownViewerCooldownInfo = function(id)
        local info = saved.info(id)
        info.selfAura = id ~= 1079
        return info
    end
    local held, handles, spoken, kits = {}, 0, {}, {}
    C_UnitAuras.AddAuraSound = function(trigger, info)
        if state.combat then error("AddAuraSound in combat") end
        handles = handles + 1
        held[handles] = string.format("%d %s %d %s", trigger, info.unitToken, info.spellID, tostring(info.soundFileID))
        return handles
    end
    C_UnitAuras.RemoveAuraSound = function(handle) held[handle] = nil end
    C_VoiceChat = { SpeakText = function(_, text) spoken[#spoken + 1] = text end }
    C_Sound = { PlaySoundWithOptions = function(options) kits[#kits + 1] = options.soundKitID end }
    local function holds(text)
        for _, value in pairs(held) do
            if value == text then return true end
        end
        return false
    end
    state.known[5217] = true
    local knewRip = state.known[1079]
    state.known[1079] = true
    state.cdm = { essential = { 5217 }, utility = {} }
    state.cdmTracked = { buff = { { spellID = 16870 }, { spellID = 777001 } }, bar = { { spellID = 1079 } } }
    state.cvars.cooldownViewerEnabled = false

    ns.RefreshAll()
    check(next(held) == nil and Alerts.Summary() == 0, "cdm sounds: nothing read or registered while off")
    ns.db.sounds.inheritCDM = true
    ns.RefreshAll()
    local count, limited, never = Alerts.Summary()
    check(count == 8 and #never == 1 and #limited == 1, "cdm sounds: every sound alert found, the limits told (" .. count .. ")")
    check(holds("0 player 777001 7466002") and holds("2 player 16870 7466002"), "cdm sounds: buff sounds registered with the client")
    check(not holds("0 target 1079 7466002"), "cdm sounds: a debuff of ours waits for our cast, not anyone's")

    ns.UI.RebuildPage("sounds")
    clean("cdm sounds page")
    Mock.Advance(3)
    setCombat(true)
    state.cooldowns[5217] = { isActive = true, isOnGCD = true }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    check(#spoken == 0, "cdm sounds: the global cooldown is no cooldown")
    state.cooldowns[5217] = { isActive = true, isOnGCD = false, start = Mock.time, duration = 30 }
    Mock.Fire("SPELL_UPDATE_COOLDOWN")
    check(#spoken == 1 and spoken[1] == ns.Spells.Name(5217) and #kits == 0, "cdm sounds: on cooldown, the name is read aloud")
    Mock.Advance(1)
    state.cooldowns[5217] = nil
    Mock.Advance(0.3)
    check(#kits == 1 and kits[1] == 316401, "cdm sounds: ready again, the chosen sound plays once")
    Mock.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 1079)
    check(#kits == 2, "cdm sounds: Rip cast, its sound plays")
    ns.Fire("CLEARCAST_CHANGED", true, true)
    check(#spoken == 2, "cdm sounds: Clearcasting read aloud in combat")
    ns.Fire("CLEARCAST_CHANGED", false)
    check(#kits == 2, "cdm sounds: its end is the client's to play, not twice")
    local before = handles
    ns.RefreshAll()
    check(handles == before, "cdm sounds: nothing is registered in combat")
    setCombat(false)
    check(handles > before, "cdm sounds: a change in combat is applied after it")

    Mock.Fire("UNIT_AURA", "player", { addedAuras = { { spellId = 777001, auraInstanceID = 5 } } })
    Mock.Fire("UNIT_AURA", "player", { removedAuraInstanceIDs = { 5 } })
    check(#spoken == 3 and #kits == 2, "cdm sounds: out of combat a readable buff's end is read aloud")

    state.cvars.cooldownViewerEnabled = true
    Mock.Fire("CVAR_UPDATE", "cooldownViewerEnabled", "1")
    check(next(held) == nil and Alerts.Summary() == 0, "cdm sounds: silent while the game shows its own display")
    state.cvars.cooldownViewerEnabled = false
    Mock.Fire("CVAR_UPDATE", "cooldownViewerEnabled", "0")
    check(next(held) ~= nil, "cdm sounds: back when it is hidden again")
    ns.db.sounds.inheritCDM = false
    ns.RefreshAll()
    check(next(held) == nil, "cdm sounds: switched off, nothing stays registered")

    state.known[5217], state.known[1079] = saved.known, knewRip
    state.cdm, state.cdmTracked, state.cvars.cooldownViewerEnabled = saved.cdm, saved.tracked, saved.display
    C_CooldownViewer.GetCooldownViewerCooldownInfo = saved.info
    C_UnitAuras.AddAuraSound, C_UnitAuras.RemoveAuraSound = nil, nil
    dropCopy()
    CooldownViewerSoundData, C_VoiceChat, C_Sound = nil, nil, nil
    Enum.CooldownViewerAlertEventType, Enum.CooldownViewerAlertType, Enum.CooldownViewerSound, Enum.UnitAuraSoundTrigger = nil, nil, nil, nil
    ns.RefreshAll()
    clean("cdm sounds")
end
section_cdm_sounds()
section_cdm_copy()

local function section_all_forms()
    -- A PvP player, 2026-12-27: every form's abilities and their time left in every form.
    local D, CD = ns.modules.Hints.debuffs, ns.modules.Cooldowns
    local row = CD.rows.cdTop
    local list = { 1079, 9904, 1235827, 8921, 5570, 8936, 774, 2912 }
    local knew = {}
    for _, id in ipairs(list) do
        knew[id], state.known[id] = state.known[id] or false, true
    end
    check(ns.db.icons.allForms == false, "all forms: off by default")
    ns.db.cdTop.enabled, ns.db.cdTop.source, ns.db.cdTop.offForm = true, "custom", "hide"
    ns.db.cdTop.list = list
    setCombat(false)
    setForm(1)
    ns.RefreshAll()
    local function has(id)
        for _, entry in ipairs(row.displayEntries) do
            if entry.id == id then return true end
        end
        return false
    end
    check(has(1079) and not has(1235827) and not has(8921), "all forms: off, the row keeps to the form")
    check(not D.regrowth.holder:IsShown() and not D.rejuvenation.holder:IsShown() and not D.regrowth.container,
        "all forms: off, no Regrowth or Rejuvenation timer")

    ns.db.icons.allForms = true
    ns.RefreshAll()
    local names = { "rip", "rake", "lacerate", "moonfire", "insectSwarm", "regrowth", "rejuvenation" }
    for _, form in ipairs({ 1, 8, 31, 3, 0 }) do
        setForm(form ~= 0 and form or nil)
        local kind = ns.Forms.kind
        check(#row.displayEntries == #list, "all forms: every ability in " .. kind)
        for _, key in ipairs(names) do
            check(D[key].icon and D[key].container and D[key].holder:IsShown() and D[key].anchoredTo == D[key].icon,
                "all forms: " .. key .. " timer in " .. kind)
        end
        check(D.eclipse.holder:IsShown() == (kind == "moonkin"), "all forms: Eclipse's hint only in Moonkin Form, " .. kind)
    end
    check(D.regrowth.container.__unit == "player" and D.regrowth.container.__filter == "HELPFUL|PLAYER"
        and D.rejuvenation.container.__candidates.includeSpellIDs[25299], "all forms: own HoTs on the player, every rank")

    -- Another form's ability keeps its colours and opacity.
    local usable = C_Spell.IsSpellUsable
    C_Spell.IsSpellUsable = function() return false, false end
    setCombat(true)
    setForm(8)
    local icon = CD.FindIcon(ns.Spells.Name(1079))
    check(icon and icon.texture.__vertex[1] == 1 and icon.texture.__vertex[2] == 1 and icon:GetAlpha() == ns.db.icons.readyAlpha,
        "all forms: Rip not dimmed or tinted in Bear Form")
    check(D.rip.holder:IsShown() and D.moonfire.holder:IsShown(), "all forms: timers stay through a combat shift")
    C_Spell.IsSpellUsable = usable
    setCombat(false)

    ns.db.hints.showRip = false
    ns.RefreshAll()
    check(not D.rip.holder:IsShown(), "all forms: a timer's own switch still counts")
    ns.db.hints.showRip = true
    ns.db.icons.allForms = false
    ns.RefreshAll()
    check(has(1235827) and not has(1079) and D.lacerate.holder:IsShown() and not D.rip.holder:IsShown()
        and not D.rejuvenation.holder:IsShown(), "all forms: switched off, everything is as before")

    -- Owner, 2026-12-31: only in battlegrounds.
    local place = IsInInstance
    local function go(inside, kind)
        IsInInstance = function() return inside, kind end
        Mock.Fire("PLAYER_ENTERING_WORLD")
        Mock.Advance(0.1)
    end
    check(ns.db.icons.allFormsBattleground == false, "battlegrounds only: off by default")
    go(true, "pvp")
    check(not has(1079), "battlegrounds only: off, a battleground changes nothing")
    go(false, "none")
    ns.db.icons.allFormsBattleground = true
    ns.RefreshAll()
    check(not has(1079) and not D.rip.holder:IsShown(), "battlegrounds only: nothing out in the world")
    go(true, "party")
    check(not has(1079), "battlegrounds only: nothing in a dungeon")
    go(true, "pvp")
    check(#row.displayEntries == #list and D.rip.holder:IsShown() and D.rejuvenation.holder:IsShown(),
        "battlegrounds only: everything in a battleground")
    go(false, "none")
    check(has(1235827) and not has(1079) and not D.rip.holder:IsShown() and not D.rejuvenation.holder:IsShown(),
        "battlegrounds only: gone after leaving")
    ns.db.icons.allForms = true
    ns.RefreshAll()
    check(has(1079), "all forms: always on works outside too")
    ns.db.icons.allForms, ns.db.icons.allFormsBattleground = false, false
    IsInInstance = place
    ns.RefreshAll()
    for _, id in ipairs(list) do
        state.known[id] = knew[id] or nil
    end
    ns.db.cdTop.list = {}
    setForm(1)
    ns.RefreshAll()
    clean("all forms")
end
section_all_forms()

print(string.format("%d passed, %d failed", tally.passed, tally.failed))
if tally.failed > 0 then
    os.exit(1)
end

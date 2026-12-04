-- Upgrade and robustness tests on real saved variables: one fixture per released version
-- (tests/fixtures/sv_v*.lua, made by tools/make_fixtures.py), or any saved-variables file given.
--     glua tests/run_upgrades.lua tests/fixtures/sv_v1.0.0.lua
--     glua tests/run_upgrades.lua "<WTF>/Account/<name>/SavedVariables/ForeverCatLitter.lua"
-- One file per run (each needs a fresh client). It checks the rules that matter most:
--   * the player's profile survives the upgrade (changed values kept, moved settings migrated,
--     export / import round trip),
--   * nothing errors: every form, in and out of combat, every options page, every switch flipped,
--   * nothing outside the addon changes without the player's action (game settings, addon list).
package.path = "tests/?.lua;" .. package.path
local Mock = require("wow_mock")
local path = assert(arg[1], "usage: glua tests/run_upgrades.lua <saved variables file>")

local realFormat = string.format
string.format = function(fmt, ...)
    local args = { ... }
    for i = 1, select("#", ...) do
        args[i] = Mock.Reveal(args[i])
    end
    return realFormat(fmt, unpack(args, 1, select("#", ...)))
end

local state = Mock.state
for _, id in ipairs({ 768, 5487, 9634, 783, 24858, 1322605, 5221, 1082, 1822, 1079, 22568, 6807, 5229, 22812, 29166, 2912, 407995 }) do
    state.known[id] = true
end
state.costs[5221] = { { type = 3, cost = 42 } }
state.cvars.cooldownViewerEnabled = true -- the game's display on, as most players have it
state.cdm = { essential = { 1322605, 1079, 1822, 22568, 407995, 2912, 22812 }, utility = { 5229, 29166 } }

-- Load the saved variables the way the client does: a chunk that sets the global.
local chunk = assert(loadfile(path))
local loaded = chunk()
if type(loaded) == "table" then
    ForeverCatLitterDB = loaded -- a fixture returns the table
end
assert(type(ForeverCatLitterDB) == "table", "no ForeverCatLitterDB in " .. path)

local function copy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for k, v in pairs(value) do
        out[k] = copy(v)
    end
    return out
end
local before = copy(ForeverCatLitterDB)
local fromVersion = tonumber(before.version) or 0

local tally = { passed = 0, failed = 0 }
local function check(condition, label)
    if condition then
        tally.passed = tally.passed + 1
    else
        tally.failed = tally.failed + 1
        print("FAIL: " .. label)
    end
end

local ns = Mock.Load("ForeverCatLitter", "ForeverCatLitter")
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

Mock.Fire("ADDON_LOADED", "ForeverCatLitter")
Mock.Fire("PLAYER_LOGIN")
Mock.Fire("PLAYER_ENTERING_WORLD")
Mock.Advance(5)
clean("login")

---------------------------------------------------------------------------------------------------
-- The profile survives
---------------------------------------------------------------------------------------------------
local db = ForeverCatLitterDB
check(db.version == before.version or (tonumber(db.version) or 0) > fromVersion, "version moved forward, never back")
local profileCount, profileCountBefore = 0, 0
for _ in pairs(db.profiles) do profileCount = profileCount + 1 end
for _ in pairs(before.profiles or {}) do profileCountBefore = profileCountBefore + 1 end
check(profileCount == math.max(1, profileCountBefore), "no profile lost or added (" .. profileCountBefore .. " -> " .. profileCount .. ")")
for name, chars in pairs(before.chars or {}) do
    check(db.chars[name] == chars, "character's profile choice kept: " .. tostring(name))
end

-- Every value the player had that still exists keeps its value, except what a migration moves
-- on purpose (listed here, each with its reason).
local MOVED = {
    ["hud.order"] = true, -- v2 resets the old block order; later versions insert new blocks
    ["cdTop.offForm"] = true, -- v2: the top row hides other forms' abilities
    ["omen.sides"] = true, ["omen.glow"] = true, ["omen.glowColor"] = true, -- v2: blue arcs
    ["hints.preset"] = true, -- v2 resets to auto
    ["mana.enabled"] = true, ["energy.enabled"] = true, -- v3: off becomes "no form ticked"
    ["mana.showIn"] = true, ["energy.showIn"] = true, -- v3, v4 (Travel energy on)
    ["swing.showIn"] = true, -- v5: caster form on
    ["gcd.thickness"] = true, -- v6: the old default 2 becomes 1
    ["castbar.mode"] = true, -- v7: an unreleased default "auto" becomes "replace"
    ["castbar.enabled"] = true, -- v8: the cast bar is off by default
    ["cdTop.extra"] = true, -- v10: Prowl and Pounce (added by v9) taken out of the top row
    ["colors.combo"] = true, ["colors.comboLast"] = true, ["combo.useLastColor"] = true, -- v11: a colour per point
    ["omen.sideScale"] = true, -- v11: the arcs' width and height
    -- v12: bear numbers left at the old defaults follow the rotation (checked below)
    ["hints.bear.maulRage"] = true, ["hints.bear.frenziedHealth"] = true, ["hints.bear.enrage"] = true,
}
local changed = {}
local function compare(old, new, prefix)
    for key, value in pairs(old) do
        local name = prefix == "" and tostring(key) or (prefix .. "." .. tostring(key))
        local moved = false
        for movedKey in pairs(MOVED) do
            if name == movedKey or name:sub(1, #movedKey + 1) == movedKey .. "." then
                moved = true
            end
        end
        if not moved then
            local now = type(new) == "table" and new[key]
            if type(value) == "table" then
                if type(now) == "table" then
                    compare(value, now, name)
                end -- a whole section removed on purpose is checked by the sanitiser, not here
            elseif now ~= nil and now ~= value then
                changed[#changed + 1] = name .. ": " .. tostring(value) .. " -> " .. tostring(now)
            end
        end
    end
end
for profileName, profile in pairs(before.profiles or {}) do
    compare(profile, db.profiles[profileName], "")
end
check(#changed == 0, "player's values kept (" .. table.concat(changed, "; ") .. ")")

-- Settings moved by migrations land where they should.
local p = db.profiles.Default or select(2, next(db.profiles))
local old = before.profiles and (before.profiles.Default or select(2, next(before.profiles))) or {}
if fromVersion < 3 and type(old.cdTop) == "table" and old.cdTop.showNumbers ~= nil then
    check(p.icons.showNumbers == old.cdTop.showNumbers and p.icons.hideReady == old.cdTop.hideReady,
        "v3: what an icon shows came from the top row")
end
if fromVersion < 3 and type(old.mana) == "table" and old.mana.enabled == false then
    check(not p.mana.showIn.cat and not p.mana.showIn.bear and p.mana.enabled, "v3: mana off became no form ticked")
end
if fromVersion < 4 then
    check(p.energy.showIn.travel == true, "v4: background energy in Travel Form")
end
if fromVersion < 11 and type(old.colors) == "table" and type(old.colors.combo) == "table" then
    check(p.colors.combo1[1] == old.colors.combo[1] and p.colors.combo4[3] == old.colors.combo[3], "v11: points 1-4 keep the points colour")
    local fifth = (type(old.combo) == "table" and old.combo.useLastColor == false) and old.colors.combo or old.colors.comboLast
    check(type(fifth) ~= "table" or p.colors.combo5[2] == fifth[2], "v11: the fifth point keeps its colour")
end
if fromVersion < 11 and type(old.omen) == "table" and type(old.omen.sideScale) == "number" then
    check(p.omen.sideWidth == old.omen.sideScale and p.omen.sideHeight == old.omen.sideScale, "v11: arc size became width and height")
end
if fromVersion < 12 and type(old.hints) == "table" and type(old.hints.bear) == "table" then
    local was = old.hints.bear
    check(was.maulRage == nil or p.hints.bear.maulRage == (was.maulRage == 20 and 0 or was.maulRage), "v12: Maul floor: the old default goes, a chosen value stays")
    check(was.frenziedHealth == nil or p.hints.bear.frenziedHealth == (was.frenziedHealth == 25 and 28 or was.frenziedHealth), "v12: Frenzied Regeneration: 25 becomes 28, a chosen value stays")
    check(p.hints.bear.enrage == false, "v12: Enrage hint off")
elseif type(old.hints) == "table" and type(old.hints.bear) == "table" then
    local was = old.hints.bear
    check(p.hints.bear.maulRage == was.maulRage and p.hints.bear.frenziedHealth == was.frenziedHealth and p.hints.bear.enrage == was.enrage, "v12 and later: bear numbers untouched")
end
if fromVersion < 8 then
    check(p.castbar.enabled == false, "v8: cast bar off")
end
if fromVersion < 5 and type(old.swing) == "table" then
    check(p.swing.showIn.caster == true, "v5: swing timer in caster form")
end

-- Export and import give the same profile back.
local exported = ns.ExportProfile()
local snapshot = copy(ns.db)
check(ns.ImportProfile(exported), "export / import accepted")
-- Compared on the keys the addon still knows (the import keeps only those; leftovers from old
-- versions are dropped on purpose); numbers to six significant digits, as the export writes them.
local diffs = {}
local function same(a, b, defaults, prefix)
    for key, value in pairs(a) do
        local name = prefix .. "." .. tostring(key)
        local default = type(defaults) == "table" and defaults[key]
        local isList = type(defaults) == "table" and (defaults[1] ~= nil or next(defaults) == nil)
        if default == nil and not isList then
            -- not a setting any more: skipped
        elseif type(value) == "table" then
            if type(b[key]) ~= "table" then
                diffs[#diffs + 1] = name
            else
                same(value, b[key], default, name)
            end
        elseif type(value) == "number" then
            if type(b[key]) ~= "number" or math.abs(b[key] - value) > 1e-6 * math.max(1, math.abs(value)) then
                diffs[#diffs + 1] = name
            end
        elseif b[key] ~= value then
            diffs[#diffs + 1] = name
        end
    end
end
same(snapshot, ns.db, ns.DEFAULTS, "")
check(#diffs == 0, "export / import round trip (" .. table.concat(diffs, ", ") .. ")")
clean("profile")

---------------------------------------------------------------------------------------------------
-- Nothing outside the addon changed without the player
---------------------------------------------------------------------------------------------------
check(state.cvars.cooldownViewerEnabled == true, "game setting untouched (the onboarding prompt only asks)")
check(Mock.addonState == nil and not Mock.addonsSaved and not Mock.reloaded, "addon list untouched, no reload")
Mock.Fire("PLAYER_LOGOUT")
check(state.cvars.cooldownViewerEnabled == true, "logout puts nothing back that we didn't change")
state.cvars.cooldownViewerEnabled = false -- a player who keeps the game's display off
ns.db.native.hide = true
Mock.Fire("PLAYER_ENTERING_WORLD")
Mock.Advance(4)
Mock.Fire("PLAYER_LOGOUT")
check(state.cvars.cooldownViewerEnabled == false, "a display the player had off is never switched on at logout")
ns.db.native.hide = false
state.cvars.cooldownViewerEnabled = true
clean("game settings")

---------------------------------------------------------------------------------------------------
-- Nothing errors: every form, combat, options pages, every switch
---------------------------------------------------------------------------------------------------
local forms = { false, 1, 8, 31, 3 }
local function everyForm(label)
    for _, combat in ipairs({ false, true }) do
        setCombat(combat)
        for _, form in ipairs(forms) do
            setForm(form or nil)
            Mock.Fire("UNIT_POWER_FREQUENT", "player", "ENERGY")
            Mock.Fire("SPELL_UPDATE_COOLDOWN", 5221)
            Mock.Fire("PLAYER_SWING", 2.5, 16)
            Mock.Fire("UNIT_HEALTH", "player")
            Mock.Fire("UNIT_AURA", "player")
            Mock.Advance(0.3)
        end
    end
    setCombat(false)
    clean(label)
end
everyForm("every form")

ns.OpenOptions()
for _, key in ipairs({ "welcome", "general", "appearance", "bars", "shift", "omen", "hints", "cooldowns", "tracked", "trackedbars", "sounds", "integrations", "profiles", "about" }) do
    ns.OpenOptions(key)
    ns.UI.RebuildPage(key)
end
clean("every options page")

-- Flip every on/off setting, refresh, flip back: no switch combination may break the HUD.
local flips = 0
local function flipAll(node, prefix)
    for key, value in pairs(node) do
        if type(value) == "boolean" and key ~= "locked" then
            node[key] = not value
            ns.RefreshAll()
            Mock.Advance(0.05)
            node[key] = value
            ns.RefreshAll()
            flips = flips + 1
            if ns.lastError then
                print("  while flipping " .. prefix .. tostring(key))
                return
            end
        elseif type(value) == "table" and value[1] == nil then
            flipAll(value, prefix .. tostring(key) .. ".")
        end
    end
end
for _, form in ipairs({ 1, 8 }) do
    setForm(form)
    flipAll(ns.db, "")
end
check(flips > 60, "flipped every switch (" .. flips .. ")")
clean("every switch")
everyForm("every form after flipping")
check(state.cvars.cooldownViewerEnabled == true and Mock.addonState == nil, "still nothing outside the addon changed")

print(string.format("%s: %d passed, %d failed", path:match("[^/\\]+$"), tally.passed, tally.failed))
if tally.failed > 0 then
    os.exit(1)
end

-- Saved variables: profiles, per-character profile choice, global options, import/export.
--
-- ForeverCatLitterDB = {
--     version  = 1,
--     global   = { language = "auto", debug = false },
--     profiles = { [name] = <profile> },
--     chars    = { [playerGUID] = profileName },
-- }
-- ns.db is the active profile. Defaults are filled into it on load (never stripped), so modules
-- read ns.db.x.y without nil checks. docs/settings.md lists every key.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local DB_VERSION = 1
local DEFAULT_PROFILE = "Default"

local function Row(size, perRow)
    return {
        enabled = true,
        source = "auto", -- auto | native | custom
        size = size,
        gap = 2,
        perRow = perRow,
        align = "CENTER", -- LEFT | CENTER | RIGHT
        showNumbers = true, -- Blizzard's countdown numbers on the swipe
        showSwipe = true,
        desaturate = true, -- grey while on cooldown
        cooldownAlpha = 1,
        readyAlpha = 1,
        hideReady = false, -- show an icon only while it is on cooldown
        dimUnusable = true, -- tint when out of power / wrong form
        offForm = "dim", -- show | dim | hide: abilities of another form
        list = {}, -- custom mode: spell IDs, "slot:13", "item:1234"
        extra = {}, -- native mode: entries appended after the game's
        hidden = {}, -- native mode: [spellID] = true to leave out
    }
end

ns.DEFAULTS = {
    enabled = true,
    locked = true,
    theme = "feral",
    layout = "classic",
    themeEdited = false,
    layoutEdited = false,
    hud = {
        point = "CENTER",
        x = 0,
        y = -170,
        scale = 1,
        width = 240,
        gap = 2,
        strata = "MEDIUM",
        alphaCombat = 1,
        alphaIdle = 1,
        visibility = "always", -- always | combat | target | combat_or_target
        hideMounted = false,
        order = { "cdTop", "hints", "combo", "primary", "mana", "energy", "cdBottom" },
    },
    style = {
        barTexture = "smooth",
        font = "default",
        fontSize = 12,
        fontOutline = "OUTLINE", -- "" | OUTLINE | THICKOUTLINE
        borderSize = 1,
        borderColor = { 0, 0, 0, 1 },
        backdropColor = { 0.06, 0.05, 0.05, 0.8 },
        iconZoom = 0.08,
        shadow = false,
    },
    colors = {
        mana = { 0.22, 0.48, 0.95, 1 },
        energy = { 1, 0.76, 0.16, 1 },
        rage = { 0.86, 0.14, 0.12, 1 },
        combo = { 0.92, 0.12, 0.1, 1 },
        comboLast = { 1, 0.5, 0.08, 1 },
        backgroundEnergy = { 0.95, 0.55, 0.1, 1 },
        text = { 1, 1, 1, 1 },
        accent = { 1, 0.49, 0.04, 1 },
    },
    -- The main bar: energy in Cat Form, rage in Bear Form, mana otherwise.
    primary = {
        enabled = true,
        height = 18,
        text = "value", -- none | value | percent | both
        textAlign = "CENTER",
        spark = true,
        smooth = true,
    },
    -- Mana while the main bar shows something else.
    mana = {
        enabled = true,
        height = 6,
        text = "none", -- none | value | percent
        showIn = { cat = true, bear = true, travel = false },
    },
    -- Background energy: the Cat Form energy waiting for you while you're in another form.
    energy = {
        enabled = true,
        height = 6,
        text = "none", -- none | value
        mode = "bar", -- bar (its own line) | underlay (behind the main bar)
        showIn = { bear = true, caster = true, moonkin = false, travel = false },
    },
    combo = {
        enabled = true,
        height = 9,
        gap = 2,
        shape = "square",
        showIn = { cat = true, bear = false, caster = false },
        useLastColor = true,
        emptyAlpha = 1, -- alpha of the empty slot's backdrop
    },
    -- Shapeshift counter: how many more shifts (and Shifting Power casts) the mana pays for.
    shift = {
        enabled = true,
        side = "SPLIT", -- LEFT | RIGHT | SPLIT (shift left, Shifting Power right)
        size = 0, -- 0 = as tall as the bars
        gap = 2,
        showShift = true,
        showPower = true,
        target = "auto", -- auto | cat | bear | moonkin | travel
        icon = true, -- draw the spell icon behind the number
        fontSize = 14,
        zeroColor = { 1, 0.25, 0.2, 1 },
        maxCount = 9,
        powerCooldown = true, -- Shifting Power's cooldown swipe on its badge
    },
    -- Clearcasting (Omen of Clarity) alert.
    omen = {
        enabled = true,
        glow = true, -- pulsing glow around the bars
        glowColor = { 1, 0.85, 0.3, 1 },
        icon = true, -- a large icon with a timer
        iconSize = 44,
        iconX = 0,
        iconY = 96,
        timer = true, -- thin draining bar under the main bar's top edge
        sound = "none",
        flash = true, -- one bright flash when it procs
    },
    -- Cat rotation hints (Hints.lua). Energy numbers follow the wowsims feral APL summary; the
    -- "shred" preset is the default, "claw" the hybrid one.
    hints = {
        enabled = true,
        size = 30,
        gap = 4,
        idleAlpha = 0.25, -- how visible an unlit slot is (0 hides it)
        preset = "shred",
        showRip = true,
        showRake = true,
        showBite = true,
        showPower = true,
        showPool = true,
        missing = true, -- also light Rip / Rake when the debuff is not on the target at all
        bite4 = 75, -- energy for Ferocious Bite at 4 combo points
        bite4cc = 45, -- ... with Clearcasting
        bite5 = 70,
        bite5cc = 40,
        power = 55, -- Shifting Power at or below this energy
        ripWindow = 3, -- seconds left on Rip that count as "about to expire"
        rakeWindow = 2,
        glowColor = { 1, 0.82, 0.25, 1 },
        warnColor = { 1, 0.2, 0.15, 1 },
        poolColor = { 0.35, 0.7, 1, 1 },
    },
    cdTop = Row(36, 6),
    cdBottom = Row(28, 8),
    blizzard = {
        hideEssential = true,
        hideUtility = true,
        hideBuffIcon = false,
        hideBuffBar = false,
    },
    ellesmere = {
        cdmChoice = "ask", -- ask | ours | theirs | both: see Options/Conflict.lua
        accent = true, -- use EllesmereUI's accent colour for the options window
        plugin = true, -- add a page to EllesmereUI's options
        unlock = true, -- register the HUD with EllesmereUI's unlock mode
    },
}

---------------------------------------------------------------------------------------------------
-- Init and profile selection
---------------------------------------------------------------------------------------------------
local function NewProfile()
    return ns.DeepCopy(ns.DEFAULTS)
end

local function Migrate(root)
    -- Future schema changes go here, keyed on root.version.
    root.version = DB_VERSION
end

function ns.InitDatabase()
    if type(ForeverCatLitterDB) ~= "table" then
        ForeverCatLitterDB = {}
    end
    local root = ForeverCatLitterDB
    root.global = type(root.global) == "table" and root.global or {}
    root.profiles = type(root.profiles) == "table" and root.profiles or {}
    root.chars = type(root.chars) == "table" and root.chars or {}
    if root.global.language == nil then
        root.global.language = "auto"
    end
    Migrate(root)
    if type(root.profiles[DEFAULT_PROFILE]) ~= "table" then
        root.profiles[DEFAULT_PROFILE] = NewProfile()
    end
    for _, profile in pairs(root.profiles) do
        ns.ApplyDefaults(profile, ns.DEFAULTS)
    end
    ns.root = root
    ns.global = root.global
    ns.debug = root.global.debug and true or false
    ns.SetLanguage(root.global.language)
    -- Until PLAYER_LOGIN tells us who is playing, the default profile is active.
    ns.db = root.profiles[DEFAULT_PROFILE]
    ns.profileName = DEFAULT_PROFILE
end

local function CharKey()
    local guid = UnitGUID and UnitGUID("player")
    if guid and not (issecretvalue and issecretvalue(guid)) then
        return guid
    end
    return "unknown"
end

function ns.SelectProfile()
    local root = ns.root
    if not root then
        return
    end
    local name = root.chars[CharKey()]
    if not name or type(root.profiles[name]) ~= "table" then
        name = DEFAULT_PROFILE
    end
    ns.db = root.profiles[name]
    ns.profileName = name
end

function ns.ProfileNames()
    local names = {}
    for name in pairs(ns.root.profiles) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names
end

function ns.SetProfile(name)
    local root = ns.root
    if type(root.profiles[name]) ~= "table" then
        root.profiles[name] = NewProfile()
    end
    root.chars[CharKey()] = name
    ns.db = root.profiles[name]
    ns.profileName = name
    ns.RefreshAll()
end

-- New profile as a copy of the active one.
function ns.CopyProfile(newName)
    if not newName or newName == "" then
        return false
    end
    ns.root.profiles[newName] = ns.DeepCopy(ns.db)
    ns.SetProfile(newName)
    return true
end

function ns.DeleteProfile(name)
    if name == DEFAULT_PROFILE or type(ns.root.profiles[name]) ~= "table" then
        return false
    end
    ns.root.profiles[name] = nil
    for key, chosen in pairs(ns.root.chars) do
        if chosen == name then
            ns.root.chars[key] = nil
        end
    end
    if ns.profileName == name then
        ns.SetProfile(DEFAULT_PROFILE)
    end
    return true
end

function ns.ResetProfile()
    local fresh = NewProfile()
    local profile = ns.db
    for key in pairs(profile) do
        profile[key] = nil
    end
    for key, value in pairs(fresh) do
        profile[key] = value
    end
    ns.RefreshAll()
end

-- Options call this after writing a value, so a picked theme/layout is marked as customised.
function ns.MarkEdited(section)
    local db = ns.db
    if section == "style" or section == "colors" then
        db.themeEdited = true
    else
        db.layoutEdited = true
    end
end

---------------------------------------------------------------------------------------------------
-- Import / export. A profile becomes "FCL1:" plus a compact, loadstring-free text form; importing
-- parses that text with a small hand-written reader, so pasted strings are never executed.
---------------------------------------------------------------------------------------------------
local EXPORT_PREFIX = "FCL1:"

local function Serialize(value, out)
    local kind = type(value)
    if kind == "table" then
        out[#out + 1] = "{"
        local keys = {}
        for key in pairs(value) do
            keys[#keys + 1] = key
        end
        table.sort(keys, function(a, b)
            if type(a) == type(b) then
                return a < b
            end
            return type(a) == "number"
        end)
        for _, key in ipairs(keys) do
            if type(key) == "number" then
                out[#out + 1] = "[" .. key .. "]="
            else
                out[#out + 1] = string.format("%q", tostring(key)) .. "="
            end
            Serialize(value[key], out)
            out[#out + 1] = ";"
        end
        out[#out + 1] = "}"
    elseif kind == "number" then
        -- %.6g keeps colours and offsets exact enough and the string short.
        out[#out + 1] = (string.format("%.6g", value))
    elseif kind == "boolean" then
        out[#out + 1] = value and "T" or "F"
    elseif kind == "string" then
        out[#out + 1] = string.format("%q", value)
    end
end

function ns.ExportProfile()
    local out = {}
    Serialize(ns.db, out)
    return EXPORT_PREFIX .. table.concat(out)
end

local function Reader(text)
    local position = 1
    local read = {}

    local function Peek()
        return text:sub(position, position)
    end

    local function ReadString()
        -- Opening quote already checked by the caller.
        position = position + 1
        local parts = {}
        while true do
            local char = text:sub(position, position)
            if char == "" then
                error("unterminated string")
            elseif char == "\\" then
                local nextChar = text:sub(position + 1, position + 1)
                if nextChar == "\n" or nextChar == "n" then
                    parts[#parts + 1] = "\n"
                    position = position + 2
                elseif nextChar:match("%d") then
                    local digits = text:match("^%d%d?%d?", position + 1)
                    parts[#parts + 1] = string.char(tonumber(digits))
                    position = position + 1 + #digits
                else
                    parts[#parts + 1] = nextChar
                    position = position + 2
                end
            elseif char == '"' then
                position = position + 1
                return table.concat(parts)
            else
                parts[#parts + 1] = char
                position = position + 1
            end
        end
    end

    function read.Value(depth)
        if depth > 12 then
            error("too deep")
        end
        local char = Peek()
        if char == "{" then
            position = position + 1
            local result = {}
            while Peek() ~= "}" do
                local key
                if Peek() == "[" then
                    local digits = text:match("^%[(%-?%d+)%]=", position)
                    if not digits then
                        error("bad index")
                    end
                    key = tonumber(digits)
                    position = position + #digits + 3
                elseif Peek() == '"' then
                    key = ReadString()
                    if Peek() ~= "=" then
                        error("missing =")
                    end
                    position = position + 1
                else
                    error("bad key")
                end
                result[key] = read.Value(depth + 1)
                if Peek() ~= ";" then
                    error("missing ;")
                end
                position = position + 1
            end
            position = position + 1
            return result
        elseif char == '"' then
            return ReadString()
        elseif char == "T" then
            position = position + 1
            return true
        elseif char == "F" then
            position = position + 1
            return false
        else
            local number = text:match("^%-?[%d%.]+e?[%-%+]?%d*", position)
            if not number or tonumber(number) == nil then
                error("bad value")
            end
            position = position + #number
            return tonumber(number)
        end
    end

    return read
end

-- Keeps only keys that exist in the defaults with the same type, so a hand-edited or newer string
-- can't plant unexpected data. Lists (arrays and id sets) are taken as they are, entries checked.
local function Sanitize(input, defaults)
    local clean = {}
    for key, default in pairs(defaults) do
        local value = input[key]
        if type(default) == "table" then
            if type(value) == "table" then
                local isList = default[1] ~= nil or next(default) == nil
                if isList then
                    local list = {}
                    for listKey, listValue in pairs(value) do
                        local keyOK = type(listKey) == "number" or type(listKey) == "string"
                        local valueType = type(listValue)
                        if keyOK and (valueType == "number" or valueType == "string" or valueType == "boolean") then
                            list[listKey] = listValue
                        end
                    end
                    clean[key] = list
                else
                    clean[key] = Sanitize(value, default)
                end
            end
        elseif type(value) == type(default) then
            clean[key] = value
        end
    end
    return clean
end

-- Returns true, or false and a reason. Replaces the active profile's contents.
function ns.ImportProfile(text)
    if type(text) ~= "string" then
        return false, "empty"
    end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text:sub(1, #EXPORT_PREFIX) ~= EXPORT_PREFIX then
        return false, "format"
    end
    local ok, parsed = pcall(function()
        return Reader(text:sub(#EXPORT_PREFIX + 1)).Value(0)
    end)
    if not ok or type(parsed) ~= "table" then
        return false, "parse"
    end
    local clean = Sanitize(parsed, ns.DEFAULTS)
    ns.ApplyDefaults(clean, ns.DEFAULTS)
    local profile = ns.db
    for key in pairs(profile) do
        profile[key] = nil
    end
    for key, value in pairs(clean) do
        profile[key] = value
    end
    ns.RefreshAll()
    return true
end

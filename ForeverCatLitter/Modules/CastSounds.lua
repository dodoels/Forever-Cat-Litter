-- Cast sounds: "when I cast X, play this sound file". Each rule names a spell, a sound file (.ogg,
-- .wav or .mp3, given as a path inside the game folder, like ForeverAuras' "Sound File Path"), the
-- moment (cast succeeds, or cast / channel starts), a sound channel and a note for the player.
--
-- The player's own cast events carry the spell ID as a plain number, in combat too (reported by
-- Catnip). A rule matches every rank of its spell: rules are looked up by spell name, and names
-- are cached per ID. A secret spell ID is ignored rather than compared.
--
-- Sounds play through PlaySoundFile(path, channel), as ForeverAuras does. The game only reads files
-- inside its own folder, so a path is relative to `_forever_` (Interface\AddOns\...). A full
-- Windows path pasted from Explorer is cut down to that part.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Sounds = ns.NewModule("CastSounds")
local S = ns.Spells
local BS = "\\"

Sounds.EXTENSIONS = { ogg = true, wav = true, mp3 = true }
Sounds.CHANNELS = { "Master", "SFX", "Dialog", "Ambience", "Music" }
Sounds.WHEN = { "success", "start" }
Sounds.FOLDER = "Interface" .. BS .. "AddOns" .. BS .. "MiaoSounds" .. BS

-- A new rule, as stored in db.sounds.rules.
function Sounds.NewRule()
    return { enabled = true, spell = 0, path = "", when = "success", channel = "Master", note = "" }
end

-- Cleans a typed or pasted path: forward slashes become backslashes, quotes and spaces at the ends
-- go, and anything before "Interface\" (a drive and the game folder) is dropped.
function Sounds.NormalizePath(text)
    if type(text) ~= "string" then
        return ""
    end
    local path = text:gsub("^%s+", ""):gsub("%s+$", ""):gsub('^"', ""):gsub('"$', "")
    path = path:gsub("/", BS)
    local lower = path:lower()
    local at = lower:find(BS .. "interface" .. BS, 1, true)
    if at then
        path = path:sub(at + 1)
    end
    return path
end

-- "ok", or the reason the path can't be a sound file: "empty", "extension".
function Sounds.CheckPath(path)
    if path == nil or path == "" then
        return "empty"
    end
    local extension = path:match("%.(%w+)$")
    if not (extension and Sounds.EXTENSIONS[extension:lower()]) then
        return "extension"
    end
    return "ok"
end

-- Plays a rule's sound. Returns true if the client accepted the file.
function Sounds.Play(rule)
    if Sounds.CheckPath(rule.path) ~= "ok" or not PlaySoundFile then
        return false
    end
    local ok, willPlay = pcall(PlaySoundFile, rule.path, rule.channel or "Master")
    return ok and willPlay and true or false
end

---------------------------------------------------------------------------------------------------
-- Matching
---------------------------------------------------------------------------------------------------
local names = {} -- [spellID] = name (false when unknown); a cache, filled as casts come in
local lookup = { success = {}, start = {} } -- [when][spellName] = { rule, ... }
local lastPlayed = setmetatable({}, { __mode = "k" }) -- [rule] = GetTime() of its last sound

local function NameOf(spellID)
    local name = names[spellID]
    if name == nil then
        name = S.Name(spellID) or false
        names[spellID] = name
    end
    return name or nil
end

local function Build()
    lookup.success, lookup.start = {}, {}
    local db = ns.db.sounds
    if not db.enabled then
        return
    end
    for _, rule in ipairs(db.rules) do
        if type(rule) == "table" and rule.enabled and Sounds.CheckPath(rule.path) == "ok" then
            local name = rule.spell and rule.spell > 0 and NameOf(rule.spell)
            local list = lookup[rule.when] or lookup.success
            if name then
                list[name] = list[name] or {}
                table.insert(list[name], rule)
            end
        end
    end
end
Sounds.Build = Build

local function OnCast(when, spellID)
    if spellID == nil or ns.IsSecret(spellID) or type(spellID) ~= "number" then
        return
    end
    local name = NameOf(spellID)
    local rules = name and lookup[when][name]
    if not rules then
        return
    end
    local now = GetTime()
    for i = 1, #rules do
        local rule = rules[i]
        -- One sound per rule per cast: a channel start and its first tick, or two events in the
        -- same frame, don't stack.
        if (lastPlayed[rule] or 0) + 0.15 < now then
            lastPlayed[rule] = now
            Sounds.Play(rule)
        end
    end
end

local function OnSucceeded(_, unit, _, spellID)
    if unit == "player" then
        OnCast("success", spellID)
    end
end

local function OnStart(_, unit, _, spellID)
    if unit == "player" then
        OnCast("start", spellID)
    end
end

function Sounds:Refresh()
    Build()
end

-- Fixed sounds: Clearcasting's proc (detected in combat by Clearcasting.lua). Combo points and
-- energy can't have one: they are secret in combat, so the moment they reach a number can't be
-- told (owner, 2026-11-22).
local function OnClearcast(active, isNew)
    local rule = ns.db.sounds.clearcast
    if active and isNew and ns.db.sounds.enabled and type(rule) == "table" and rule.enabled then
        Sounds.Play(rule)
    end
end

function Sounds:OnEnable()
    ns.Listen("CLEARCAST_CHANGED", OnClearcast)
    ns.OnUnit("UNIT_SPELLCAST_SUCCEEDED", OnSucceeded)
    ns.OnUnit("UNIT_SPELLCAST_START", OnStart)
    ns.OnUnit("UNIT_SPELLCAST_CHANNEL_START", OnStart)
    -- Names of newly learned ranks come in with the spellbook.
    ns.On("SPELLS_CHANGED", function()
        names = {}
        Build()
    end)
end

---------------------------------------------------------------------------------------------------
-- Spells to offer in the options: every druid spell the character knows, one entry per name,
-- sorted by name, shapeshift forms included.
---------------------------------------------------------------------------------------------------
function Sounds.SpellChoices()
    local seen, choices = {}, {}
    local function Add(id)
        local known = S.Known(id)
        local name = known and S.Name(known)
        if name and not seen[name] then
            seen[name] = true
            choices[#choices + 1] = { key = known, name = name }
        end
    end
    for _, form in ipairs(S.FORMS) do
        Add(form.spell)
    end
    S.ForEachDruidSpell(Add)
    table.sort(choices, function(a, b)
        return a.name < b.name
    end)
    return choices
end

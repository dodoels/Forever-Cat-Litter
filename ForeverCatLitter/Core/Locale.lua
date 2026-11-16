-- Localisation. Keys are the English text; a missing translation falls back to the key, so an
-- untranslated string shows in English instead of breaking.
--
-- Locale files call ns.RegisterLocale("zhCN", { ["English"] = "中文", ... }). The active language is
-- the client's, unless the player picked another in the options (db.global.language); the choice
-- is applied in Database.lua once the saved variables exist, so player-visible text must be read
-- from L at run time (inside functions), never at file load.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local tables = {}
local active = {}

ns.L = setmetatable({}, {
    __index = function(_, key)
        local text = active[key]
        if text ~= nil and text ~= "" then
            return text
        end
        return key
    end,
    __newindex = function()
        error("ns.L is read-only; use ns.RegisterLocale", 2)
    end,
})

function ns.RegisterLocale(code, strings)
    tables[code] = tables[code] or {}
    for key, text in pairs(strings) do
        tables[code][key] = text
    end
end

-- Languages offered in the options, in display order. "auto" follows the game client.
ns.LANGUAGES = {
    { key = "auto", name = "Auto" },
    { key = "enUS", name = "English" },
    { key = "zhCN", name = "简体中文" },
    { key = "zhTW", name = "繁體中文" },
}

-- Traditional Chinese falls back to Simplified before English; every other client to English.
local FALLBACK = { zhTW = "zhCN" }

function ns.SetLanguage(code)
    if code == nil or code == "auto" then
        code = GetLocale and GetLocale() or "enUS"
    end
    if code == "enGB" then
        code = "enUS"
    end
    ns.language = code
    active = {}
    local fallback = FALLBACK[code]
    if fallback and tables[fallback] then
        for key, text in pairs(tables[fallback]) do
            active[key] = text
        end
    end
    if tables[code] then
        for key, text in pairs(tables[code]) do
            active[key] = text
        end
    end
end

function ns.HasLocale(code)
    return tables[code] ~= nil
end

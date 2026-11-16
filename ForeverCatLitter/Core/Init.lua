-- Miao Litter (猫砂): namespace, module registry, event and message buses.
--
-- Every file starts with `local ADDON, ns = ...`. Nothing here creates globals except the
-- SavedVariables table and the slash commands (Options/Commands.lua).
local ADDON, ns = ...

ns.name = ADDON
ns.title = "Miao Litter"
ns.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "dev"
ns.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

-- Class gate. The addon is for druids only: on any other class every other file returns on its
-- first line (`if not ns.isDruid then return end`), so nothing is created, no event is
-- registered, no slash command exists and the saved variables are left untouched.
local _, classFile = UnitClass("player")
ns.isDruid = classFile == "DRUID"
if not ns.isDruid then
    return
end

---------------------------------------------------------------------------------------------------
-- Output
---------------------------------------------------------------------------------------------------
local PREFIX = "|cffff7d0aMiao Litter|r: "

function ns.Print(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[i] = tostring((select(i, ...)))
    end
    local frame = DEFAULT_CHAT_FRAME
    if frame and frame.AddMessage then
        frame:AddMessage(PREFIX .. table.concat(parts, " "))
    end
end

ns.debug = false

-- Debug output never formats secret values: tostring() on one is fine, concatenation is not.
function ns.Debug(...)
    if ns.debug then
        ns.Print("|cff808080[debug]|r", ...)
    end
end

---------------------------------------------------------------------------------------------------
-- Safe calls. A failing module must not take the HUD down with it.
---------------------------------------------------------------------------------------------------
local reported = {}

function ns.Try(label, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok and not reported[label] then
        reported[label] = true
        ns.lastError = tostring(label) .. ": " .. tostring(err)
        if ns.debug then
            ns.Print("|cffff4040error|r", ns.lastError)
        end
    end
    return ok, err
end

---------------------------------------------------------------------------------------------------
-- Game events: one frame, many listeners.
---------------------------------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
local listeners = {} -- event -> { fn, fn, ... }

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = listeners[event]
    if not list then
        return
    end
    for i = 1, #list do
        local ok, err = pcall(list[i], event, ...)
        if not ok and not reported[event .. i] then
            reported[event .. i] = true
            ns.lastError = event .. ": " .. tostring(err)
            if ns.debug then
                ns.Print("|cffff4040error|r", ns.lastError)
            end
        end
    end
end)

-- Registers fn for a game event. Returns false if the client doesn't know the event.
function ns.On(event, fn)
    if not listeners[event] then
        local ok = pcall(eventFrame.RegisterEvent, eventFrame, event)
        if not ok then
            return false
        end
        listeners[event] = {}
    end
    table.insert(listeners[event], fn)
    return true
end

-- Unit events are registered for the player (and target when asked) only.
function ns.OnUnit(event, fn, withTarget)
    if not listeners[event] then
        local ok
        if withTarget then
            ok = pcall(eventFrame.RegisterUnitEvent, eventFrame, event, "player", "target")
        else
            ok = pcall(eventFrame.RegisterUnitEvent, eventFrame, event, "player")
        end
        if not ok then
            return false
        end
        listeners[event] = {}
    end
    table.insert(listeners[event], fn)
    return true
end

---------------------------------------------------------------------------------------------------
-- Internal messages (FORM_CHANGED, SETTINGS_CHANGED, RESTRICTION_CHANGED, ...).
---------------------------------------------------------------------------------------------------
local subscribers = {}

function ns.Listen(message, fn)
    subscribers[message] = subscribers[message] or {}
    table.insert(subscribers[message], fn)
end

function ns.Fire(message, ...)
    local list = subscribers[message]
    if not list then
        return
    end
    for i = 1, #list do
        ns.Try(message .. ":" .. i, list[i], ...)
    end
end

---------------------------------------------------------------------------------------------------
-- Modules. Each has optional OnInit (database ready), OnEnable (player in world) and Refresh
-- (settings changed). Order of creation is the order of the .toc file.
---------------------------------------------------------------------------------------------------
ns.modules = {}
local moduleOrder = {}

function ns.NewModule(name)
    local module = { name = name }
    ns.modules[name] = module
    moduleOrder[#moduleOrder + 1] = module
    return module
end

local function CallAll(method, ...)
    for _, module in ipairs(moduleOrder) do
        if module[method] then
            ns.Try(module.name .. "." .. method, module[method], module, ...)
        end
    end
end

-- Re-applies every setting. Cheap enough to call on any options change.
function ns.RefreshAll()
    if not ns.ready then
        return
    end
    CallAll("Refresh")
    ns.Fire("SETTINGS_CHANGED")
end

-- Coalesces bursts of RefreshAll (slider drags) into one per frame.
local refreshQueued = false
local function RunRefresh()
    refreshQueued = false
    ns.RefreshAll()
end
function ns.QueueRefresh()
    if refreshQueued then
        return
    end
    refreshQueued = true
    C_Timer.After(0, RunRefresh)
end

ns.On("ADDON_LOADED", function(_, loaded)
    if loaded ~= ADDON then
        return
    end
    ns.Try("Database", ns.InitDatabase)
    CallAll("OnInit")
end)

ns.On("PLAYER_LOGIN", function()
    ns.Try("Profile", ns.SelectProfile)
    ns.ready = true
    if ns.isDruid then
        CallAll("OnEnable")
        CallAll("Refresh")
        ns.Fire("SETTINGS_CHANGED")
    end
end)

---------------------------------------------------------------------------------------------------
-- Small helpers shared everywhere.
---------------------------------------------------------------------------------------------------
function ns.Clamp(value, low, high)
    if value < low then
        return low
    elseif value > high then
        return high
    end
    return value
end

function ns.Round(value)
    return math.floor(value + 0.5)
end

function ns.DeepCopy(source)
    if type(source) ~= "table" then
        return source
    end
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = ns.DeepCopy(value)
    end
    return copy
end

-- Fills missing keys of target from defaults, recursively. Existing values win. Arrays (tables with
-- a [1]) are treated as values: a saved list is never merged with the default list.
function ns.ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if target[key] == nil then
                target[key] = ns.DeepCopy(value)
            elseif type(target[key]) == "table" and value[1] == nil and target[key][1] == nil then
                ns.ApplyDefaults(target[key], value)
            end
        elseif target[key] == nil then
            target[key] = value
        end
    end
    return target
end

function ns.InCombat()
    return InCombatLockdown and InCombatLockdown() or false
end

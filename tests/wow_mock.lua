-- A small stand-in for the WoW client API, enough to load the addon and drive it from tests.
-- It checks Lua logic and the secret-value discipline; it cannot prove in-game behaviour.
--
-- Secrets: Mock.secret(value) wraps a value in a table that errors on arithmetic, comparison and
-- concatenation (as real secrets do). Widget setters that accept secrets in the real client accept
-- them here; anything else that receives one records a violation.
local Mock = { time = 1000, events = {}, timers = {}, violations = {}, frames = {}, sounds = {} }

---------------------------------------------------------------------------------------------------
-- Secrets
---------------------------------------------------------------------------------------------------
local secretMeta = {}
local function Forbidden(what)
    return function()
        error("secret value used in " .. what, 2)
    end
end
for _, op in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__unm", "__lt", "__le", "__concat", "__call", "__index" }) do
    secretMeta[op] = Forbidden(op)
end
secretMeta.__eq = Forbidden("__eq")
secretMeta.__tostring = function()
    return "<secret>"
end

function Mock.secret(value)
    return setmetatable({}, secretMeta), value
end

local secretValues = setmetatable({}, { __mode = "k" })
function Mock.Secret(value)
    local s = setmetatable({}, secretMeta)
    secretValues[s] = value
    return s
end

function issecretvalue(value)
    return type(value) == "table" and getmetatable(value) == secretMeta
end

local function Reveal(value)
    if issecretvalue(value) then
        return secretValues[value]
    end
    return value
end
Mock.Reveal = Reveal

---------------------------------------------------------------------------------------------------
-- Game state the tests set
---------------------------------------------------------------------------------------------------
Mock.state = {
    class = "DRUID",
    combat = false,
    formID = nil, -- GetShapeshiftFormID
    power = { [0] = 5000, [1] = 0, [3] = 100, [4] = 0 },
    powerMax = { [0] = 8000, [1] = 100, [3] = 100, [4] = 5 },
    comboPoints = 0,
    target = false,
    known = {}, -- [spellID] = true
    costs = {}, -- [spellID] = { { type = n, cost = n } }
    cooldowns = {}, -- [spellID] = { isActive = bool, isOnGCD = bool }
    names = {},
    auras = {}, -- [spellID] = true (player auras, readable out of combat only)
    cdm = nil, -- { essential = { spellIDs }, utility = { spellIDs } }
    locale = "enUS",
    addons = {},
    installed = {}, -- [addon] = true: in the addon list
    cdmCatalogue = nil, -- { essential = {}, utility = {} } for GetCooldownViewerCategorySet(c, true)
}
local state = Mock.state

local function MaybeSecret(value)
    if state.combat then
        return Mock.Secret(value)
    end
    return value
end

---------------------------------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------------------------------
-- Setters that accept secret values in the real client.
local SECRET_OK = {
    SetValue = true, SetMinMaxValues = true, SetText = true, SetAlpha = true, SetFormattedText = true,
    SetCooldownFromDurationObject = true, SetVertexColor = true, SetDesaturation = true,
    SetTimerDuration = true, SetStatusBarColor = false,
}

local Frame = {}
local FrameMeta = {}
FrameMeta.__index = function(self, key)
    local method = Frame[key]
    if method then
        return method
    end
    if type(key) == "string" and key:match("^[A-Z]") then
        -- Unknown widget method: a no-op that still polices secrets.
        local fn = function(obj, ...)
            if not SECRET_OK[key] then
                for i = 1, select("#", ...) do
                    if issecretvalue((select(i, ...))) then
                        Mock.violations[#Mock.violations + 1] = key .. " received a secret"
                    end
                end
            end
            if key:match("^Get") or key:match("^Is") or key:match("^Has") then
                return nil
            end
        end
        return fn
    end
    return nil
end

local function NewObject(kind, parent)
    local object = setmetatable({
        __kind = kind, __parent = parent, __shown = true, __scripts = {}, __alpha = 1,
        __width = 0, __height = 0, __scale = 1, __points = {}, __level = 1, __children = {}, __regions = {},
    }, FrameMeta)
    Mock.frames[#Mock.frames + 1] = object
    return object
end

function Frame:SetSize(w, h) self.__width, self.__height = w, h end
function Frame:SetWidth(w) self.__width = w end
function Frame:SetHeight(h) self.__height = h end
function Frame:GetWidth() return self.__width end
function Frame:GetHeight() return self.__height end
function Frame:GetSize() return self.__width, self.__height end
function Frame:SetScale(s) self.__scale = s end
function Frame:GetScale() return self.__scale end
function Frame:GetEffectiveScale() return self.__scale * (self.__parent and self.__parent.GetEffectiveScale and self.__parent:GetEffectiveScale() or 1) end
function Frame:Show() self.__shown = true; local f = self.__scripts.OnShow; if f then f(self) end end
function Frame:Hide() self.__shown = false; local f = self.__scripts.OnHide; if f then f(self) end end
function Frame:SetShown(shown)
    if issecretvalue(shown) then
        Mock.violations[#Mock.violations + 1] = "SetShown received a secret"
        return
    end
    if shown then self:Show() else self:Hide() end
end
function Frame:IsShown() return self.__shown end
function Frame:IsVisible()
    local object = self
    while object do
        if not object.__shown then return false end
        object = object.__parent
    end
    return true
end
function Frame:SetAlpha(a)
    -- The client: "bad argument #1 to 'SetAlpha'" for anything but a number.
    if type(a) ~= "number" and not issecretvalue(a) then
        error("bad argument #1 to 'SetAlpha' (Usage: self:SetAlpha(alpha))")
    end
    self.__alpha = a
end
function Frame:GetAlpha() return self.__alpha end
function Frame:SetVertexColor(r, g, b, a) self.__vertex = { r, g, b, a } end
function Frame:SetStatusBarColor(r, g, b, a)
    for _, v in ipairs({ r, g, b, a }) do
        if issecretvalue(v) then
            Mock.violations[#Mock.violations + 1] = "SetStatusBarColor received a secret"
        end
    end
    self.__barColor = { r, g, b, a }
end
function Frame:GetStatusBarColor()
    local v = self.__barColor or { 1, 1, 1, 1 }
    return v[1], v[2], v[3], v[4]
end
function Frame:GetVertexColor()
    local v = self.__vertex or { 1, 1, 1, 1 }
    return v[1], v[2], v[3], v[4]
end
function Frame:SetCountdownMillisecondsThreshold(seconds) self.__tenths = seconds end
function Frame:GetCountdownMillisecondsThreshold() return self.__tenths or 0 end
function Frame:SetPoint(...) self.__points[#self.__points + 1] = { ... } end
function Frame:ClearAllPoints() self.__points = {} end
function Frame:GetNumPoints() return #self.__points end
function Frame:SetAllPoints() self.__points = { { "ALL" } } end
function Frame:GetCenter() return 500, 400 end
function Frame:GetLeft() return 0 end
function Frame:GetParent() return self.__parent end
function Frame:SetParent(parent) self.__parent = parent end
function Frame:SetFrameLevel(level) self.__level = level end
function Frame:GetFrameLevel() return self.__level end
function Frame:SetScript(name, fn) self.__scripts[name] = fn end
function Frame:GetScript(name) return self.__scripts[name] end
function Frame:HookScript(name, fn)
    local old = self.__scripts[name]
    self.__scripts[name] = function(...)
        if old then old(...) end
        fn(...)
    end
end
function Frame:RegisterEvent(event)
    if Mock.unknownEvents and Mock.unknownEvents[event] then
        error("unknown event " .. event)
    end
    Mock.events[event] = Mock.events[event] or {}
    Mock.events[event][self] = true
end
function Frame:RegisterUnitEvent(event) Frame.RegisterEvent(self, event) end
function Frame:UnregisterEvent(event) if Mock.events[event] then Mock.events[event][self] = nil end end
function Frame:IsEventRegistered(event) return (Mock.events[event] and Mock.events[event][self]) and true or false end
function Frame:CreateTexture() local t = NewObject("Texture", self); self.__regions[#self.__regions + 1] = t; return t end
function Frame:CreateMaskTexture() local t = NewObject("MaskTexture", self); self.__regions[#self.__regions + 1] = t; return t end
function Frame:AddMaskTexture(mask) self.__masks = self.__masks or {}; self.__masks[mask] = true end
function Frame:RemoveMaskTexture(mask) if self.__masks then self.__masks[mask] = nil end end
function Frame:CreateFontString(name, layer, template) local t = NewObject("FontString", self); t.__template = template; self.__regions[#self.__regions + 1] = t; return t end
function Frame:GetRegions() return unpack(self.__regions) end
function Frame:GetChildren() return unpack(self.__children) end
-- As in the client: a FontString with no font (none set, no font template) refuses text.
function Frame:SetText(text)
    if self.__kind == "FontString" and not self.__font and not self.__template then
        error("FontString:SetText(): Font not set", 2)
    end
    self.__text = text
end
function Frame:GetText() return self.__text or "" end
function Frame:SetFont(path, size, flags) self.__font = { path, size, flags } end
function Frame:GetFont() if self.__font then return unpack(self.__font) end end
function Frame:GetStringHeight() return 14 end
function Frame:GetStringWidth() return 40 end
function Frame:SetTexture(path) self.__texture = path end
function Frame:GetTexture() return self.__texture end
function Frame:SetMinMaxValues(low, high) self.__min, self.__max = low, high end
function Frame:SetValue(value) self.__value = value end
function Frame:SetTimerDuration(duration, interpolation, direction) self.__timer = { duration, direction } end
function Frame:GetValue() return self.__value end
function Frame:SetStatusBarTexture(path) self.__barTexture = self.__barTexture or NewObject("Texture", self); self.__barTexture.__texture = path end
function Frame:GetStatusBarTexture() return self.__barTexture end
function Frame:SetCooldown(start, duration)
    if issecretvalue(start) or issecretvalue(duration) then
        Mock.violations[#Mock.violations + 1] = "SetCooldown received a secret"
    end
    self.__cooldown = { start, duration }
end
function Frame:Clear() self.__cooldown, self.__durationObject = nil, nil end
function Frame:SetCooldownFromDurationObject(duration) self.__durationObject = duration end
function Frame:SetHideCountdownNumbers(hide) self.__hideNumbers = hide end
function Frame:SetDrawBling(on) self.__bling = on end
function Frame:SetSwipeColor(r, g, b, a) self.__swipeColor = { r, g, b, a } end
function Frame:HasFocus() return false end
function Frame:SetVerticalScroll(v) self.__scroll = v end
function Frame:SetScrollChild(child) self.__scrollChild = child end
function Frame:IsMouseOver() return false end
function Frame:StartMoving() end
function Frame:SetSwipeTexture(texture) self.__swipe = texture end
function Frame:GetCountdownFontString()
    if not self.__countdown then
        self.__countdown = NewObject("FontString", self)
        self.__countdown:SetFont("Fonts/FRIZQT__.TTF", 16, "OUTLINE")
    end
    return self.__countdown
end
function Frame:SetUseCircularEdge(on) self.__circular = on end
function Frame:StopMovingOrSizing() end
-- AuraContainer
function Frame:SetAuraGroupFilterString(key, filter) self.__filter = filter end
function Frame:SetUnit(unit) self.__unit = unit end
function Frame:UpdateAllAuras() self.__rereads = (self.__rereads or 0) + 1 end
function Frame:SetAuraGroupMaxFrameCount(key, count) self.__maxFrames = count end
function Frame:SetAuraGroupCandidateFilters(key, filters) self.__candidates = filters end
function Frame:SetAuraGroupLayout(key, layout) self.__groupLayout = layout end
function Frame:SetEnabled(on) self.__enabled = on end
-- Slots: one button each, no layout; like the game's, a second one with the same key is refused.
function Frame:AddAuraSlot(key, filter, options)
    assert(not state.combat, "aura slot made in combat")
    self.__slots = self.__slots or {}
    assert(not self.__slots[key], "aura slot already exists")
    self:AddAuraGroup(key, filter, options)
    self.__slots[key] = { filter = filter, candidates = options.candidateFilters, enabled = true, button = self.__button }
end
function Frame:SetAuraSlotCandidateFilters(key, filters) self.__slots[key].candidates = filters end
function Frame:SetAuraSlotEnabled(key, on)
    assert(type(on) == "boolean", "enabled must be a boolean.")
    self.__slots[key].enabled = on
end
function Frame:AddAuraGroup(key, filter, options)
    self.__groups = self.__groups or {}
    self.__groups[key] = options
    if options and options.initializeFrame then
        -- Like the game's: no size of its own (CustomAuraButtonTemplate has none).
        local button = NewObject("AuraButton", self)
        button.SetDurationCooldown = function(_, cooldown)
            button.__durationCooldown = cooldown
        end
        button.SetApplicationCount = function(_, fontString, opts)
            assert(fontString and fontString.SetText, "bad application count target")
            button.__stacks = fontString
        end
        button.SetDurationText = function(_, fontString, opts)
            assert(fontString and fontString.SetText, "bad duration text target")
            assert(opts == nil or (opts.textFormat and opts.textColor and opts.textColor.curve), "bad duration text options")
            button.__durationText = fontString
        end
        button.SetIcon = function(_, texture)
            assert(texture and texture.SetTexture, "bad icon target")
            button.__icon = texture
        end
        button.SetDurationBar = function(_, statusBar, opts)
            assert(statusBar and statusBar.SetValue, "bad duration bar target")
            button.__durationBar = statusBar
        end
        button.SetSpellName = function(_, fontString)
            assert(fontString and fontString.SetText, "bad spell name target")
            button.__spellName = fontString
        end
        button.AddPandemicRegion = function(_, region)
            button.__pandemic = region
        end
        options.initializeFrame(button)
        self.__button = button
    end
end

function CreateFrame(kind, name, parent, template)
    if kind == "AuraContainer" and state.combat then
        error("AuraContainer created in combat")
    end
    local frame = NewObject(kind, parent)
    frame.__template = template
    if parent and parent.__children then
        parent.__children[#parent.__children + 1] = frame
    end
    if name then
        _G[name] = frame
    end
    return frame
end

UIParent = NewObject("Frame", nil)
UIParent.__width, UIParent.__height = 1920, 1080
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) Mock.chat = Mock.chat or {}; Mock.chat[#Mock.chat + 1] = text end }
GameTooltip = NewObject("GameTooltip", UIParent)
ColorPickerFrame = NewObject("Frame", UIParent)
UISpecialFrames = {}
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
SlashCmdList = {}

---------------------------------------------------------------------------------------------------
-- Globals
---------------------------------------------------------------------------------------------------
Enum = {
    PowerType = { Mana = 0, Rage = 1, Energy = 3, ComboPoints = 4 },
    LuaCurveType = { Linear = 0, Step = 1 },
    StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 },
    StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 },
    CooldownViewerCategory = { Essential = 0, Utility = 1, TrackedBuff = 2, TrackedBar = 3 },
    DurationTextBindingProperty = { RemainingDuration = 0 },
    UITextureSliceMode = { Stretched = 0 },
}
CurveConstants = { ScaleTo100 = { scale = 100 } }
AnchorUtil = { FlowDirection = { Right = 1, Down = 2, Left = 3, Up = 4 }, FlowLayoutAxis = { Horizontal = 1, Vertical = 2 } }
SOUNDKIT = { MAP_PING = 3175 }

function GetTime() return Mock.time end
function GetLocale() return state.locale end
function UnitClass() return "Druid", state.class end
function strsplit(sep, text)
    local out = {}
    for piece in (text .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do
        out[#out + 1] = piece
    end
    return unpack(out)
end
function UnitGUID(unit) if unit == "target" then return state.targetGUID end return "Player-1-00000001" end
function UnitName() return "Tester" end
function UnitExists(unit) return unit == "player" or (unit == "target" and state.target) end
function UnitCanAttack() return state.target end
function UnitIsDead() return false end
function UnitIsDeadOrGhost(unit) return unit == "target" and state.targetDead or false end
function wipe(t)
    for key in pairs(t) do t[key] = nil end
    return t
end
function InCombatLockdown() return state.combat end
function IsMounted() return false end
function UnitAffectingCombat(unit) return state.unitCombat or state.combat or false end
function IsLoggedIn() return true end
function GetPhysicalScreenSize() return 1920, 1080 end
function GetCursorPosition() return 0, 0 end
function PlaySound(kit) Mock.sounds[#Mock.sounds + 1] = kit end
function ReloadUI() Mock.reloaded = true end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
function GetShapeshiftFormID() return state.formID end
function GetNumShapeshiftForms() return 0 end
function UnitPowerType()
    if state.formID == 1 then return 3 elseif state.formID == 5 or state.formID == 8 then return 1 end
    return 0
end
function UnitPower(_, powerType) return MaybeSecret(state.power[powerType or UnitPowerType()] or 0) end
function UnitPowerMax(_, powerType) return MaybeSecret(state.powerMax[powerType or UnitPowerType()] or 0) end
function GetComboPoints() return MaybeSecret(state.comboPoints) end
function UnitPowerPercent(_, powerType, _, curve)
    local fraction = (state.power[powerType] or 0) / math.max(1, state.powerMax[powerType] or 1)
    local result
    if curve == CurveConstants.ScaleTo100 then
        result = fraction * 100
    elseif type(curve) == "table" and curve.Evaluate then
        result = curve:Evaluate(fraction)
    else
        result = fraction
    end
    return MaybeSecret(result)
end
function UnitCreatureType(unit)
    if unit == "target" and state.target and state.creatureType then
        return state.creatureType[1], state.creatureType[2]
    end
    return nil
end
C_CreatureInfo = { GetCreatureTypeInfo = function(id) return id == 4 and { name = "Elemental" } or nil end }
-- Casting: state.casting = { name, texture, start (s), length (s), channel = bool }
local Duration = {}
Duration.__index = Duration
function Duration:SetTimeFromStart(start, length) self.start, self.length = start, length end
function Duration:GetElapsedDuration() return MaybeSecret(Mock.time - self.start) end
function Duration:GetRemainingDuration() return MaybeSecret(self.start + self.length - Mock.time) end
function Duration:GetTotalDuration() return MaybeSecret(self.length) end
C_DurationUtil = { CreateDuration = function() return setmetatable({ start = 0, length = 0 }, Duration) end }
local function CastInfo(wantChannel)
    local c = state.casting
    if not c or (c.channel and true or false) ~= wantChannel then return nil end
    return c.name, c.name, c.texture, MaybeSecret(c.start * 1000), MaybeSecret((c.start + c.length) * 1000)
end
function UnitCastingInfo(unit) if unit == "player" then return CastInfo(false) end end
function UnitChannelInfo(unit) if unit == "player" then return CastInfo(true) end end
local function CastDuration(wantChannel)
    local c = state.casting
    if not c or (c.channel and true or false) ~= wantChannel then return nil end
    local d = setmetatable({}, Duration)
    d:SetTimeFromStart(c.start, c.length)
    return d
end
function UnitCastingDuration(unit) if unit == "player" then return CastDuration(false) end end
function UnitChannelDuration(unit) if unit == "player" then return CastDuration(true) end end
function UnitHealth() return MaybeSecret(state.healthValue or 9000) end
function UnitHealthMax() return MaybeSecret(state.healthMax or 10000) end
function UnitHealthPercent(_, _, curve)
    local fraction = (state.health or 100) / 100
    if type(curve) == "table" and curve.Evaluate then
        return MaybeSecret(curve:Evaluate(fraction))
    end
    return MaybeSecret(fraction * 100)
end
function IsPlayerSpell(id) return state.known[id] or false end
function GetInventoryItemTexture() return "trinket" end
function GetInventoryItemCooldown() return 0, 0, 1 end

C_Timer = {}
function C_Timer.After(delay, fn) Mock.timers[#Mock.timers + 1] = { at = Mock.time + delay, fn = fn } end
function C_Timer.NewTimer(delay, fn)
    local timer = { at = Mock.time + delay, fn = fn }
    function timer:Cancel() self.cancelled = true end
    Mock.timers[#Mock.timers + 1] = timer
    return timer
end
function C_Timer.NewTicker(interval, fn)
    local timer = { at = Mock.time + interval, fn = fn, every = interval }
    function timer:Cancel() self.cancelled = true end
    Mock.timers[#Mock.timers + 1] = timer
    return timer
end

C_AddOns = {
    GetAddOnMetadata = function() return "test" end,
    IsAddOnLoaded = function(name) return state.addons[name] or false end,
    -- Per character: the character key (name) maps to a state; "0" / nil is every character.
    DisableAddOn = function(name, character)
        Mock.addonState = Mock.addonState or {}
        Mock.addonState[name] = Mock.addonState[name] or {}
        Mock.addonState[name][character or "0"] = false
    end,
    EnableAddOn = function(name, character)
        Mock.addonState = Mock.addonState or {}
        Mock.addonState[name] = Mock.addonState[name] or {}
        Mock.addonState[name][character or "0"] = true
    end,
    SaveAddOns = function() Mock.addonsSaved = true end,
    GetAddOnEnableState = function(name, character)
        if not state.installed[name] then return 0 end
        local per = (Mock.addonState or {})[name] or {}
        local value = per[character or "0"]
        if value == nil then value = per["0"] end
        if value == nil then value = true end
        return value and 2 or 0
    end,
    DoesAddOnExist = function(name) return state.installed[name] or false end,
}
state.cvars = { cooldownViewerEnabled = false, SpellQueueWindow = "400" }
local cvarDefaults = { cooldownViewerEnabled = "1", SpellQueueWindow = "400" }
C_CVar = {
    GetCVarBool = function(name) return state.cvars[name] and true or false end,
    GetCVar = function(name)
        local value = state.cvars[name]
        if type(value) == "boolean" then
            return value and "1" or "0"
        end
        return value
    end,
    GetCVarDefault = function(name) return cvarDefaults[name] end,
    SetCVar = function(name, value)
        if state.combat then error("SetCVar in combat") end
        if name == "cooldownViewerEnabled" then
            state.cvars[name] = value == "1" or value == 1 or value == true
        else
            state.cvars[name] = tostring(value)
        end
        return true
    end,
}
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name) return { frame = frame, name = name } end,
    RegisterAddOnCategory = function() Mock.settingsCategories = (Mock.settingsCategories or 0) + 1 end,
}
C_Secrets = {
    ShouldAurasBeSecret = function() return state.combat end,
    ShouldCooldownsBeSecret = function() return state.combat end,
}
C_XMLUtil = { GetTemplateInfo = function() return {} end }

local Curve = {}
Curve.__index = Curve
function Curve:SetType(kind) self.kind = kind end
function Curve:AddPoint(x, y)
    if issecretvalue(x) or issecretvalue(y) then error("secret in curve point") end
    self.points[#self.points + 1] = { x, y }
end
function Curve:Evaluate(x)
    local value = self.points[1] and self.points[1][2] or 0
    for _, point in ipairs(self.points) do
        if x >= point[1] then value = point[2] end
    end
    return value
end
C_CurveUtil = {
    CreateCurve = function()
        if Mock.refuseCurvesInCombat and state.combat then error("curves refused in combat") end
        return setmetatable({ points = {} }, Curve)
    end,
    CreateColorCurve = function() return setmetatable({ points = {} }, Curve) end,
}

C_Spell = {}
-- Action bars: state.actionSlots[spellID] = { slot, ... }; state.bindings[command] = key.
C_ActionBar = {}
function C_ActionBar.FindSpellActionButtons(id)
    return (state.actionSlots and state.actionSlots[id]) or {}
end
function GetBindingKey(command) return state.bindings and state.bindings[command] or nil end
function GetBindingText(key) return key end
function GetBonusBarOffset() return state.bonusBar or 0 end
function GetActionBarPage() return 1 end
function C_Spell.GetSpellName(id) return state.names[id] or ("Spell " .. id) end
function C_Spell.GetSpellTexture(id) return "icon:" .. id end
function C_Spell.GetSpellInfo(nameOrID)
    for id, name in pairs(state.names) do
        if name == nameOrID and state.known[id] then return { spellID = id, name = name } end
    end
    if type(nameOrID) == "string" then
        local id = tonumber(nameOrID:match("^Spell (%d+)$"))
        if id and state.known[id] then return { spellID = id, name = nameOrID } end
    end
    return nil
end
function C_Spell.GetSpellPowerCost(id) return state.costs[id] or {} end
function C_Spell.GetSpellCooldown(id)
    local cd = state.cooldowns[id] or {}
    return {
        isActive = cd.isActive or false, isOnGCD = cd.isOnGCD, isEnabled = true,
        startTime = MaybeSecret(cd.start or 0), duration = MaybeSecret(cd.duration or 0),
    }
end
local Duration = {}
Duration.__index = Duration
function Duration:EvaluateRemainingDuration(curve)
    local cd = state.cooldowns[self.spell] or {}
    local remaining = 0
    if cd.isActive and cd.start and cd.duration then
        remaining = math.max(0, cd.start + cd.duration - Mock.time)
    end
    return MaybeSecret(curve:Evaluate(remaining))
end
function C_Spell.GetSpellCooldownDuration(id, ignoreGCD) return setmetatable({ spell = id, ignoreGCD = ignoreGCD }, Duration) end
function C_Spell.IsSpellUsable() return true, false end
-- Range: state.outOfRange[id] = true; state.rangeArmed[id] holds EnableSpellRangeCheck's calls.
function C_Spell.IsSpellInRange(id)
    if not state.target then return nil end
    if state.outOfRange and state.outOfRange[id] ~= nil then return MaybeSecret(not state.outOfRange[id]) end
    return MaybeSecret(true)
end
function C_Spell.EnableSpellRangeCheck(id, enable)
    state.rangeArmed = state.rangeArmed or {}
    state.rangeArmed[id] = enable or nil
end
function C_Spell.IsCurrentSpell(name) return state.currentSpell ~= nil and state.currentSpell == name end

C_UnitAuras = {}
function C_UnitAuras.GetPlayerAuraBySpellID(id)
    if state.combat then return nil end
    return state.auras[id] and { spellId = id } or nil
end

C_CooldownViewer = {}
function C_CooldownViewer.IsCooldownViewerAvailable() return state.cdm ~= nil end
function C_CooldownViewer.GetCooldownViewerCategorySet(category, allowUnlearned)
    if allowUnlearned and state.cdmCatalogue then
        return category == 0 and state.cdmCatalogue.essential or category == 1 and state.cdmCatalogue.utility or {}
    end
    -- state.cdmTracked = { buff = { { spellID = n, linked = { ... } } }, bar = { ... } }
    if category == 2 or category == 3 then
        local ids = {}
        for _, entry in ipairs(state.cdmTracked and state.cdmTracked[category == 2 and "buff" or "bar"] or {}) do
            ids[#ids + 1] = entry.spellID
        end
        return ids
    end
    if not state.cdm then return {} end
    return category == 0 and state.cdm.essential or category == 1 and state.cdm.utility or {}
end
function C_CooldownViewer.GetCooldownViewerCooldownInfo(id)
    local linked = {}
    for _, list in pairs(state.cdmTracked or {}) do
        for _, entry in ipairs(list) do
            if entry.spellID == id then
                linked = entry.linked or {}
            end
        end
    end
    return { cooldownID = id, spellID = id, isKnown = true, linkedSpellIDs = linked }
end

---------------------------------------------------------------------------------------------------
-- Driving
---------------------------------------------------------------------------------------------------
function Mock.Fire(event, ...)
    local listeners = Mock.events[event]
    if not listeners then return end
    local list = {}
    for frame in pairs(listeners) do list[#list + 1] = frame end
    for _, frame in ipairs(list) do
        local handler = frame.__scripts.OnEvent
        if handler then handler(frame, event, ...) end
    end
end

-- Advances the clock, running due timers (and OnUpdate once per step on shown frames).
function Mock.Advance(seconds)
    local target = Mock.time + (seconds or 0)
    local guard = 0
    while true do
        guard = guard + 1
        assert(guard < 10000, "timer loop")
        local nextIndex, nextAt
        for index, timer in ipairs(Mock.timers) do
            if not timer.cancelled and timer.at <= target and (not nextAt or timer.at < nextAt) then
                nextIndex, nextAt = index, timer.at
            end
        end
        if not nextIndex then break end
        local timer = Mock.timers[nextIndex]
        Mock.time = math.max(Mock.time, timer.at)
        if timer.every then
            timer.at = timer.at + timer.every
        else
            table.remove(Mock.timers, nextIndex)
        end
        timer.fn()
    end
    Mock.time = target
    for _, frame in ipairs(Mock.frames) do
        local update = frame.__scripts.OnUpdate
        if update and frame:IsVisible() then update(frame, 0.016) end
    end
end

function Mock.Load(root, addon)
    local files = {}
    for line in io.lines(root .. "/" .. addon .. ".toc") do
        line = line:gsub("\r", "")
        if line ~= "" and not line:match("^#") then
            files[#files + 1] = line:gsub("\\", "/")
        end
    end
    local ns = {}
    for _, file in ipairs(files) do
        local chunk, err = loadfile(root .. "/" .. file)
        if not chunk then error(err) end
        chunk(addon, ns)
    end
    return ns
end

return Mock

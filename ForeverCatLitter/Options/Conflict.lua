-- Cooldown conflict prompts. Miao Litter's cooldown rows show the game's tracked cooldowns, so
-- another display of the same list means seeing everything twice. On login this asks once per
-- profile, out of combat, about whichever applies (EllesmereUI first):
--
--   EllesmereUI's Cooldown Manager is loaded (db.ellesmere.cdmChoice)
--     ours    turn EllesmereUI's Cooldown Manager off (disable its addon, reload) and use our rows
--     theirs  hide our rows; the player places EllesmereUI's bars with its unlock mode
--     both    keep both and arrange them by hand
--   the game's own Cooldown Manager display is on (db.native.choice)
--     ours    switch the game's display off (the cooldownViewerEnabled setting, out of combat, as
--             ForeverAuras and EllesmereUI switch it on); the tracked list stays readable
--     theirs  hide our rows and keep the game's display
--     both    keep both
--
--   setup reminder (db.native.setupReminder): after that, if abilities the hints sit on are known
--   but not tracked in the game's Cooldown Manager (nor in a row's own list), say which, with a
--   button to the Cooldown Manager settings. "Not now" asks again next login; "Don't remind me"
--   turns it off.
--
-- "ask" means not answered yet. Either question comes back if the answer was "ours" but the other
-- display is back (EllesmereUI's module re-enabled, the game's display switched on again).
-- The game's display is not asked about while EllesmereUI's Cooldown Manager is loaded: that one
-- needs the game's viewers on.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local UI = ns.UI
local EUI_CDM = "EllesmereUICooldownManager"
local CVAR = "cooldownViewerEnabled"
local dialogs = {} -- kind -> frame

local function RowsEnabled()
    return ns.db.cdTop.enabled or ns.db.cdBottom.enabled
end

local function EllesmereConflict()
    return ns.db.enabled and RowsEnabled() and ns.Ellesmere.ModuleLoaded(EUI_CDM)
end
ns.CooldownConflict = EllesmereConflict

local function NativeConflict()
    return ns.db.enabled and RowsEnabled() and not ns.Ellesmere.ModuleLoaded(EUI_CDM)
        and ns.modules.NativeCDM.DisplayEnabled() == true
end
ns.NativeCooldownConflict = NativeConflict

-- Switches the game's own Cooldown Manager display on or off. Out of combat only. Returns true if
-- the game took the new value.
function ns.SetNativeDisplay(enabled)
    if ns.InCombat() or not (C_CVar and C_CVar.SetCVar) then
        return false
    end
    local ok = pcall(C_CVar.SetCVar, CVAR, enabled and "1" or "0")
    return ok and ns.modules.NativeCDM.DisplayEnabled() == (enabled and true or false)
end

-- Abilities the hints sit on (Hints.lua, HintsForms.lua), as rank lists.
local function HintSpells()
    local R = ns.GameData.ranks
    return {
        R.Rip, R.Rake, R.FerociousBite, { ns.Spells.SHIFTING_POWER },
        R.PrimalBite, R.Maul, R.Lacerate,
        R.Moonfire, R.InsectSwarm, R.Starfire, R.Innervate,
    }
end

-- Names of the hint abilities the character knows but no cooldown row would show; nil when the
-- game's Cooldown Manager can't be read (nothing to say then).
function ns.MissingTrackedSpells()
    local S = ns.Spells
    local Native = ns.modules.NativeCDM
    local tracked = {}
    local function Track(id)
        local name = type(id) == "number" and S.Name(id)
        if name then
            tracked[name] = true
        end
    end
    for _, which in ipairs({ "essential", "utility" }) do
        local spells = Native.Spells(which)
        if spells == nil then
            return nil
        end
        for _, id in ipairs(spells) do
            Track(id)
        end
    end
    for _, rowKey in ipairs({ "cdTop", "cdBottom" }) do
        local cfg = ns.db[rowKey]
        for _, id in ipairs(cfg.extra) do
            Track(id)
        end
        if cfg.source == "custom" then
            for _, id in ipairs(cfg.list) do
                Track(id)
            end
        end
    end
    local missing, seen = {}, {}
    for _, ranks in ipairs(HintSpells()) do
        local known = S.Known(ranks[1])
        local name = known and S.Name(known)
        if name and not tracked[name] and not seen[name] then
            seen[name] = true
            missing[#missing + 1] = name
        end
    end
    return missing
end

local function OpenCooldownSettings()
    local settings = rawget(_G, "CooldownViewerSettings")
    if settings and settings.Show and not ns.InCombat() then
        pcall(settings.Show, settings)
        return true
    end
    return false
end
ns.OpenCooldownSettings = OpenCooldownSettings

local function Close(kind)
    if dialogs[kind] then
        dialogs[kind]:Hide()
    end
    if UI.SyncCurrent then
        UI.SyncCurrent()
    end
end

local function HideOurRows()
    ns.db.cdTop.enabled, ns.db.cdBottom.enabled = false, false
    ns.RefreshAll()
end

-- Turns EllesmereUI's Cooldown Manager off for the next load. A player's addon list can hold a
-- per-character state, which the plain call (character "0") may not override, so both are set;
-- then the list is saved as the game's AddOns panel does before a reload. True only if the
-- addon now reads as disabled for this character.
local function DisableEllesmereCDM()
    if not (C_AddOns and C_AddOns.DisableAddOn) then
        return false
    end
    local character = UnitName and UnitName("player")
    pcall(C_AddOns.DisableAddOn, EUI_CDM)
    if character then
        pcall(C_AddOns.DisableAddOn, EUI_CDM, character)
    end
    if C_AddOns.SaveAddOns then
        pcall(C_AddOns.SaveAddOns)
    end
    if C_AddOns.GetAddOnEnableState and character then
        local ok, state = pcall(C_AddOns.GetAddOnEnableState, EUI_CDM, character)
        if ok and type(state) == "number" then
            return state == 0
        end
    end
    return true
end

local function ChooseEllesmere(choice)
    local L = ns.L
    ns.db.ellesmere.cdmChoice = choice
    Close("ellesmere")
    if choice == "ours" then
        if DisableEllesmereCDM() then
            ns.Print(L["EllesmereUI's Cooldown Manager is turned off. Reloading."])
            if ReloadUI then
                ReloadUI()
            end
        else
            ns.db.ellesmere.cdmChoice = "ask"
            ns.Print(L["Could not turn it off from here. Disable 'EllesmereUI Cooldown Manager' in the addon list."])
        end
    elseif choice == "theirs" then
        HideOurRows()
        ns.Print(L["Miao Litter's cooldown rows are hidden. Use EllesmereUI's unlock mode to place its bars."])
    else
        ns.Print(L["Keeping both. Move Miao Litter with /miao unlock and EllesmereUI's bars with its unlock mode."])
    end
end

local function ChooseNative(choice)
    local L = ns.L
    ns.db.native.choice = choice
    Close("native")
    if choice == "ours" then
        if ns.SetNativeDisplay(false) then
            ns.Print(L["The game's own cooldown display is switched off. Miao Litter still reads your list."])
        else
            ns.db.native.choice = "ask"
            ns.Print(L["Could not switch it off from here. Turn off the Cooldown Manager in the game's options (Gameplay)."])
        end
    elseif choice == "theirs" then
        HideOurRows()
        ns.Print(L["Miao Litter's cooldown rows are hidden; the game's display stays."])
    else
        ns.Print(L["Keeping both."])
    end
end

local setupAsked = false -- this session

local function ChooseSetup(choice)
    setupAsked = true
    Close("setup")
    if choice == "open" then
        if not OpenCooldownSettings() then
            ns.Print(ns.L["Open the Cooldown Manager from the game's options (Gameplay) or Edit Mode."])
        end
    elseif choice == "never" then
        ns.db.native.setupReminder = false
    end
end

-- spec: { name, title, body (text or function), options = { { key, label, note } }, choose }
local function Build(kind, spec)
    local L = ns.L
    local dialog = CreateFrame("Frame", spec.name, UIParent)
    dialog:SetSize(520, 318)
    dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    dialog:SetFrameStrata("DIALOG")
    dialog:SetFrameLevel(120)
    dialog:EnableMouse(true)
    dialog:Hide()
    local bg = UI.Tex(dialog, "BACKGROUND", UI.C.panel[1], UI.C.panel[2], UI.C.panel[3], 0.98)
    bg:SetAllPoints()
    UI.Border(dialog, 1, 1, 1, 0.14)
    local r, g, b = UI.Accent()
    local line = UI.Tex(dialog, "ARTWORK", r, g, b, 0.9)
    line:SetPoint("TOPLEFT")
    line:SetPoint("TOPRIGHT")
    line:SetHeight(2)

    local logo = dialog:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(ns.Media.LOGO)
    logo:SetSize(32, 32)
    logo:SetPoint("TOPLEFT", dialog, "TOPLEFT", 18, -16)
    local title = UI.Text(dialog, 16, 1)
    title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    title:SetText(spec.title)

    local body = UI.Text(dialog, 12, 0.7)
    body:SetWordWrap(true)
    body:SetSpacing(3)
    body:SetPoint("TOPLEFT", dialog, "TOPLEFT", 18, -60)
    body:SetWidth(484)
    dialog.body = body

    -- Placed by Layout, under the body text, whose length varies (the reminder's spell list).
    dialog.rows = {}
    for _, option in ipairs(spec.options) do
        local button = UI.Button(dialog, option[2], 200, 28, function()
            spec.choose(option[1])
        end)
        local note = UI.Text(dialog, 11, 0.55)
        note:SetWordWrap(true)
        note:SetSpacing(2)
        note:SetWidth(264)
        note:SetPoint("LEFT", button, "RIGHT", 14, 0)
        note:SetText(option[3])
        dialog.rows[#dialog.rows + 1] = { button = button, note = note }
    end

    local footer = UI.Text(dialog, 10, 0.4)
    footer:SetPoint("BOTTOMLEFT", dialog, "BOTTOMLEFT", 18, 14)
    footer:SetText(spec.footer)
    dialogs[kind] = dialog
    return dialog
end

local SPECS = {
    ellesmere = function(L)
        return {
            name = "ForeverCatLitterConflict",
            title = L["Two cooldown displays are on"],
            body = L["EllesmereUI's Cooldown Manager and Miao Litter's cooldown rows both show your tracked cooldowns. Pick how you want them:"],
            options = {
                { "ours", L["Use Miao Litter's rows"], L["Turns EllesmereUI's Cooldown Manager off and reloads the interface."] },
                { "theirs", L["Use EllesmereUI's bars"], L["Hides Miao Litter's cooldown rows. Place EllesmereUI's bars with its unlock mode."] },
                { "both", L["Keep both"], L["Nothing changes. Arrange the two yourself."] },
            },
            choose = ChooseEllesmere,
            footer = L["You can change this later: /miao, EllesmereUI page."],
        }
    end,
    setup = function(L)
        return {
            name = "ForeverCatLitterSetup",
            title = L["Track your abilities in the Cooldown Manager"],
            body = function()
                return string.format(L["The cooldown rows and the rotation hints come from the game's Cooldown Manager. These abilities you know are not tracked there yet, so they have no icon and no hint:\n\n%s\n\nAdd them to Essential (top row) or Utility (bottom row)."],
                    table.concat(ns.MissingTrackedSpells() or {}, ", "))
            end,
            options = {
                { "open", L["Open the Cooldown Manager"], L["Where you pick and order what is tracked. Miao Litter follows it."] },
                { "later", L["Not now"], L["Reminds you next time you log in."] },
                { "never", L["Don't remind me"], L["Turn it back on on the Cooldowns page."] },
            },
            choose = ChooseSetup,
            footer = L["You can change this later: /miao, Cooldowns page."],
        }
    end,
    native = function(L)
        return {
            name = "ForeverCatLitterNativeConflict",
            title = L["Two cooldown displays are on"],
            body = L["The game's own Cooldown Manager display and Miao Litter's cooldown rows both show your tracked cooldowns. Pick how you want them:"],
            options = {
                { "ours", L["Use Miao Litter's rows"], L["Switches the game's own display off. Your tracked list stays: Miao Litter keeps reading it."] },
                { "theirs", L["Use the game's display"], L["Hides Miao Litter's cooldown rows."] },
                { "both", L["Keep both"], L["Nothing changes."] },
            },
            choose = ChooseNative,
            footer = L["You can change this later: /miao, Cooldowns page."],
        }
    end,
}

local function Show(kind)
    if ns.InCombat() then
        return false
    end
    local spec = SPECS[kind](ns.L)
    local dialog = dialogs[kind] or Build(kind, spec)
    dialog.body:SetText(type(spec.body) == "function" and spec.body() or spec.body)
    -- Stack the buttons under the text and size the dialog to fit, whatever the text's length.
    local y = 60 + math.max(14, dialog.body:GetStringHeight() or 14) + 18
    for _, row in ipairs(dialog.rows) do
        row.button:ClearAllPoints()
        row.button:SetPoint("TOPLEFT", dialog, "TOPLEFT", 18, -y)
        y = y + math.max(28, row.note:GetStringHeight() or 28) + 16
    end
    dialog:SetHeight(y + 30)
    dialog:Show()
    return true
end

function ns.ShowCooldownConflict()
    return Show("ellesmere")
end

function ns.ShowNativeConflict()
    return Show("native")
end

local pending = false

-- "both" and "theirs" are settled answers. "ours" with the other display still on means it came
-- back, so the question is open again.
local function Open(choice)
    return choice ~= "both" and choice ~= "theirs"
end

local function Check()
    if not ns.ready then
        return
    end
    local kind
    if EllesmereConflict() and Open(ns.db.ellesmere.cdmChoice) then
        kind = "ellesmere"
    elseif NativeConflict() and Open(ns.db.native.choice) then
        kind = "native"
    elseif ns.db.native.setupReminder and not setupAsked and RowsEnabled() then
        local missing = ns.MissingTrackedSpells()
        if missing and #missing > 0 then
            kind = "setup"
        end
    end
    if kind and not Show(kind) then
        pending = true
    end
end

ns.On("PLAYER_ENTERING_WORLD", function()
    C_Timer.After(3, Check)
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    if pending then
        pending = false
        Check()
    end
end)

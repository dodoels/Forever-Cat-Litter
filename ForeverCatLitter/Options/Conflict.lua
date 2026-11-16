-- Cooldown conflict prompt. EllesmereUI's Cooldown Manager and Miao Litter's cooldown rows both
-- display the game's tracked cooldowns, so with both on the player sees them twice. On login this
-- asks once per profile what to do (db.ellesmere.cdmChoice):
--   ours    turn EllesmereUI's Cooldown Manager off (disable its addon, reload) and use our rows
--   theirs  hide our rows; the player places EllesmereUI's bars with its unlock mode
--   both    keep both and arrange them by hand
-- "ask" means not answered yet. It asks again if the answer was "ours" but EllesmereUI's module is
-- back, and never while in combat.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local UI = ns.UI
local EUI_CDM = "EllesmereUICooldownManager"
local dialog

local function RowsEnabled()
    return ns.db.cdTop.enabled or ns.db.cdBottom.enabled
end

local function Conflict()
    return ns.db.enabled and RowsEnabled() and ns.Ellesmere.ModuleLoaded(EUI_CDM)
end
ns.CooldownConflict = Conflict

local function Choose(choice)
    local L = ns.L
    ns.db.ellesmere.cdmChoice = choice
    if dialog then
        dialog:Hide()
    end
    if choice == "ours" then
        local ok = C_AddOns and C_AddOns.DisableAddOn and pcall(C_AddOns.DisableAddOn, EUI_CDM)
        if ok then
            ns.Print(L["EllesmereUI's Cooldown Manager is turned off. Reloading."])
            if ReloadUI then
                ReloadUI()
            end
        else
            ns.db.ellesmere.cdmChoice = "ask"
            ns.Print(L["Could not turn it off from here. Disable 'EllesmereUI Cooldown Manager' in the addon list."])
        end
    elseif choice == "theirs" then
        ns.db.cdTop.enabled, ns.db.cdBottom.enabled = false, false
        ns.RefreshAll()
        ns.Print(L["Miao Litter's cooldown rows are hidden. Use EllesmereUI's unlock mode to place its bars."])
    else
        ns.Print(L["Keeping both. Move Miao Litter with /miao unlock and EllesmereUI's bars with its unlock mode."])
    end
    if UI.SyncCurrent then
        UI.SyncCurrent()
    end
end

local function Build()
    local L = ns.L
    dialog = CreateFrame("Frame", "ForeverCatLitterConflict", UIParent)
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
    title:SetText(L["Two cooldown displays are on"])

    local body = UI.Text(dialog, 12, 0.7)
    body:SetWordWrap(true)
    body:SetSpacing(3)
    body:SetPoint("TOPLEFT", dialog, "TOPLEFT", 18, -60)
    body:SetWidth(484)
    body:SetText(L["EllesmereUI's Cooldown Manager and Miao Litter's cooldown rows both show your tracked cooldowns. Pick how you want them:"])

    local options = {
        { "ours", L["Use Miao Litter's rows"], L["Turns EllesmereUI's Cooldown Manager off and reloads the interface."] },
        { "theirs", L["Use EllesmereUI's bars"], L["Hides Miao Litter's cooldown rows. Place EllesmereUI's bars with its unlock mode."] },
        { "both", L["Keep both"], L["Nothing changes. Arrange the two yourself."] },
    }
    for index, option in ipairs(options) do
        local y = -108 - (index - 1) * 62
        local button = UI.Button(dialog, option[2], 200, 28, function()
            Choose(option[1])
        end)
        button:SetPoint("TOPLEFT", dialog, "TOPLEFT", 18, y)
        local note = UI.Text(dialog, 11, 0.55)
        note:SetWordWrap(true)
        note:SetSpacing(2)
        note:SetWidth(264)
        note:SetPoint("LEFT", button, "RIGHT", 14, 0)
        note:SetText(option[3])
    end

    local footer = UI.Text(dialog, 10, 0.4)
    footer:SetPoint("BOTTOMLEFT", dialog, "BOTTOMLEFT", 18, 14)
    footer:SetText(L["You can change this later: /miao, EllesmereUI page."])
end

function ns.ShowCooldownConflict()
    if ns.InCombat() then
        return false
    end
    if not dialog then
        Build()
    end
    dialog:Show()
    return true
end

local pending = false

local function Check()
    if not ns.ready or not Conflict() then
        return
    end
    local choice = ns.db.ellesmere.cdmChoice
    -- "both" and "theirs" are settled answers. "ours" with the module still loaded means it was
    -- re-enabled, so the question is open again.
    if choice == "both" or choice == "theirs" then
        return
    end
    if not ns.ShowCooldownConflict() then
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

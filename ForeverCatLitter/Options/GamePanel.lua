-- The addon's page in the game's own settings (Esc > Options > AddOns). It complements /miao: a
-- short description, the author and links, and buttons that open the full settings window, unlock
-- the HUD and toggle the main switches. The real settings stay in our own window (Window.lua).
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local UI = ns.UI

-- The simulator link follows the language: wowsimscn.com for Chinese, wowsims.com/forever otherwise.
local function Chinese()
    local language = ns.language or "enUS"
    return language == "zhCN" or language == "zhTW"
end

function ns.Links()
    local L = ns.L
    return {
        { name = "miao.tips", note = L["One-stop feral druid guide"], url = "https://miao.tips" },
        { name = Chinese() and "wowsimscn" or "wowsims", note = L["Combat simulator for every class"],
            url = Chinese() and "https://wowsimscn.com" or "https://wowsims.com/forever" },
        { name = "Bilibili", note = L["The author's page"], url = "https://space.bilibili.com/919498" },
        { name = "Druid Discord", note = L["The druid community"], url = "https://discord.com/invite/classicdruid" },
    }
end

-- Author name by language.
function ns.AuthorName()
    if Chinese() then
        return "@SOSO财高八抖"
    end
    return "@Elspeth"
end

local function Build()
    local L = ns.L
    local panel = CreateFrame("Frame", "ForeverCatLitterGamePanel", UIParent)
    panel:Hide()

    local logo = panel:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(ns.Media.LOGO)
    logo:SetSize(56, 56)
    logo:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)

    local title = UI.Text(panel, 22, 1)
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 14, -4)
    title:SetText(L["Miao Litter"])
    local subtitle = UI.Text(panel, 12, 0.6)
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    subtitle:SetText(string.format(L["Druid HUD for WoW Forever  ·  v%s"], ns.version) .. "  ·  " .. ns.AuthorName())

    local body = UI.Text(panel, 13, 0.8)
    body:SetWordWrap(true)
    body:SetSpacing(4)
    body:SetWidth(560)
    body:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -18)
    body:SetText(L["Resource bars in every form, combo points, shapeshift counter, Clearcasting alert, cat rotation hints and cooldown rows. Everything is configured in Miao Litter's own window."])

    local open = UI.Button(panel, L["Open the full Miao Litter settings"], 260, 30, function()
        if SettingsPanel and SettingsPanel.Hide and not ns.InCombat() then
            pcall(HideUIPanel, SettingsPanel)
        end
        ns.OpenOptions()
    end)
    open:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -18)
    local unlock = UI.Button(panel, L["Unlock"], 120, 30, function(self)
        ns.SetUnlocked(not ns.unlocked)
        self.label:SetText(ns.unlocked and L["Lock"] or L["Unlock"])
    end)
    unlock:SetPoint("LEFT", open, "RIGHT", 10, 0)

    -- A few main switches, so the common "turn this off" needs no second window.
    local switches = {
        { L["Enable the HUD"], "enabled" },
        { L["Combo points"], "combo.enabled" },
        { L["Shapeshift counter"], "shift.enabled" },
        { L["Clearcasting alert"], "omen.enabled" },
        { L["Cat rotation hints"], "hints.enabled" },
        { L["Cooldowns above the bars"], "cdTop.enabled" },
        { L["Cooldowns below the bars"], "cdBottom.enabled" },
    }
    local toggles = {}
    for index, spec in ipairs(switches) do
        local column, row = (index - 1) % 2, math.floor((index - 1) / 2)
        local toggle = UI.Toggle(panel, function(value)
            UI.Set(spec[2], value)
        end)
        toggle:SetPoint("TOPLEFT", open, "BOTTOMLEFT", column * 290, -22 - row * 30)
        local label = UI.Text(panel, 13, 0.85)
        label:SetPoint("LEFT", toggle, "RIGHT", 10, 0)
        label:SetText(spec[1])
        toggles[index] = { toggle = toggle, path = spec[2] }
    end

    local footer = UI.Text(panel, 12, 0.55)
    footer:SetWordWrap(true)
    footer:SetSpacing(4)
    footer:SetWidth(560)
    footer:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -22 - 4 * 30 - 10)
    local lines = {
        L["Commands: /miao, /miao unlock, /miao lock, /miao preview <form>, /miao reset, /miao status, /miao debug"],
        "",
    }
    for _, link in ipairs(ns.Links()) do
        lines[#lines + 1] = link.name .. "  ·  " .. link.note .. "  ·  " .. link.url
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = L["Made by the author for personal use. Feedback is welcome, but nothing is promised."]
    lines[#lines + 1] = L["GPL version 2: copies and modified versions must stay open under the same licence. Follow it strictly."]
    footer:SetText(table.concat(lines, "\n"))

    panel:SetScript("OnShow", function()
        for _, entry in ipairs(toggles) do
            entry.toggle:Set(UI.Get(entry.path))
        end
        unlock.label:SetText(ns.unlocked and L["Lock"] or L["Unlock"])
    end)
    return panel
end

-- Registered once the player is in, so the language is known. Guarded: the page is a convenience.
ns.On("PLAYER_LOGIN", function()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
        return
    end
    local ok, err = pcall(function()
        local panel = Build()
        local category = Settings.RegisterCanvasLayoutCategory(panel, ns.L["Miao Litter"])
        Settings.RegisterAddOnCategory(category)
        ns.settingsCategory = category
    end)
    if not ok then
        ns.Debug("game settings page not registered:", tostring(err))
    end
end)

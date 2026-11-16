-- Traditional Chinese. Clients on zhTW fall back to the Simplified Chinese strings (Locale.lua)
-- for every key not listed here, and to English after that. Add overrides below as needed.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

ns.RegisterLocale("zhTW", {
    ["Miao Litter"] = "貓砂",
    ["General"] = "一般",
    ["Appearance"] = "外觀",
    ["Resource Bars"] = "資源條",
    ["Combo Points"] = "連擊點",
    ["Shapeshift Counter"] = "變形計數",
    ["Clearcasting"] = "清晰預兆",
    ["Rotation Hints"] = "循環提示",
    ["Cooldowns"] = "冷卻",
    ["Profiles"] = "設定檔",
    ["About"] = "關於",
})

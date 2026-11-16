-- English is the key language: every L["..."] key is its own English text, so nothing to register.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

ns.RegisterLocale("enUS", {})

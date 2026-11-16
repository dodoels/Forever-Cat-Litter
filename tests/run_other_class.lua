-- The class gate: on a non-druid the addon must do nothing at all.
--     glua tests/run_other_class.lua
package.path = "tests/?.lua;" .. package.path
local Mock = require("wow_mock")
Mock.state.class = "WARRIOR"

local framesBefore = #Mock.frames
local ns = Mock.Load("ForeverCatLitter", "ForeverCatLitter")
Mock.Fire("ADDON_LOADED", "ForeverCatLitter")
Mock.Fire("PLAYER_LOGIN")
Mock.Fire("PLAYER_ENTERING_WORLD")
Mock.Advance(5)

local failures = 0
local function check(condition, label)
    if not condition then
        failures = failures + 1
        print("FAIL: " .. label)
    end
end

check(ns.isDruid == false, "class detected as not a druid")
check(#Mock.frames == framesBefore, "no frame created (" .. (#Mock.frames - framesBefore) .. " were)")
check(next(Mock.events) == nil, "no event registered")
check(#Mock.timers == 0, "no timer started")
check(ForeverCatLitterDB == nil, "saved variables untouched")
check(ForeverCatLitterHUD == nil and ForeverCatLitterOptions == nil, "no HUD or options frame")
check(SlashCmdList.FOREVERCATLITTER == nil and SLASH_FOREVERCATLITTER1 == nil, "no slash command")
check(ns.modules == nil and ns.L == nil, "no module or locale table built")

print(failures == 0 and "class gate: 8 passed, 0 failed" or ("class gate: " .. failures .. " failed"))
if failures > 0 then
    os.exit(1)
end

--[[
    When Gone
    WhenGone(window, run) runs something once that window is off the screen. For the ones that close by themselves and
    don't say so. Looks every few frames, only until then.
]]

local ByName = require("Framework.ByName")

local FRAMES_BETWEEN_LOOKS = 3

return function(window, run)
    local path = ByName.PathOf(window)
    local function Look()
        local worked, isUp = pcall(function()
            return ByName.OnScreen(path) ~= nil
        end)
        if not (worked and isUp) then return run() end
        ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, Look)
    end
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, Look)
end

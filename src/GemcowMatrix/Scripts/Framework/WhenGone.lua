--[[
    When Gone
    WhenGone(window, run) runs something once that window is off the screen. For the ones that close by themselves and
    don't say so. Looks every few frames, only until then.
]]

local Pieces = require("Framework.Pieces")

local FRAMES_BETWEEN_LOOKS = 3

return function(window, run)
    -- Asked for by name each time, since a window that's gone can leave something else at its address.
    local path = window:GetFullName():match("^%S+%s+(.+)$")
    local function Look()
        local worked, isUp = pcall(function()
            local now = StaticFindObject(path)
            return Pieces.IsReal(now) and now:IsInViewport()
        end)
        if not (worked and isUp) then return run() end
        ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, Look)
    end
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, Look)
end

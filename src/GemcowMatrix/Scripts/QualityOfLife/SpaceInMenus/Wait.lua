--[[
    Wait
    For buttons that take a moment to show up. Only one of these runs at a time.

    Wait.For(context, what, check, onTimeUp) runs the check each frame until it gives back true, or time runs out.
    Wait.IsWaiting() is whether one is still running.
]]

local Wait = {}

local MOST_FRAMES = 90 -- how long to wait for a button to show up

local isWaiting = false

function Wait.IsWaiting() return isWaiting end

function Wait.For(context, what, check, onTimeUp)
    isWaiting = true
    local framesLeft = MOST_FRAMES
    local function Again()
        ExecuteInGameThreadAfterFrames(1, function()
            local worked, result = pcall(check)
            framesLeft = framesLeft - 1
            if worked and not result and framesLeft > 0 then return Again() end
            isWaiting = false
            if not worked then
                context.Log(what .. " didn't work: " .. tostring(result))
            elseif not result then
                context.Log(what .. " isn't possible right now.")
                if onTimeUp then pcall(onTimeUp) end
            end
        end)
    end
    Again()
end

return Wait

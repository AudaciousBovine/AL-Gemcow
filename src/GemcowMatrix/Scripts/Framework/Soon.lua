--[[
    Soon
    For something that has to happen after a change, when a lot can change together. Soon(frames, run) gives back a
    function. However often you call that one, run only runs once, that many frames after the first.
]]

return function(frames, run)
    local isComing = false
    return function()
        if isComing then return end
        isComing = true
        ExecuteInGameThreadAfterFrames(frames, function()
            isComing = false
            run()
        end)
    end
end

--[[
    Right Click
    RightClick.Count() goes up by one each time the right mouse button is pressed. The engine's plain pieces can't tell
    a script about right clicks, so whatever the mouse is on compares it with the last time it looked.
]]

local RightClick = {}

local count = 0

RegisterKeyBind(Key.RIGHT_MOUSE_BUTTON, function()
    ExecuteInGameThread(function() count = count + 1 end)
end)

function RightClick.Count() return count end

return RightClick

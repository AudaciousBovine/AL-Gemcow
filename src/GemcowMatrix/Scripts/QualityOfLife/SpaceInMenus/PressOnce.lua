--[[
    PressOnce
    Presses one of the game's buttons for a key. When that's Space, the game presses the button you last clicked
    by itself, so pressing that one too would do it twice. Gives back whether it was pressed, by either of them.
]]

local Actions = require("Framework.Actions")
local Pieces = require("Framework.Pieces")
local Press = require("Framework.Press")

return function(button)
    if Pieces.IsReal(button) and Actions.IsGamePressing(button) then return true end
    return Press(button)
end

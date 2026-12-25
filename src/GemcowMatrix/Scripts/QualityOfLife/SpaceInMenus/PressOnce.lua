--[[
    PressOnce
    Presses one of the game's buttons for the Space key. The game presses the button you last clicked when you press
    Space, so pressing that one too would do it twice. Gives back whether it was pressed, by either of them.
]]

local Pieces = require("Framework.Pieces")
local Press = require("Framework.Press")

return function(button)
    if Pieces.IsReal(button) and button.Button:HasKeyboardFocus() then return true end
    return Press(button)
end

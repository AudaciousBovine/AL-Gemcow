--[[
    Press
    Presses one of the game's own buttons, the same as clicking it, sound and all. Press(button) gives back
    whether it could be pressed. It can't if the button isn't showing or is greyed out.
]]

local ByName = require("Framework.ByName")
local Pieces = require("Framework.Pieces")

return function(button)
    if not Pieces.IsReal(button) or not button:IsVisible() or not button.Button:GetIsEnabled() then return false end
    local name = ByName.ClickOn(button, "OnButtonClickedEvent")
    if not name then error("the game's button has no click") end
    button[name](button)
    return true
end

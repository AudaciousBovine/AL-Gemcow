--[[
    Return Button
    The square button that goes back, for the bottom left corner of our own screens. Pointing at it says what it does.

    ReturnButton(owner, words, onClick) is one, as big as Style.Button.Square. Words can be left out. Gives back an
    OwnButton, for OwnButton.Watch.
]]

local OwnButton = require("Framework.OwnButton")
local OwnTooltip = require("Framework.OwnTooltip")

local ICON = "/Game/AGCMC/UIMisc/Texture/T_ReturnIcon"

return function(owner, words, onClick)
    local button = OwnButton.Make(owner, { Icon = ICON, Kind = "Square", Back = "Frame", OnClick = onClick })
    if words then OwnTooltip.Add(owner, button.Button, words) end
    return button
end

--[[
    One Line
    Some words that always stay on one line. They get smaller if they don't fit, but never bigger.

    OneLine(owner, words, preset, colour, width) is one, that wide. Preset is from Style.Text, and colour from
    Style.Colour. It's as tall as the preset needs, however small the words get, so nothing under it moves.
]]

local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local WHOLE, ONLY_SMALLER = 2, 1 -- the engine's numbers for how to fit it
local TALL = 2.125 -- how much taller a line is than the size of its words

return function(owner, words, preset, colour, width)
    local box = Pieces.Plain("ScaleBox", owner)
    box:SetStretch(WHOLE)
    box:SetStretchDirection(ONLY_SMALLER)
    local slot = box:AddChild(Pieces.Words(owner, words, preset, colour))
    slot:SetHorizontalAlignment(Pieces.LEFT)
    slot:SetVerticalAlignment(Pieces.MIDDLE)
    box:SetVisibility(Pieces.CLICK_THROUGH)
    return Pieces.InBox(owner, box, width, math.ceil(preset.Size * TALL / Style.STEP) * Style.STEP)
end

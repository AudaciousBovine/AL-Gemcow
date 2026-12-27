--[[
    Own Tooltip
    OwnTooltip.Add(owner, piece, words) shows a small box with those words when the mouse rests on the piece. The engine
    puts it by the mouse and takes it away again. The piece has to be one the mouse can touch.
]]

local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnTooltip = {}

local BLACK = { R = 0.0, G = 0.0, B = 0.0, A = 0.85 } -- so it can be read over anything
local EDGES = { Left = Style.Space.Medium, Top = Style.Space.Small, Right = Style.Space.Medium,
    Bottom = Style.Space.Small }

function OwnTooltip.Add(owner, piece, words)
    local box = Pieces.Plain("Overlay", owner)
    Pieces.Layer(box, Pieces.Block(owner, BLACK), Pieces.FILL, Pieces.FILL)
    Panel.AddLines(box, owner)
    Pieces.Layer(box, Pieces.Words(owner, words, Style.Text.Medium, Style.Colour.Text), Pieces.MIDDLE, Pieces.MIDDLE,
        EDGES)
    piece:SetToolTip(box)
end

return OwnTooltip

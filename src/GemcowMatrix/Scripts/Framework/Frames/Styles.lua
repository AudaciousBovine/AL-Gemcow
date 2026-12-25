--[[
    Styles
    What a piece is made of besides its words: the game's window or our own version of it, the backing, and the lines
    and diamonds on top. Part of Frames.
]]

local Colours = require("Framework.Frames.Colours")
local Pieces = require("Framework.Pieces")

local Styles = {}

Styles.WINDOW = { Dark = 0, Copper = 1 } -- the game's own numbers. The rest are put together here.

-- Pictures the game puts behind its own names, bright in the middle and dark at the edges.
local GLOWS = {
    Soft = "/Game/AGCMC/UIMisc/Texture/T_GFCenterGradient", -- gem names
    Bright = "/Game/AGCMC/UIMisc/Texture/T_GFWindow_CenterGradient", -- commissions
}

-- How far the backing stays from the edges, so it meets the lines without covering them.
Styles.EDGES = {
    Dark = { Left = 0, Top = 0, Right = 0, Bottom = 3 },
    Copper = { Left = 17, Top = 7, Right = 17, Bottom = 17 },
    Panel = { Left = 8, Top = 8, Right = 8, Bottom = 8 },
    Upgrade = { Left = 8, Top = 8, Right = 8, Bottom = 8 },
    Button = { Left = 6, Top = 6, Right = 6, Bottom = 6 },
    Speech = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
    None = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
}

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local CLEAR = { R = 0.0, G = 0.0, B = 0.0, A = 0.0 }
Styles.SPEECH_BLACK = { R = 0.0, G = 0.0, B = 0.0, A = 0.85 } -- the game's own, like the diamond's
local DIAMOND_COLOUR = { R = 0.706, G = 0.58, B = 0.478, A = 1.0 }
local DIAMOND_SIZE, DIAMOND_EDGE = 23, 25
local TAIL_SIZE, TAIL_ACROSS, TAIL_OVERLAP = 60, 30, 8

-- Hides the game's window, so only what's put on it shows.
function Styles.ClearWindow(window)
    window["Border Brush Color"] = CLEAR
    window.Border_44:SetBrushColor(CLEAR)
    window.BackgroundBlur_37:SetVisibility(Pieces.HIDDEN)
end

-- What goes behind the backing.
function Styles.AddBase(inside, window, controller, style)
    if style == "Button" then
        local button = Pieces.Button(controller)
        button:SetVisibility(Pieces.CLICK_THROUGH)
        Pieces.Layer(inside, Pieces.InBox(window, button, 1, 1), Pieces.FILL, Pieces.FILL)
    elseif style == "Speech" then
        Pieces.Layer(inside, Pieces.Block(window, Styles.SPEECH_BLACK), Pieces.FILL, Pieces.FILL)
        local tail = Pieces.Picture(window, TEXTURES .. "T_BubbleEnd", Styles.SPEECH_BLACK)
        tail:SetRenderTranslation({ X = TAIL_ACROSS, Y = TAIL_SIZE - TAIL_OVERLAP }) -- hangs off the bottom
        Pieces.Layer(inside, Pieces.InBox(window, tail, TAIL_SIZE, TAIL_SIZE), Pieces.LEFT, Pieces.DOWN)
    end
end

-- What goes over it. The diamond's size and how far it is from the edge are for smaller ones.
function Styles.AddLines(inside, window, controller, style, diamondSize, diamondEdge)
    diamondSize, diamondEdge = diamondSize or DIAMOND_SIZE, diamondEdge or DIAMOND_EDGE
    if style ~= "Panel" and style ~= "Upgrade" then return end
    Pieces.Layer(inside, Pieces.Notched(controller), Pieces.FILL, Pieces.FILL)
    if style ~= "Upgrade" then return end
    for _, side in ipairs({ Pieces.LEFT, Pieces.RIGHT }) do
        local diamond = Pieces.Picture(window, TEXTURES .. "GFWindow_Rec2", DIAMOND_COLOUR)
        Pieces.Layer(inside, Pieces.InBox(window, diamond, diamondSize, diamondSize), side, Pieces.MIDDLE,
            { Left = diamondEdge, Right = diamondEdge })
    end
end

function Styles.MakeBacking(window, look)
    local backing = Pieces.Block(window, Colours.BLACK)
    if GLOWS[look.Glow] then backing:SetBrushFromTexture(Pieces.Load(GLOWS[look.Glow]), false) end
    return backing
end

return Styles

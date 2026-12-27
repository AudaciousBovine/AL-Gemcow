--[[
    Styles
    What a piece is made of besides its words: the game's window or our own version of it, the back and the glow, and
    the lines and diamonds on top. Part of Frames.
]]

local Colours = require("Framework.Frames.Colours")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")

local Styles = {}

Styles.WINDOW = { Dark = 0, Copper = 1 } -- the game's own numbers. The rest are put together here.

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local FADED_BACK = TEXTURES .. "T_WhiteCenterGradient"
local FADE_PART = { Left = 0.4, Top = 0.0, Right = 0.4, Bottom = 0.0 } -- its fade, which stays as wide on any size

-- The game's own coloured glows. They aren't see-through, only darker at the edges.
local GLOWS = {
    Soft = "T_GFCenterGradient", -- behind gem names
    Bright = "T_GFWindow_CenterGradient", -- behind commissions
}

-- How far the back and the glow stay from the edges, so it meets the lines without covering them.
Styles.EDGES = {
    Dark = { Left = 0, Top = 0, Right = 0, Bottom = 3 },
    Copper = { Left = 17, Top = 7, Right = 17, Bottom = 17 },
    Faded = { Left = 0, Top = 2, Right = 0, Bottom = 2 },
    Panel = { Left = 8, Top = 8, Right = 8, Bottom = 8 },
    Upgrade = { Left = 8, Top = 8, Right = 8, Bottom = 8 },
    Button = { Left = 6, Top = 6, Right = 6, Bottom = 6 },
    Speech = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
    None = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
}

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

-- What goes behind the back. Gives back its blur, if it has one of its own.
function Styles.AddBase(inside, window, controller, style)
    if style == "Faded" then -- the one behind Matrix's own menus
        return (select(2, Panel.AddBack(inside, window)))
    elseif style == "Button" then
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

-- The back, which is all one colour, and the glow over it. On a faded one, the back fades out at the sides too.
function Styles.AddBacks(inside, window, look)
    local backs = { Back = look.Style == "Faded" and Pieces.Stretched(window, FADED_BACK, FADE_PART, Colours.WHITE)
        or Pieces.Block(window, Colours.BLACK) }
    backs.Glow = Pieces.Picture(window, TEXTURES .. GLOWS[look.GlowStyle], Colours.WHITE)
    backs.BackSlot = Pieces.Layer(inside, backs.Back, Pieces.FILL, Pieces.FILL)
    backs.GlowSlot = Pieces.Layer(inside, backs.Glow, Pieces.FILL, Pieces.FILL)
    return backs
end

-- Their colours and strengths. Edges is how far they stay from the sides.
function Styles.ShowBacks(backs, look, controller, edges)
    backs.Back:SetColorAndOpacity(Colours.Of(look.BackColour, controller) or Colours.BLACK)
    backs.Back:SetRenderOpacity(look.Backing / 100)
    backs.Glow:SetColorAndOpacity(Colours.Of(look.GlowColour, controller) or Colours.WHITE)
    backs.Glow:SetRenderOpacity(look.GlowStrength / 100)
    backs.BackSlot:SetPadding(edges)
    backs.GlowSlot:SetPadding(edges)
end

return Styles

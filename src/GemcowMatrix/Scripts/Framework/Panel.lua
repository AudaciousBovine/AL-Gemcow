--[[
    Panel
    The dark see-through box behind our windows. It fades out at the sides, like the main menu's buttons, with a thin
    line along the top and bottom. Only the pictures are the game's.

    - Panel.Make(owner, hasDiamond) is a whole one, with what's behind it blurred. Gives back the panel, and an empty
      "CanvasPanel" that fills it, to put things on.
    - Panel.AddBack(overlay, owner) puts only what's behind everything on an overlay: the dark part, the blur and the
      lines. Clicks go through it. Gives back the dark part and the blur.
    - Panel.Line(owner) is one thin line, as wide as what it's in.
    - Panel.AddLines(overlay, owner) puts only the lines on an overlay.
    - Panel.AddDiamond(overlay, owner) puts the ornament on its top line.
    - Panel.Title(owner, words) is a strip with the diamond, for the name of a screen, and its words, in case they
      change. It's Panel.TITLE_HEIGHT tall, and as wide as what it's in.
]]

local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local Panel = {}

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local BACK, LINE, DIAMOND = TEXTURES .. "T_GFGradient_Black_Center", TEXTURES .. "T_GFWindow_Line",
    TEXTURES .. "T_WindowRec_New"
-- The fade is a fifth of the picture on each side. It stays this wide on any size, so the middle is good to read on.
local FADE, FADE_PART = 40, { Left = 0.2, Top = 0.0, Right = 0.2, Bottom = 0.0 }
local BACK_COLOUR, LINE_COLOUR = { R = 1.0, G = 1.0, B = 1.0, A = 0.75 }, { R = 1.0, G = 1.0, B = 1.0, A = 0.5 }
local LINE_HEIGHT = 2
local BLUR, BLUR_EDGES = 3.0, { Left = FADE, Top = LINE_HEIGHT, Right = FADE, Bottom = LINE_HEIGHT }
local DIAMOND_SIZE, DIAMOND_UP = 25, -14.5 -- so it sits on the line

Panel.TITLE_HEIGHT = 64

function Panel.Line(owner)
    return Pieces.InBox(owner, Pieces.Picture(owner, LINE, LINE_COLOUR), nil, LINE_HEIGHT)
end

function Panel.AddLines(overlay, owner)
    for _, side in ipairs({ Pieces.UP, Pieces.DOWN }) do
        Pieces.Layer(overlay, Panel.Line(owner), Pieces.FILL, side)
    end
end

function Panel.AddDiamond(overlay, owner)
    local diamond = Pieces.InBox(owner, Pieces.Picture(owner, DIAMOND, Style.Colour.Diamond), DIAMOND_SIZE,
        DIAMOND_SIZE)
    diamond:SetRenderTranslation({ X = 0, Y = DIAMOND_UP })
    diamond:SetVisibility(Pieces.CLICK_THROUGH)
    Pieces.Layer(overlay, diamond, Pieces.MIDDLE, Pieces.UP)
end

function Panel.AddBack(overlay, owner)
    local back = Pieces.Stretched(owner, BACK, FADE_PART, BACK_COLOUR)
    back:SetVisibility(Pieces.CLICK_THROUGH)
    local blur = Pieces.Plain("BackgroundBlur", owner)
    blur:SetBlurStrength(BLUR)
    blur:SetApplyAlphaToBlur(true) -- so it fades along with the rest
    blur:SetVisibility(Pieces.CLICK_THROUGH)
    Pieces.Layer(overlay, back, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(overlay, blur, Pieces.FILL, Pieces.FILL, BLUR_EDGES)
    Panel.AddLines(overlay, owner)
    return back, blur
end

function Panel.Make(owner, hasDiamond)
    local layers, inside = Pieces.Plain("Overlay", owner), Pieces.Plain("CanvasPanel", owner)
    Panel.AddBack(layers, owner):SetVisibility(Pieces.VISIBLE) -- so clicks don't reach what's behind it
    Pieces.Layer(layers, inside, Pieces.FILL, Pieces.FILL)
    if hasDiamond then Panel.AddDiamond(layers, owner) end
    layers:SetVisibility(Pieces.ONLY_INSIDE)
    inside:SetVisibility(Pieces.ONLY_INSIDE)
    return layers, inside
end

function Panel.Title(owner, words)
    local panel, inside = Panel.Make(owner, true)
    local text, space = Pieces.Words(owner, words, Style.Text.Title, Style.Colour.Text), Pieces.Plain("Overlay", owner)
    Pieces.Layer(space, text, Pieces.MIDDLE, Pieces.MIDDLE)
    local slot = inside:AddChildToCanvas(space)
    slot:SetAnchors({ Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 1.0, Y = 1.0 } })
    slot:SetOffsets({ Left = 0, Top = 0, Right = 0, Bottom = 0 })
    return Pieces.InBox(owner, panel, nil, Panel.TITLE_HEIGHT), text
end

return Panel

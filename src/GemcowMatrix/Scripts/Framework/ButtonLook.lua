--[[
    Button Look
    Draws one of our buttons. OwnButton is the button itself, and what it does.

    - ButtonLook.Draw(button, owner, look) makes all of its pieces, and puts them on the button. Look is the same as for
      OwnButton.Make. Face is what drops when it's pressed, Line has its icon and words, and Frame is what's
      around it. A raised one has two instead, Up and Down. One that has to be held has a Filling, which goes across.
    - ButtonLook.ShowSideLines(button, isShown) is for the thin lines beside a picked tab's words. They fade.
]]

local FadeShow = require("Framework.FadeShow")
local OwnTooltip = require("Framework.OwnTooltip")
local Panel = require("Framework.Panel")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local ButtonLook = {}

local COLOURS = Style.Colour

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local BACKGROUND, GLOW, LINE = TEXTURES .. "T_GFGradient_Black_Center", TEXTURES .. "T_GFSelected",
    TEXTURES .. "T_GFWindow_Line"
-- Ours fade away at the edges, for under the mouse and behind a picked one. The game's are for if ours can't load.
local SOFT_GLOW, SOFT_SQUARE_GLOW = "Textures/UI_Glow_Soft", "Textures/UI_Glow_Soft_Square"
-- Our frame with a thicker bottom, and how much of it isn't stretched. The bottom has the whole edge and its corner.
local RAISED = "UIElements/UI_Element_ButtonRaised"
local RAISED_EDGE = { Left = 0.1, Top = 10 / 54, Right = 0.1, Bottom = 14 / 54 }
local PICKED_GLOW, PICKED_EDGES = TEXTURES .. "T_GFWindow_CenterGradient", { Top = 2, Bottom = 2 }

local LINE_HEIGHT = 2
local SIDE_LINE, SIDE_LINE_WIDTH, SIDE_LINE_HEIGHT = TEXTURES .. "T_GCMCTitleDeco", 80, 16
local SHORTEST_SIDE_LINE = 40 -- any less room than that, and there are none
local SIDE_LINE_COLOUR = { R = 1.0, G = 0.847, B = 0.533, A = 0.5 }
local GLOW_EDGES = { Left = 4, Top = 4, Right = 4, Bottom = 4 }
local function White(opacity) return { R = 1.0, G = 1.0, B = 1.0, A = opacity } end
local BACKGROUND_COLOUR, LINE_COLOUR = White(0.7), White(0.5)

local function AddBack(layers, owner, back)
    if back == "None" then return nil end
    local picture = back == "Frame" and Pieces.Frame(owner) or Pieces.Picture(owner, BACKGROUND, BACKGROUND_COLOUR)
    Pieces.Layer(layers, picture, Pieces.FILL, Pieces.FILL)
    return back == "Frame" and picture or nil
end

local function MakeGlow(owner, size, fallback, colour)
    local ours = Picture.Load(owner, size.Width == size.Height and SOFT_SQUARE_GLOW or SOFT_GLOW)
    return Pieces.Picture(owner, ours or fallback, colour)
end

-- A soft glow, and for one that stands alone, a line above and below and the diamond on top. Hidden until it's picked.
local function MakePicked(owner, size, isAlone)
    local picked = Pieces.Plain("Overlay", owner)
    local glow = MakeGlow(owner, size, PICKED_GLOW, COLOURS.Picked)
    if isAlone then Panel.AddLines(picked, owner) end
    Pieces.Layer(picked, glow, Pieces.FILL, Pieces.FILL, PICKED_EDGES)
    if isAlone then Panel.AddDiamond(picked, owner) end
    return picked
end

-- One of the thin lines beside a picked tab's words, like the game has beside a title. The gap is on the words' side.
local function AddSideLine(owner, line, isLeft)
    local picture = Pieces.Picture(owner, SIDE_LINE, SIDE_LINE_COLOUR)
    picture:SetRenderTransformAngle(isLeft and 0 or 180)
    local piece, gap = Pieces.InBox(owner, picture, SIDE_LINE_WIDTH, SIDE_LINE_HEIGHT), Style.Space.Medium
    Pieces.NextInLine(line, piece, 0):SetPadding({ Left = isLeft and 0 or gap, Top = 0, Right = isLeft and gap or 0,
        Bottom = 0 })
    return FadeShow.New(piece, Pieces.CLICK_THROUGH, false)
end

-- Two frames, and only one shows: the raised one, or the game's plain one lower down, for when it's pressed. What gets
-- the mouse doesn't move.
local function Raise(button, owner, height)
    local whole, ours = Pieces.Plain("Overlay", owner), Picture.Load(owner, RAISED)
    button.Up = ours and Pieces.Stretched(owner, ours, RAISED_EDGE, COLOURS.White) or Pieces.Frame(owner)
    button.Down = Pieces.Frame(owner)
    button.Down:SetVisibility(Pieces.HIDDEN)
    Pieces.Layer(whole, button.Up, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(whole, button.Down, Pieces.FILL, Pieces.FILL, { Top = height })
    Pieces.Layer(whole, button.Face, Pieces.FILL, Pieces.FILL, { Bottom = height })
    return whole
end

function ButtonLook.Draw(button, owner, look)
    local size = button.Size
    local layers, line = Pieces.Plain("Overlay", owner), Pieces.Plain("HorizontalBox", owner)
    if size.Picked == "Lines" then
        -- At the left side there's only the one after the words, or the other would push the icon over.
        button.SideLines, button.LineSides = {}, look.Left and 1 or 2
        if not look.Left then button.SideLines[1] = AddSideLine(owner, line, true) end
    end
    if look.Icon then
        button.Icon = Pieces.Picture(owner, look.Icon, COLOURS.Icon)
        if look.Angle then button.Icon:SetRenderTransformAngle(look.Angle) end
        Pieces.NextInLine(line, Pieces.InBox(owner, button.Icon, size.Icon, size.Icon), 0)
    end
    local iconRoom = look.Left and not look.Icon and size.Icon or 0
    if look.Words then
        button.Words = Pieces.Words(owner, look.Words, size.Text, COLOURS.Text)
        if look.WrapAt then button.Words.WrapTextAt = look.WrapAt end
        if not look.Left then button.Words:SetJustification(1) end -- in the middle
        Pieces.NextInLine(line, button.Words, (look.Icon or look.Left) and iconRoom + Style.Space.Small or 0)
    end
    if button.SideLines then button.SideLines[#button.SideLines + 1] = AddSideLine(owner, line, false) end
    button.Glow = MakeGlow(owner, size, GLOW, COLOURS.Glow)
    button.Glow:SetRenderOpacity(0.0)

    -- See-through and on top, so it gets the mouse anywhere on it. Not for the keyboard, or Space would press it too.
    button.Button = Pieces.Plain("Button", owner)
    button.Button.IsFocusable = false
    button.Button:SetBackgroundColor(COLOURS.Clear)
    if look.Hover then OwnTooltip.Add(owner, button.Button, look.Hover) end

    local back = look.Back or size.Back
    local isRaised = size.Raised and back == "Frame"
    if not isRaised then button.Frame = AddBack(layers, owner, back) end
    if size.Picked then
        local picked = MakePicked(owner, size, size.Picked == "Diamond")
        Pieces.Layer(layers, picked, Pieces.FILL, Pieces.FILL)
        button.Picked = FadeShow.New(picked, Pieces.CLICK_THROUGH, false)
    end
    if look.IsHeld then
        button.Filling = Pieces.Block(owner, COLOURS.Scroll)
        button.Filling:SetRenderTransformPivot({ X = 0.0, Y = 0.5 }) -- it fills up from the left
        button.Filling:SetRenderScale({ X = 0.0, Y = 1.0 })
        Pieces.Layer(layers, button.Filling, Pieces.FILL, Pieces.FILL, GLOW_EDGES)
    end
    Pieces.Layer(layers, button.Glow, Pieces.FILL, Pieces.FILL, GLOW_EDGES)
    line:SetRenderTransformPivot({ X = look.Left and 0.0 or 0.5, Y = 0.5 }) -- the side it grows from
    Pieces.Layer(layers, line, look.Left and Pieces.LEFT or Pieces.MIDDLE, Pieces.MIDDLE,
        { Left = look.Left and size.Left or 0 })
    if size.HasLine then
        Pieces.Layer(layers, Pieces.InBox(owner, Pieces.Picture(owner, LINE, LINE_COLOUR), nil, LINE_HEIGHT),
            Pieces.FILL, Pieces.UP)
    end
    button.Face = layers
    if isRaised then layers = Raise(button, owner, size.Raised) end
    Pieces.Layer(layers, button.Button, Pieces.FILL, Pieces.FILL)
    button.Line = line
    button.Piece = Pieces.InBox(owner, layers, button.Width, size.Height)
end

-- As long as there's room for beside the words, and none beside a really long name.
function ButtonLook.ShowSideLines(button, isShown)
    if not button.SideLineWidth then -- measured once, while they're hidden
        button.Line:ForceLayoutPrepass()
        local sides = button.LineSides
        local room = button.Width - button.Line:GetDesiredSize().X - (sides == 1 and button.Size.Left or 0)
        local beside = room / sides - Style.Space.Medium - Style.Space.Small
        button.SideLineWidth = math.min(SIDE_LINE_WIDTH, math.floor(beside / Style.STEP) * Style.STEP)
    end
    local width = button.SideLineWidth
    local isRoom = width >= SHORTEST_SIDE_LINE
    for _, line in ipairs(button.SideLines) do
        if isRoom then
            line.Piece:SetWidthOverride(width)
            line.Piece:SetHeightOverride(SIDE_LINE_HEIGHT * width / SIDE_LINE_WIDTH) -- so it keeps its shape
        end
        line:Show(isShown and isRoom)
    end
end

return ButtonLook

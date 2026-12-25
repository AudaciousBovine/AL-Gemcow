--[[
    Preview
    A small version of a piece for the list of layers, with its style and colours. It fills whatever it's put in, and
    always shows clearly, even if the real one is see-through. Part of Frames.
]]

local Colours = require("Framework.Frames.Colours")
local Label = require("Framework.Frames.Label")
local Pieces = require("Framework.Pieces")
local Styles = require("Framework.Frames.Styles")

local SMALL_ICON, SMALL_ICON_EDGE = 20, 14
local SMALL_DIAMOND, SMALL_DIAMOND_EDGE = 12, 10

-- The game's window has empty space around it, so it's stretched past the edges by this much
-- to fill the row.
local STRETCH = {
    Dark = { Left = 0, Top = -9, Right = 0, Bottom = -2 },
    Copper = { Left = -3, Top = -3, Right = -3, Bottom = -3 },
}

-- How far the colour stays from a preview's edges. Copper's is inside its rails.
local SMALL_EDGE = { Left = 3, Top = 3, Right = 3, Bottom = 3 }
local SMALL_EDGES = { Copper = { Left = 14, Top = 9, Right = 14, Bottom = 9 } }

return function(owner, controller, look, name)
    local inside = Pieces.Plain("Overlay", owner)
    local windowStyle = Styles.WINDOW[look.Style]
    if windowStyle then
        local window = Pieces.Window(controller)
        window.ShowRec = false
        window:SetWindowStyle(windowStyle)
        window.Image_Rec:SetVisibility(Pieces.HIDDEN)
        window:SetVisibility(Pieces.CLICK_THROUGH)
        Pieces.Layer(inside, window, Pieces.FILL, Pieces.FILL, STRETCH[look.Style])
    elseif look.Style == "Speech" then
        Pieces.Layer(inside, Pieces.Block(owner, Styles.SPEECH_BLACK), Pieces.FILL, Pieces.FILL) -- no room for the tail
    else
        Styles.AddBase(inside, owner, controller, look.Style)
    end
    local backing = Styles.MakeBacking(owner, look)
    backing:SetColorAndOpacity(Colours.Of(look.BackColour, controller) or Colours.BLACK)
    backing:SetRenderOpacity(look.Backing / 100)
    Pieces.Layer(inside, backing, Pieces.FILL, Pieces.FILL, SMALL_EDGES[look.Style] or SMALL_EDGE)
    Styles.AddLines(inside, owner, controller, look.Style, SMALL_DIAMOND, SMALL_DIAMOND_EDGE)
    Pieces.Layer(inside, Pieces.Text(controller, name, "S", Colours.Of(look.TextColour, controller)),
        Pieces.MIDDLE, Pieces.MIDDLE)
    local function AddIcon(icon, side, edges)
        local isAlone = name == "" and (look.IconLeft == "" or look.IconRight == "")
        icon = Label.Icon(owner, controller, look, icon, SMALL_ICON)
        if not icon then return end
        Pieces.Layer(inside, icon, isAlone and Pieces.MIDDLE or side, Pieces.MIDDLE, not isAlone and edges or nil)
    end
    AddIcon(look.IconLeft, Pieces.LEFT, { Left = SMALL_ICON_EDGE })
    AddIcon(look.IconRight, Pieces.RIGHT, { Right = SMALL_ICON_EDGE })
    return inside
end

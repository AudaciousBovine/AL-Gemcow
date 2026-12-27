--[[
    Own Scroll
    OwnScroll.Make(owner) is a "ScrollBox" with a thin, soft bar that matches our menus. The bar only shows when there's
    more than fits. It takes up OwnScroll.WIDTH at the right side.

    The engine can't put the bar on the left, so OwnScroll.BarOnLeft(scroll) mirrors the whole box, and everything in it
    has to be mirrored back with OwnScroll.MirrorBack(piece). Then the pieces' left is their right.
]]

local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnScroll = {}

local BAR, GAP = 4, 2 -- the gap is on each side of it

OwnScroll.WIDTH = BAR + GAP * 2

local function Tint(brush, colour) brush.TintColor = { SpecifiedColor = colour, ColorUseRule = 0 } end

function OwnScroll.Make(owner)
    local scroll = Pieces.Plain("ScrollBox", owner)
    -- Before it's on the screen, since it only reads its style when it's first drawn.
    local style = scroll.WidgetBarStyle
    Tint(style.NormalThumbImage, Style.Colour.Scroll)
    Tint(style.HoveredThumbImage, Style.Colour.Picked)
    Tint(style.DraggedThumbImage, Style.Colour.Picked)
    scroll:SetScrollbarThickness({ X = BAR, Y = BAR })
    scroll:SetScrollBarPadding({ Left = GAP, Top = 0, Right = GAP, Bottom = 0 })
    return scroll
end

local MIRRORED = { X = -1, Y = 1 }

function OwnScroll.BarOnLeft(scroll) scroll:SetRenderScale(MIRRORED) end

function OwnScroll.MirrorBack(piece) piece:SetRenderScale(MIRRORED) end

return OwnScroll

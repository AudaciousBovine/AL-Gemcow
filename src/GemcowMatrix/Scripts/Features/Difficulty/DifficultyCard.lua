--[[
    Difficulty Card
    One tarot card. It only draws and moves. DifficultyWindow says where to.

    - DifficultyCard.Make(owner, picture, below) is one, starting that far below its place.
    - card:Deal(number, done) slides it to its place. Number is its turn, since they come one after another.
    - card:Lift(isLifted) grows it up from its bottom edge, like it's being picked up, or puts it back down.
    - card:Dim(isDim) is for while another one is lifted.
    - card:MoveTo(x, y, seconds) slides it that far from its place, lifted, and card:Leave() puts it away.
    - card:Look(seconds) moves it along, and gives back whether it was clicked. card.IsOver is whether the mouse is on
      it.
    - card.Piece is what goes on the screen.
]]

local OwnButton = require("Framework.OwnButton")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local Slide = require("Framework.Slide")
local Style = require("Framework.Style")

local DifficultyCard = {}
DifficultyCard.__index = DifficultyCard

local SIZE, TIMES = Style.Card, Style.Slide
-- Ours fades out before its edge, so it has to be bigger than the card.
local GLOW, GLOW_OUT = "Textures/UI_Glow_Soft_Square", -80
local GLOW_EDGES = { Left = GLOW_OUT, Top = GLOW_OUT, Right = GLOW_OUT, Bottom = GLOW_OUT }
local BOTTOM = { X = 0.5, Y = 1.0 }

function DifficultyCard.Make(owner, picture, below)
    local self = setmetatable({ Below = below }, DifficultyCard)
    local layers, soft = Pieces.Plain("Overlay", owner), Picture.Load(owner, GLOW)
    if soft then
        local glow = Pieces.Picture(owner, soft, Style.Colour.Glow)
        Pieces.Layer(layers, glow, Pieces.FILL, Pieces.FILL, GLOW_EDGES)
        self.Glow = Slide.New(function(now) glow:SetRenderOpacity(now.Opacity) end, { Opacity = 0 })
    end
    Pieces.Layer(layers, Pieces.Picture(owner, picture, Style.Colour.White), Pieces.FILL, Pieces.FILL)
    self.Button = OwnButton.Make(owner, { Kind = SIZE })
    Pieces.Layer(self.Button.Face, layers, Pieces.FILL, Pieces.FILL)
    layers:SetVisibility(Pieces.CLICK_THROUGH)
    self.Piece = self.Button.Piece
    self.Piece:SetRenderTransformPivot(BOTTOM)
    self.Slide = Slide.Piece(self.Piece, { Y = below })
    return self
end

function DifficultyCard:Light(isLit, seconds)
    if self.Glow then self.Glow:To({ Opacity = isLit and 1 or 0 }, seconds) end
end

function DifficultyCard:Deal(number, done)
    self:Light(false, TIMES.Deal)
    self.Slide:To({ X = 0, Y = 0, Scale = 1, Opacity = 1 }, TIMES.Deal, (number - 1) * TIMES.Beat, done)
end

function DifficultyCard:Lift(isLifted)
    self:Light(isLifted, TIMES.Lift)
    self.Slide:To({ Scale = isLifted and SIZE.Lift or 1, Opacity = 1 }, TIMES.Lift)
end

function DifficultyCard:Dim(isDim) self.Slide:To({ Scale = 1, Opacity = isDim and SIZE.Dim or 1 }, TIMES.Lift) end

function DifficultyCard:MoveTo(x, y, seconds)
    self:Light(true, seconds)
    self.Slide:To({ X = x, Y = y, Scale = SIZE.Lift, Opacity = 1 }, seconds)
end

function DifficultyCard:Leave()
    self:Light(false, TIMES.Lift)
    self.Slide:To({ Y = self.Below, Scale = 1 }, TIMES.Away)
end

function DifficultyCard:Look(seconds)
    self.Slide:Look(seconds)
    if self.Glow then self.Glow:Look(seconds) end
    local isClicked = self.Button:Look(seconds)
    self.IsOver = self.Button.IsOver
    return isClicked
end

return DifficultyCard

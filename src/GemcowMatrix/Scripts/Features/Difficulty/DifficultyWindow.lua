--[[
    Difficulty Window
    Where you pick a difficulty from its tarot cards. It doesn't know where they come from or what picking one does.

    The cards slide up in a row. The one under the mouse lifts, with a small panel under it. Clicking one slides it to
    the left and puts the others away, with a big panel beside it that has the button to accept it. Back and Escape go
    back one step, and from the row of cards they leave.

    DifficultyWindow.New(player, look, attempt) puts one up. Look has:
    - Layer, Title and Hint, which is some smaller words under it.
    - Cards, from easiest to hardest, up to six. Each has its Value, its Picture, and what DifficultyPanels
      shows: its Name, its Rows, and maybe Words and Details.
    - AcceptWords and OnAccept(value), and BackWords and OnBack.
    - Window, the full name of the game's window behind it that Escape closes. Leave it out if something else listens
      for Escape, and have that run window:Back().
    - OnProblem, for if it stops working.
    window:Close() fades it out.
]]

local DifficultyCard = require("Features.Difficulty.DifficultyCard")
local DifficultyPanels = require("Features.Difficulty.DifficultyPanels")
local EscapeGuard = require("Framework.EscapeGuard")
local Icons = require("Framework.Icons")
local OwnButton = require("Framework.OwnButton")
local OwnScreen = require("Framework.OwnScreen")
local Pieces = require("Framework.Pieces")
local Slide = require("Framework.Slide")
local Style = require("Framework.Style")

local DifficultyWindow = {}
DifficultyWindow.__index = DifficultyWindow

local SPACE, CARD, TIMES = Style.Space, Style.Card, Style.Slide
local CENTRE, CORNER = { X = 0.5, Y = 0.5 }, { X = 0.0, Y = 1.0 }
local EVERYWHERE = { Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 1.0, Y = 1.0 } }
-- From the middle of the screen. The cards are placed by their bottom edge, since they grow up from it.
local TITLE_Y, HINT_Y, CARDS_Y, PANEL_Y = -468, -416, 176, 200
local PICKED_X, PICKED_Y, BIG_X = -400, 280, 160
local AWAY = 1000 -- how far down is off the screen
local BACK_EDGE, BACK_WIDTH, BACK_ICON = 48, 180, "T_ReturnIcon"
local SHADE = { R = 0.0, G = 0.0, B = 0.0, A = 0.8 } -- over whatever is behind
local BLUR = 8.0

-- From is the part of the screen it's measured from, and pivot is the part of the piece that goes there.
local function Put(self, piece, from, pivot, x, y, width, height)
    local slot = self.Screen.Canvas:AddChildToCanvas(piece)
    slot:SetAnchors({ Minimum = from, Maximum = from })
    slot:SetAlignment(pivot)
    slot:SetPosition({ X = x, Y = y })
    if width then slot:SetSize({ X = width, Y = height }) else slot:SetAutoSize(true) end
    return slot
end

local function AddSlide(self, slide)
    self.Slides[#self.Slides + 1] = slide
    return slide
end

-- Dark all the time, and blurred while there's a panel to read.
local function AddShade(self, owner)
    local shade, blur = Pieces.Block(owner, SHADE), Pieces.Plain("BackgroundBlur", owner)
    shade:SetVisibility(Pieces.VISIBLE) -- so clicks don't reach what's behind it
    blur:SetVisibility(Pieces.CLICK_THROUGH)
    for _, piece in ipairs({ shade, blur }) do
        local slot = self.Screen.Canvas:AddChildToCanvas(piece)
        slot:SetAnchors(EVERYWHERE)
        slot:SetOffsets({ Left = 0, Top = 0, Right = 0, Bottom = 0 })
    end
    self.Blur = AddSlide(self, Slide.New(function(now) blur:SetBlurStrength(now.Strength) end, { Strength = 0 }))
end

local function AddCards(self, owner, looks)
    for i, look in ipairs(looks) do
        local card = DifficultyCard.Make(owner, look.Picture, AWAY)
        card.Info, card.X = look, (i - (#looks + 1) / 2) * (CARD.Width + CARD.Gap)
        card.Slot = Put(self, card.Piece, CENTRE, { X = 0.5, Y = 1.0 }, card.X, CARDS_Y)
        card.Small = DifficultyPanels.Small(owner, look, function(piece, width)
            return Put(self, piece, CENTRE, { X = 0.5, Y = 0.0 }, 0, PANEL_Y, width, 1)
        end)
        self.Cards[i] = card
    end
end

function DifficultyWindow:SetBlurred(isBlurred)
    self.Blur:To({ Strength = isBlurred and BLUR or 0 }, isBlurred and Style.Fade.In or Style.Fade.Out)
end

-- The row of cards, at first and after going back to it.
function DifficultyWindow:Deal()
    if self.Picked then self.Picked.Big:Show(false) end
    self.Picked, self.Lifted, self.IsReady = nil, nil, false
    if self.Guard then self.Guard:Block(false) end
    self.HintFade:To({ Opacity = 1 }, Style.Fade.In)
    self:SetBlurred(false)
    for i, card in ipairs(self.Cards) do
        card:Deal(i, i == #self.Cards and function() self.IsReady = true end or nil)
    end
end

-- Over the others, glow included.
function DifficultyWindow:PutOnTop(card)
    for _, other in ipairs(self.Cards) do other.Slot:SetZOrder(other == card and 1 or 0) end
end

-- Nothing if there's no card under the mouse.
function DifficultyWindow:Lift(card)
    local old = self.Lifted
    self.Lifted = card
    if old then old.Small:Show(false) end
    if card then card.Small:Show(true) end
    if card then self:PutOnTop(card) end
    for _, other in ipairs(self.Cards) do
        if other == card then
            other:Lift(true)
        else
            if other == old then other:Light(false, TIMES.Lift) end
            other:Dim(card ~= nil)
        end
    end
    if (old ~= nil) ~= (card ~= nil) then self:SetBlurred(card ~= nil) end
end

function DifficultyWindow:Pick(card)
    if not self.IsReady or self.Picked then return end
    if self.Lifted then self.Lifted.Small:Show(false) end
    self.Picked, self.Lifted = card, nil
    if not card.Big then
        card.Big = DifficultyPanels.Big(self.Screen:Holder(), card.Info, self.AcceptWords, function()
            if self.Picked == card then self.OnAccept(card.Info.Value) end
        end, function(piece, width, height)
            return Put(self, piece, CENTRE, { X = 0.5, Y = 1.0 }, BIG_X, PICKED_Y, width, height)
        end)
        self.Buttons[#self.Buttons + 1] = card.Big.Button
    end
    if self.Guard then self.Guard:Block(true) end
    self.HintFade:To({ Opacity = 0 }, Style.Fade.Out)
    self:SetBlurred(true)
    self:PutOnTop(card)
    for _, other in ipairs(self.Cards) do
        if other == card then
            other:MoveTo(PICKED_X - other.X, PICKED_Y - CARDS_Y, TIMES.Away)
        else
            other:Leave()
        end
    end
    card.Big:Show(true)
end

function DifficultyWindow:Back()
    if self.Picked then return self:Deal() end
    self.OnBack()
end

-- The first thing that's looked at each frame. Moves everything along, and notices which card the mouse is on.
local function MakeLooker(self)
    local looker = {}
    function looker.Look(_, seconds)
        if self.Picked and self.Guard and self.Guard:WasPressed() then self:Deal() end
        for _, slide in ipairs(self.Slides) do slide:Look(seconds) end
        local over, clicked
        for _, card in ipairs(self.Cards) do
            if card:Look(seconds) then clicked = card end
            if card.IsOver then over = card end
            card.Small:Look(seconds)
            if card.Big then card.Big:Look(seconds) end
        end
        if self.IsReady and not self.Picked then
            -- Stays up for a moment after the mouse leaves, so not between two cards.
            self.OffCards = over and 0 or (self.OffCards or 0) + seconds
            if over ~= self.Lifted and (over or self.OffCards >= Style.Hover.Out) then self:Lift(over) end
        end
        looker.OnClick = clicked and function() self:Pick(clicked) end
        return clicked ~= nil and self.IsReady and not self.Picked
    end
    return looker
end

function DifficultyWindow.New(player, look, attempt)
    local self = setmetatable({ Cards = {}, Slides = {}, AcceptWords = look.AcceptWords, OnAccept = look.OnAccept,
        OnBack = look.OnBack }, DifficultyWindow)
    self.Screen = OwnScreen.New(player, look.Layer)
    local worked, problem = pcall(function()
        local owner = self.Screen:Holder()
        AddShade(self, owner)
        Put(self, Pieces.Words(owner, look.Title, Style.Text.Title, Style.Colour.Icon), CENTRE, CENTRE, 0, TITLE_Y)
        local hint = Pieces.Words(owner, look.Hint, Style.Text.Medium, Style.Colour.Text)
        Put(self, hint, CENTRE, CENTRE, 0, HINT_Y)
        self.HintFade = AddSlide(self, Slide.New(function(now) hint:SetRenderOpacity(now.Opacity) end,
            { Opacity = 0 }))
        AddCards(self, owner, look.Cards)
        local back = OwnButton.Make(owner, { Words = look.BackWords, Icon = Icons.Path(BACK_ICON), Kind = "Window",
            Width = BACK_WIDTH, OnClick = function() self:Back() end })
        Put(self, back.Piece, CORNER, CORNER, BACK_EDGE, -BACK_EDGE)
        back:Fit()
        if look.Window then self.Guard = EscapeGuard.New(owner, self.Screen.Canvas, look.Window) end
        self:Deal()
        self.Buttons = { MakeLooker(self), back }
        OwnButton.Watch(owner, self.Buttons, player, attempt, look.OnProblem)
    end)
    if not worked then -- half of one would only be in the way
        self:Close()
        error(problem, 0)
    end
    return self
end

function DifficultyWindow:Close()
    if self.Guard then self.Guard:Release() end
    self.Screen:Close()
end

return DifficultyWindow

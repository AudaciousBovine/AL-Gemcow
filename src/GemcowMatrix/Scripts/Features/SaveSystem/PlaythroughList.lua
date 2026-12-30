--[[
    Playthrough List
    The first thing on Load Game: a card for each playthrough, two beside each other. The mouse wheel scrolls it from
    anywhere on the screen.

    - PlaythroughList.New(owner, canvas, look) is one, without any cards. Canvas is the whole screen's, for the wheel.
      Look has its Height, the Log, and OnOpen(playthrough, x, y) for when a card is clicked. X and Y are where that
      card is from the list's top left corner.
    - list.Piece is what goes on the screen, PlaythroughList.WIDTH wide and OwnScroll.WIDTH more for its bar.
    - list:Fill(playthroughs) puts the cards on it. They're from SaveNotes.
    - list:Open(name) is the same as clicking that playthrough's card. It does nothing if there's none.
    - list:Show(isShown) fades it out and brings it back. list:Set(isShown) does it right away.
    - list.Buttons are for OwnButton.Watch, and list:Look() is for each frame.
]]

local FadeShow = require("Framework.FadeShow")
local OwnScroll = require("Framework.OwnScroll")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local PlaythroughCard = require("Features.SaveCard.PlaythroughCard")
local SaveLook = require("Features.SaveCard.SaveLook")
local ScrollAnywhere = require("Framework.ScrollAnywhere")
local Style = require("Framework.Style")

local PlaythroughList = {}
PlaythroughList.__index = PlaythroughList

local CARD, SPACE = Style.PlaythroughCard, Style.Space
local ACROSS, GAP = 2, SPACE.Large -- how many cards are beside each other
local DOWN = SPACE.Small -- between rows, so the top of the fourth shows there are more

PlaythroughList.WIDTH = CARD.Width * ACROSS + GAP * (ACROSS - 1)

function PlaythroughList.New(owner, canvas, look)
    local piece = OwnScroll.Make(owner)
    return setmetatable({ Owner = owner, Piece = piece, Wheel = ScrollAnywhere.New(owner, canvas, piece), Info = look,
        Buttons = {}, Openers = {}, Shown = FadeShow.New(piece, Pieces.ONLY_INSIDE, true) }, PlaythroughList)
end

local function AddCard(self, space, playthrough, x, y)
    local save = SaveLook.Of(self.Owner, playthrough.Name, playthrough.Main, self.Info.Log)
    local function Opener() self.Info.OnOpen(playthrough, x, y - self.Piece:GetScrollOffset()) end
    local piece, button, name = PlaythroughCard.New(self.Owner, save, Opener)
    self.Openers[playthrough.Name] = Opener
    Place.At(space, piece, x, y, CARD.Width, CARD.Height)
    self.Buttons[#self.Buttons + 1] = button
    self.Buttons[#self.Buttons + 1] = { Look = function(_, seconds) -- never clicked itself
        name:Look(seconds, button.IsOver)
        return false
    end }
end

-- In the middle from top to bottom, if there are too few to fill it.
function PlaythroughList:Fill(playthroughs)
    local rows = math.ceil(#playthroughs / ACROSS)
    local tall = rows * CARD.Height + (rows - 1) * DOWN
    local above = math.max(0, (self.Info.Height - tall) // 2)
    local space = Pieces.Plain("CanvasPanel", self.Owner)
    self.Piece:ClearChildren()
    self.Buttons, self.Openers = {}, {}
    space:SetVisibility(Pieces.ONLY_INSIDE)
    self.Piece:AddChild(Pieces.InBox(self.Owner, space, PlaythroughList.WIDTH, above + tall))
    for i, playthrough in ipairs(playthroughs) do
        local isAlone = i == #playthroughs and i % ACROSS == 1 -- the last one, with none beside it
        local x = isAlone and (PlaythroughList.WIDTH - CARD.Width) / 2 or (i - 1) % ACROSS * (CARD.Width + GAP)
        AddCard(self, space, playthrough, x, above + (i - 1) // ACROSS * (CARD.Height + DOWN))
    end
end

function PlaythroughList:Open(name)
    local opener = self.Openers[name]
    if opener then opener() end
end

function PlaythroughList:Show(isShown)
    self.Shown:Show(isShown)
    self.Wheel:Use(isShown)
end

function PlaythroughList:Set(isShown)
    self.Shown:Set(isShown)
    self.Wheel:Use(isShown)
end

function PlaythroughList:Look() self.Wheel:Look() end

return PlaythroughList

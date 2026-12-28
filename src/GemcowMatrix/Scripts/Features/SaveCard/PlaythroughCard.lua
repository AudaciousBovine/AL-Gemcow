--[[
    Playthrough Card
    One playthrough on the Load Game screen: a small tarot card, with its name beside it, and icons with values under
    that. The whole card is a button.

    PlaythroughCard.New(owner, save, onClick) is one. Save is from SaveLook. Gives back what goes on the screen, and the
    button for OwnButton.Watch.
]]

local IconRow = require("Features.SaveCard.IconRow")
local OneLine = require("Framework.OneLine")
local OwnButton = require("Framework.OwnButton")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local SaveCard = require("Features.SaveCard.SaveCard")
local Style = require("Framework.Style")

local PlaythroughCard = {}

local SIZE, SPACE, TEXT, COLOURS = Style.PlaythroughCard, Style.Space, Style.Text, Style.Colour
local TAROT, VALUE = SIZE.Tarot, { Text = TEXT.Medium, Icon = Style.Icon.Small }
local WHOLE = { Width = SIZE.Width, Height = SIZE.Height, Back = "None" } -- a button as big as the card
local SIDE_WIDTH = SIZE.Width - SIZE.Edge * 2 - TAROT.Width - SPACE.Large
local ACROSS = 3 -- values beside each other
local VALUE_WIDTH = SIDE_WIDTH // ACROSS

local function MakeSide(owner, save)
    local list, line = Pieces.Plain("VerticalBox", owner), nil
    local function Add(piece, top)
        list:AddChildToVerticalBox(piece):SetPadding({ Left = 0, Top = top, Right = 0, Bottom = 0 })
    end
    Add(OneLine(owner, save.Name, TEXT.Title, COLOURS.Icon, SIDE_WIDTH), 0)
    Add(Panel.Line(owner), SPACE.Small)
    local isTight = #save.Rows > ACROSS * 2 -- three lines only just fit
    local first, between = isTight and SPACE.Medium or SPACE.Large, isTight and SPACE.Small or SPACE.Medium
    for i, row in ipairs(save.Rows) do
        if i % ACROSS == 1 then
            line = Pieces.Plain("HorizontalBox", owner)
            Add(line, i == 1 and first or between)
        end
        Pieces.NextInLine(line, Pieces.InBox(owner, IconRow(owner, row, VALUE), VALUE_WIDTH), 0)
    end
    return Pieces.InBox(owner, list, SIDE_WIDTH)
end

function PlaythroughCard.New(owner, save, onClick)
    local layers, line = Pieces.Plain("Overlay", owner), Pieces.Plain("HorizontalBox", owner)
    local button = OwnButton.Make(owner, { Kind = WHOLE, OnClick = onClick })
    Pieces.NextInLine(line, Pieces.InBox(owner, SaveCard.Tarot(owner, save), TAROT.Width, TAROT.Height), 0)
    Pieces.NextInLine(line, MakeSide(owner, save), SPACE.Large)
    line:SetVisibility(Pieces.CLICK_THROUGH) -- so the button gets the mouse
    button:Carry(line, Pieces.LEFT, { Left = SIZE.Edge })
    Panel.AddBack(layers, owner)
    Pieces.Layer(layers, button.Piece, Pieces.FILL, Pieces.FILL)
    layers:SetVisibility(Pieces.ONLY_INSIDE)
    return layers, button
end

return PlaythroughCard

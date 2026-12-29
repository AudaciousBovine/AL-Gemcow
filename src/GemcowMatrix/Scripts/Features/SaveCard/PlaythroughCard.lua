--[[
    Playthrough Card
    One playthrough on the Load Game screen: a small tarot card, with its name beside it, and icons with values under
    that. The whole card is a button.

    PlaythroughCard.New(owner, save, onClick) is one. Save is from SaveLook. Gives back what goes on the screen, the
    button for OwnButton.Watch, and its name, which is from ScrollWords and needs its Look too.
]]

local IconRow = require("Features.SaveCard.IconRow")
local OwnButton = require("Framework.OwnButton")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local SaveCard = require("Features.SaveCard.SaveCard")
local ScrollWords = require("Framework.ScrollWords")
local Style = require("Framework.Style")

local PlaythroughCard = {}

local SIZE, SPACE, TEXT, COLOURS = Style.PlaythroughCard, Style.Space, Style.Text, Style.Colour
local TAROT, VALUE = SIZE.Tarot, { Text = TEXT.Medium, Icon = Style.Icon.Small }
local WHOLE = { Width = SIZE.Width, Height = SIZE.Height, Back = "None" } -- a button as big as the card
local SIDE_WIDTH = SIZE.Width - SIZE.Edge * 2 - TAROT.Width - SPACE.Large
local SPOT_WIDTH = SIDE_WIDTH // 3 -- three beside each other

local function MakeSide(owner, save)
    local list = Pieces.Plain("VerticalBox", owner)
    local name = ScrollWords.New(owner, save.Name, TEXT.Title, COLOURS.Icon, SIDE_WIDTH)
    local function Add(piece, top)
        list:AddChildToVerticalBox(piece):SetPadding({ Left = 0, Top = top, Right = 0, Bottom = 0 })
    end
    Add(name.Piece, 0)
    Add(Panel.Line(owner), SPACE.Small)
    for i, spots in ipairs(save.Spots) do
        local line = Pieces.Plain("HorizontalBox", owner)
        Add(line, i == 1 and SPACE.Medium or SPACE.Small)
        for _, row in ipairs(spots) do
            local piece = row and IconRow(owner, row, VALUE) or Pieces.Plain("HorizontalBox", owner) -- or an empty spot
            Pieces.NextInLine(line, Pieces.InBox(owner, piece, SPOT_WIDTH), 0)
        end
    end
    return Pieces.InBox(owner, list, SIDE_WIDTH), name
end

function PlaythroughCard.New(owner, save, onClick)
    local layers, line = Pieces.Plain("Overlay", owner), Pieces.Plain("HorizontalBox", owner)
    local button = OwnButton.Make(owner, { Kind = WHOLE, OnClick = onClick })
    Pieces.NextInLine(line, Pieces.InBox(owner, SaveCard.Tarot(owner, save), TAROT.Width, TAROT.Height), 0)
    local side, name = MakeSide(owner, save)
    Pieces.NextInLine(line, side, SPACE.Large)
    line:SetVisibility(Pieces.CLICK_THROUGH) -- so the button gets the mouse
    button:Carry(line, Pieces.LEFT, { Left = SIZE.Edge })
    Panel.AddBack(layers, owner)
    Pieces.Layer(layers, button.Piece, Pieces.FILL, Pieces.FILL)
    layers:SetVisibility(Pieces.ONLY_INSIDE)
    return layers, button, name
end

return PlaythroughCard

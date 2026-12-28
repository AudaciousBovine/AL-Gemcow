--[[
    Difficulty Page
    The Difficulty page in Settings, in a save: its tarot card on the left, and on the right what it changes, with the
    buttons under that. The game's own version is on its Settings page behind ours, and this reads that one.
    DifficultyChange does the changing and locking.

    - DifficultyPage.Make(owner, look, attempt) is the page, as a row for SettingsScreen. Look has the Player, the Layer
      of the settings screen, BackWords, and Find(), which gives back the game's version, or nothing once it's gone.
    - DifficultyPage.Close() is for when the settings close, in case the cards or the question are still up.
]]

local DifficultyChange = require("Features.Difficulty.DifficultyChange")
local DifficultyData = require("Features.Difficulty.DifficultyData")
local DifficultyPanels = require("Features.Difficulty.DifficultyPanels")
local OwnButton = require("Framework.OwnButton")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text

local DifficultyPage = {}
DifficultyPage.__index = DifficultyPage

local SPACE, ROW, CONTROL, COLOURS = Style.Space, Style.Button.Row, Style.Button.Control, Style.Colour
local TAROT = Style.SaveCard.Tarot -- so it all fits without scrolling
local RIGHT_WIDTH = ROW.Width - ROW.Start * 2 - TAROT.Width - SPACE.Large

local change -- for the page that's up

local function Edges(left, top) return { Left = left, Top = top, Right = 0, Bottom = 0 } end

-- What it is now. Made again each time that changes.
local function MakeRight(owner, game, info)
    local list = Pieces.Plain("VerticalBox", owner)
    local function Add(piece, top) list:AddChildToVerticalBox(piece):SetPadding(Edges(0, top)) end
    Add(Pieces.Words(owner, DifficultyData.WordsOn(game[info.Button]), Style.Text.Title, COLOURS.Icon), 0)
    if game.DifficultyLocked then
        local words = Pieces.Words(owner, DifficultyData.WordsOn(game.Text_LockHint_0), Style.Text.Medium,
            COLOURS.Text)
        words.WrapTextAt = RIGHT_WIDTH
        Add(words, SPACE.Small)
    end
    Add(Panel.Line(owner), SPACE.Medium)
    Add(DifficultyPanels.Rows(owner, DifficultyData.Rows(game), RIGHT_WIDTH, Style.Text.Large), SPACE.Large)
    return Pieces.InBox(owner, list, RIGHT_WIDTH)
end

function DifficultyPage:Draw()
    local game = self.Find()
    if not game then return end
    local info = DifficultyData.InfoFor(game.SelectedDifficulty)
    self.Card:SetContent(Pieces.Picture(self.Owner, DifficultyData.Picture(info), COLOURS.White))
    self.Right:SetContent(MakeRight(self.Owner, game, info))
    for _, button in ipairs(self.Buttons) do button:Enable(not game.DifficultyLocked) end
end

function DifficultyPage.Make(owner, look, attempt)
    local self = setmetatable({ Owner = owner, Find = look.Find, Explain = "" }, DifficultyPage)
    -- SettingsScreen puts itself on the row as Screen, once this is made.
    change = DifficultyChange.New({ Player = look.Player, Layer = look.Layer, BackWords = look.BackWords,
        Find = look.Find, Hold = function(cancel) self.Screen:Hold(cancel) end,
        Canvas = function() return self.Screen.Screen:Holder() and self.Screen.Screen.Canvas end,
        OnChanged = function() self:Draw() end }, attempt)
    local mine = change
    local line, right = Pieces.Plain("HorizontalBox", owner), Pieces.Plain("VerticalBox", owner)
    local under = Pieces.Plain("HorizontalBox", owner)
    local function Button(words, explain, onClick)
        local button = OwnButton.Make(owner, { Words = words, Kind = "Control",
            WrapAt = CONTROL.Width - SPACE.Medium * 2, OnClick = onClick })
        button.Explain = explain
        return button
    end
    self.Buttons = {
        Button(Text("Difficulty.Change"), Text("Difficulty.Change.Info"), function() mine:Change() end),
        Button(DifficultyData.WordsOn(look.Find().Button_Lock_0), Text("Difficulty.Lock.Info"),
            function() mine:Lock() end),
    }
    self.Card, self.Right = Pieces.Plain("SizeBox", owner), Pieces.Plain("SizeBox", owner)
    self.Card:SetWidthOverride(TAROT.Width)
    self.Card:SetHeightOverride(TAROT.Height)
    for i, button in ipairs(self.Buttons) do Pieces.NextInLine(under, button.Piece, i > 1 and SPACE.Medium or 0) end
    right:AddChildToVerticalBox(self.Right)
    right:AddChildToVerticalBox(under):SetPadding(Edges(0, SPACE.Large))
    Pieces.NextInLine(line, self.Card, ROW.Start):SetVerticalAlignment(Pieces.UP)
    Pieces.NextInLine(line, right, SPACE.Large):SetVerticalAlignment(Pieces.UP)
    for _, piece in ipairs({ line, right, under }) do piece:SetVisibility(Pieces.ONLY_INSIDE) end
    self.Piece = line
    self:Draw()
    return self
end

function DifficultyPage:Fit()
    for _, button in ipairs(self.Buttons) do button:FitTall() end
end

-- The same as a row's: what was clicked, and whether the mouse just went on something else.
function DifficultyPage:Look(seconds)
    local clicked, over
    for _, button in ipairs(self.Buttons) do
        if button:Look(seconds) then clicked = button end
        if button.IsOver then over = button end
    end
    local isNew = over ~= nil and over ~= self.Over
    self.Over, self.WasOver = over, over ~= nil
    if over then self.Explain = over.Explain end
    return clicked, isNew
end

function DifficultyPage.Close()
    if change then change:Close() end
    change = nil
end

return DifficultyPage

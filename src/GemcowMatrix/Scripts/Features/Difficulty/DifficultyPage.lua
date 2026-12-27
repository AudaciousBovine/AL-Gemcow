--[[
    Difficulty Page
    The Difficulty page in Settings, in a save: its tarot card on the left, and on the right what it changes, with the
    buttons under that. The game's own version is on its Settings page behind ours. This reads that one, and has it do
    the changing and locking.

    - DifficultyPage.Make(owner, look, attempt) is the page, as a row for SettingsScreen. Look has the Player, the Layer
      of the settings screen, BackWords, and Find(), which gives back the game's version, or nothing once it's gone.
    - DifficultyPage.Close() is for when the settings close, in case the cards or the question are still up.
]]

local DifficultyData = require("Features.Difficulty.DifficultyData")
local DifficultyPanels = require("Features.Difficulty.DifficultyPanels")
local DifficultyWindow = require("Features.Difficulty.DifficultyWindow")
local OwnButton = require("Framework.OwnButton")
local OwnQuestion = require("Framework.OwnQuestion")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text

local DifficultyPage = {}
DifficultyPage.__index = DifficultyPage

local SPACE, ROW, CONTROL, COLOURS = Style.Space, Style.Button.Row, Style.Button.Control, Style.Colour
local GAME_CARD = "/Game/AGCMC/MenuAndSetting/WBP_DifficultyCard.WBP_DifficultyCard_C"
local CARD_WIDTH, CARD_HEIGHT = 200, 400 -- so it all fits without scrolling
local RIGHT_WIDTH = ROW.Width - ROW.Start * 2 - CARD_WIDTH - SPACE.Large
local LOCK_ICON = "PadLock"
local FRAMES_TO_READ = 2 -- for the game to put the numbers on its pieces

local onTop -- the cards or the question, while one's up

local function Edges(left, top) return { Left = left, Top = top, Right = 0, Bottom = 0 } end

local function InfoFor(value)
    for _, info in ipairs(DifficultyData.CARDS) do
        if info.Value == value then return info end
    end
    error("there's no card for difficulty " .. tostring(value), 0)
end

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
    local info = InfoFor(game.SelectedDifficulty)
    self.Card:SetContent(Pieces.Picture(self.Owner, DifficultyData.Picture(info), COLOURS.White))
    self.Right:SetContent(MakeRight(self.Owner, game, info))
    for _, button in ipairs(self.Buttons) do button:Enable(not game.DifficultyLocked) end
end

-- A moment later, so the game has changed its own page.
function DifficultyPage:DrawSoon()
    ExecuteInGameThreadAfterFrames(FRAMES_TO_READ, function() self.Attempt("Showing the difficulty", function()
        if self.Screen.Screen:Holder() then self:Draw() end
    end) end)
end

-- Escape goes to it while it's up.
function DifficultyPage:PutUp(window, cancel)
    onTop = window
    self.Screen:Hold(cancel)
end

function DifficultyPage:TakeDown()
    self.Screen:Hold(nil)
    DifficultyPage.Close()
end

function DifficultyPage:ShowCards(looks)
    local function Leave() self:TakeDown() end
    local window = DifficultyWindow.New(self.Player, { Layer = self.Layer + 1, Cards = looks,
        Title = Text("Difficulty.Change"), Hint = "", BackWords = self.BackWords, OnBack = Leave,
        AcceptWords = Text("Difficulty.Accept"), OnAccept = function(value)
            Leave()
            local game = self.Find()
            if game then game:SelectDifficulty(value) end
            self:DrawSoon()
        end, OnProblem = Leave }, self.Attempt)
    self:PutUp(window, function() window:Back() end)
end

-- The game's page only has the numbers for the one it's set to. So this has the game draw its cards for a moment, where
-- they can't be seen, and reads those.
function DifficultyPage:Change()
    local game, holder = self.Find(), self.Screen.Screen:Holder()
    if self.IsReading or not (game and holder) then return end
    self.IsReading = true
    local cards, names = {}, {}
    for i, info in ipairs(DifficultyData.CARDS) do
        local card = Pieces.Make(GAME_CARD, self.Player)
        card.Difficulty = info.Value
        card:SetRenderOpacity(0.0)
        self.Screen.Screen.Canvas:AddChildToCanvas(card)
        card:SetVisibility(Pieces.CLICK_THROUGH)
        cards[i], names[i] = card, DifficultyData.WordsOn(game[info.Button])
    end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_READ, function() self.Attempt("Showing the difficulty cards", function()
        self.IsReading = false
        if not self.Screen.Screen:Holder() then return end
        local looks = {}
        for i, info in ipairs(DifficultyData.CARDS) do
            looks[i] = DifficultyData.Look(cards[i], info, names[i])
            cards[i]:RemoveFromParent()
        end
        self:ShowCards(looks)
    end) end)
end

function DifficultyPage:Lock()
    local function Leave() self:TakeDown() end
    self:PutUp(OwnQuestion.Ask(self.Player, { Layer = self.Layer + 1, Words = Text("Difficulty.Lock.Ask"),
        YesWords = DifficultyData.WordsOn(self.Find().Button_Lock_0), YesIcon = LOCK_ICON,
        NoWords = Text("NewGame.Cancel"), OnNo = Leave, OnYes = function()
            Leave()
            local game = self.Find()
            if game then game:ConfirmLockDifficulty() end
            self:DrawSoon()
        end }, self.Attempt), Leave)
end

function DifficultyPage.Make(owner, look, attempt)
    local self = setmetatable({ Owner = owner, Player = look.Player, Layer = look.Layer, Find = look.Find,
        BackWords = look.BackWords, Attempt = attempt, Explain = "" }, DifficultyPage)
    local line, right = Pieces.Plain("HorizontalBox", owner), Pieces.Plain("VerticalBox", owner)
    local under = Pieces.Plain("HorizontalBox", owner)
    local function Button(words, explain, onClick)
        local button = OwnButton.Make(owner, { Words = words, Kind = "Control",
            WrapAt = CONTROL.Width - SPACE.Medium * 2, OnClick = onClick })
        button.Explain = explain
        return button
    end
    self.Buttons = {
        Button(Text("Difficulty.Change"), Text("Difficulty.Change.Info"), function() self:Change() end),
        Button(DifficultyData.WordsOn(look.Find().Button_Lock_0), Text("Difficulty.Lock.Info"),
            function() self:Lock() end),
    }
    self.Card, self.Right = Pieces.Plain("SizeBox", owner), Pieces.Plain("SizeBox", owner)
    self.Card:SetWidthOverride(CARD_WIDTH)
    self.Card:SetHeightOverride(CARD_HEIGHT)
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
    if onTop then onTop:Close() end
    onTop = nil
end

return DifficultyPage

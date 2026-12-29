--[[
    Pause Card
    The save card on our pause menu, for the save you're playing, at the left of the buttons. Its own buttons change and
    lock the difficulty, until it's locked.

    - PauseCard.New(look, attempt, log) puts one on. Look has the Menu (see MenuPieces), the Player, the Layer, and
      Find(), which gives back the game's pause menu, or nothing once it's gone.
    - card:Refresh() reads everything again, and only draws it if something changed.
    - card:Close() is for when the menu closes.
    - It goes in the list for OwnButton.Watch, like a button.
]]

local DifficultyChange = require("Features.Difficulty.DifficultyChange")
local DifficultyData = require("Features.Difficulty.DifficultyData")
local EscapeGuard = require("Framework.EscapeGuard")
local PlaythroughNames = require("Features.SaveSystem.PlaythroughNames")
local RunInfo = require("Features.SaveCard.RunInfo")
local SaveCard = require("Features.SaveCard.SaveCard")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveLook = require("Features.SaveCard.SaveLook")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text

local PauseCard = {}
PauseCard.__index = PauseCard

local FROM_MIDDLE = Style.Button.Pause.Width / 2 + Style.Space.Large
local MINUTES = 1440 -- in a day
local CHANGE_ICON, LOCK_ICON = "JewelryDesign_Refresh", "PadLock"

function PauseCard.New(look, attempt, log)
    local self = setmetatable({ Find = look.Find, Log = log, Attempt = attempt }, PauseCard)
    local menu, owner = look.Menu, look.Menu:Holder()
    local function Canvas() return menu:Holder() and menu.Canvas end
    self.Card = SaveCard.New(owner)
    menu:AddBeside(self.Card.Piece, FROM_MIDDLE)
    self.Guard = EscapeGuard.New(owner, menu.Canvas, menu.Window)
    self.Change = DifficultyChange.New({ Player = look.Player, Layer = look.Layer, Canvas = Canvas,
        Find = function() return DifficultyData.On(self.Find()) end,
        Hold = function(cancel)
            self.Cancel = cancel
            self.Guard:Block(cancel ~= nil)
        end,
        OnChanged = function() self:Refresh() end }, attempt)
    return self
end

-- The day and time, then the same as on any card, then how long you've played.
local function RowsFor(self, window)
    local rows = RunInfo.Rows(window, self.Log)
    self.Attempt("Reading the day", function()
        local clock = FindFirstOf("BP_TimeSubsystem_C")
        local day = math.floor(clock:GetCurrentTotalDays()) + 1 -- the game counts from 0
        local time = math.floor(clock.CurrentTime) % MINUTES
        table.insert(rows, 1, SaveLook.Day(window, day, time, RunInfo.IsTimeLost()))
    end)
    local played = SaveKeeper.IsReady() and SaveKeeper.Playtime()
    if played then rows[#rows + 1] = SaveLook.Playtime(played) end
    return rows
end

local function Read(self, window)
    local game = DifficultyData.On(window)
    if not game then error("the game's difficulty wasn't found", 0) end
    local info = DifficultyData.InfoFor(game.SelectedDifficulty)
    local difficulty, rows = DifficultyData.WordsOn(game[info.Button]), RowsFor(self, window)
    return { Name = PlaythroughNames.Shown(RunInfo.Playthrough()), Rows = rows, IsLocked = game.DifficultyLocked,
        Picture = DifficultyData.Picture(info),
        Does = { Name = difficulty, Rows = DifficultyData.Rows(game) },
        Buttons = not game.DifficultyLocked and {
            { Words = Text("Difficulty.Change"), Icon = CHANGE_ICON, OnClick = function() self.Change:Change() end },
            { Words = DifficultyData.WordsOn(game.Button_Lock_0), Icon = LOCK_ICON,
                OnClick = function() self.Change:Lock() end },
        } or {} }
end

-- All of it as words, to tell if any of it changed.
local function WordsOf(save)
    local words = { save.Name, tostring(save.IsLocked), save.Does.Name }
    for _, rows in ipairs({ save.Rows, save.Does.Rows }) do
        for _, row in ipairs(rows) do
            words[#words + 1] = row.Value
            for _, one in ipairs(row.More or {}) do words[#words + 1] = one.Value end
        end
    end
    for _, button in ipairs(save.Buttons) do words[#words + 1] = button.Words end
    return table.concat(words, "\n")
end

function PauseCard:Refresh()
    local window = self.Find()
    if not window then return end
    local save = Read(self, window)
    self.Change.BackWords = window.Button_Return.Text:ToString()
    local words = WordsOf(save)
    if words == self.Words then return end
    self.Card:Draw(save)
    self.Words = words
end

function PauseCard:Look(seconds)
    if self.Cancel and self.Guard:WasPressed() then self.Cancel() end
    local isClicked = self.Card:Look(seconds)
    self.OnClick = self.Card.OnClick
    return isClicked
end

function PauseCard:Close() self.Change:Close() end

return PauseCard

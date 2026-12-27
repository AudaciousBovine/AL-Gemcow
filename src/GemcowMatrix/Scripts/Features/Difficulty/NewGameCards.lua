--[[
    New Game Cards
    Picks the difficulty of a new save on our own cards. The game's are still there but can't be seen, because they
    start the save. Everything on ours is read from those, so it's in the right language, and stays right if an update
    changes the numbers.

    - NewGameCards.Show(player, attempt) puts ours over the game's, which have just opened. Gives back nothing if they
      aren't open. If ours goes wrong, the game's show again.
    - cards:Close(), on what it gives back, fades ours out.
]]

local DifficultyData = require("Features.Difficulty.DifficultyData")
local DifficultyWindow = require("Features.Difficulty.DifficultyWindow")
local GameClick = require("Framework.GameClick")
local Pieces = require("Framework.Pieces")
local Text = require("Framework.Localization").Text

local NewGameCards = {}

local GAME_CARDS = "WBP_NewGameDifficulty_C"
local LAYER = 3 -- over the game's
local WordsOn = DifficultyData.WordsOn
local FRAMES_TO_READ = 2 -- for the game to put the numbers on its cards

-- What's on the game's cards, for ours.
local function ReadCards(game)
    local looks = {}
    for i, info in ipairs(DifficultyData.CARDS) do
        local card = game[info.Card]
        looks[i] = DifficultyData.Look(card, info, card.DisplayName:ToString(), true)
    end
    return looks
end

local function FindGameCards()
    for _, window in ipairs(FindAllOf(GAME_CARDS) or {}) do
        if Pieces.IsReal(window) and window:IsInViewport() then return window end
    end
    return nil
end

-- Hides everything on the game's window, and lets clicks through it. The window fades itself in, so its own opacity
-- can't be used for this. The words under the title are two pieces down from the one that holds it all.
local function ShowGame(game, isShown)
    local all = game.Text_Hint_0:GetParent():GetParent()
    all:SetRenderOpacity(isShown and 1.0 or 0.0)
    all:SetVisibility(isShown and Pieces.ONLY_INSIDE or Pieces.CLICK_THROUGH)
end

function NewGameCards.Show(player, attempt)
    local game = FindGameCards()
    if not game then return nil end
    local path, cards = game:GetFullName():match("^%S+%s+(.+)$"), {}
    -- Asked for by name each time, since a window that's gone can leave something else at its address.
    local function Game()
        local now = StaticFindObject(path)
        return Pieces.IsReal(now) and now or nil
    end
    function cards:Close()
        self.IsClosed = true
        if self.Window then self.Window:Close() end
    end
    local function GiveBack()
        local now = Game()
        if now then ShowGame(now, true) end
        cards:Close()
    end
    local function Try(what, fn)
        if not attempt(what, fn) then attempt("Going back to the game's difficulty cards", GiveBack) end
    end
    local function Click(button, value)
        local now = Game()
        if now and value then now:SelectCard(value) end
        if now and not GameClick(now, button) then error("the game's button has no click", 0) end
        cards:Close()
    end

    ShowGame(game, false)
    ExecuteInGameThreadAfterFrames(FRAMES_TO_READ, function()
        local now = not cards.IsClosed and Game()
        if not now then return end
        Try("Showing the difficulty cards", function()
            cards.Window = DifficultyWindow.New(player, { Layer = LAYER, Cards = ReadCards(now), Window = path,
                Title = WordsOn(now.Text_Title_0), Hint = WordsOn(now.Text_Hint_0),
                BackWords = WordsOn(now.Button_Back_0), AcceptWords = Text("Difficulty.Accept"),
                OnBack = function() Try("Going back", function() Click("Button_Back") end) end,
                OnAccept = function(value)
                    Try("Starting a new save", function() Click("Button_Confirm", value) end)
                end,
                OnProblem = GiveBack }, attempt)
        end)
    end)
    return cards
end

return NewGameCards

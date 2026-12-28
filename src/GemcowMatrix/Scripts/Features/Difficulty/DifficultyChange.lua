--[[
    Difficulty Change
    Changes or locks the difficulty of the save you're playing, for anywhere that has buttons for it. The game's own
    version is on its Settings page. This has that one do the changing and locking.

    - DifficultyChange.New(look, attempt) is one. Look has the Player, the Layer of the screen it's over, BackWords for
      the button that leaves, and:
      - Find(), which gives back the game's version (see DifficultyData.On), or nothing once it's gone.
      - Canvas(), the "CanvasPanel" of the screen it's over, or nothing once that's gone.
      - Hold(cancel), which gives Escape to what's up, and runs cancel for it. Without one, Escape is normal again.
      - OnChanged(), for once the game has changed its own page.
    - change:Change() puts up the cards, and change:Lock() asks first, then locks it for good.
    - change:Close() is for when the screen it's over closes, in case one of those is still up.
]]

local DifficultyData = require("Features.Difficulty.DifficultyData")
local DifficultyWindow = require("Features.Difficulty.DifficultyWindow")
local OwnQuestion = require("Framework.OwnQuestion")
local Pieces = require("Framework.Pieces")
local Text = require("Framework.Localization").Text

local DifficultyChange = {}
DifficultyChange.__index = DifficultyChange

local GAME_CARD = "/Game/AGCMC/MenuAndSetting/WBP_DifficultyCard.WBP_DifficultyCard_C"
local LOCK_ICON = "PadLock"
local FRAMES_TO_READ = 2 -- for the game to put the numbers on its pieces

function DifficultyChange.New(look, attempt)
    return setmetatable({ Player = look.Player, Layer = look.Layer, BackWords = look.BackWords, Find = look.Find,
        Canvas = look.Canvas, Hold = look.Hold, OnChanged = look.OnChanged, Attempt = attempt }, DifficultyChange)
end

local function ChangedSoon(self)
    ExecuteInGameThreadAfterFrames(FRAMES_TO_READ, function() self.Attempt("Showing the difficulty", function()
        if self.Canvas() then self.OnChanged() end
    end) end)
end

-- Escape goes to it while it's up.
local function PutUp(self, window, cancel)
    self.OnTop = window
    self.Hold(cancel)
end

local function TakeDown(self)
    self.Hold(nil)
    self:Close()
end

local function ShowCards(self, looks)
    local function Leave() TakeDown(self) end
    local window = DifficultyWindow.New(self.Player, { Layer = self.Layer + 1, Cards = looks,
        Title = Text("Difficulty.Change"), Hint = "", BackWords = self.BackWords, OnBack = Leave,
        AcceptWords = Text("Difficulty.Accept"), OnAccept = function(value)
            Leave()
            local game = self.Find()
            if game then game:SelectDifficulty(value) end
            ChangedSoon(self)
        end, OnProblem = Leave }, self.Attempt)
    PutUp(self, window, function() window:Back() end)
end

-- The game's page only has the numbers for the one it's set to. So this has the game draw its cards for a moment, where
-- they can't be seen, and reads those.
function DifficultyChange:Change()
    local game, canvas = self.Find(), self.Canvas()
    if self.IsReading or not (game and canvas) then return end
    self.IsReading = true
    local cards, names = {}, {}
    for i, info in ipairs(DifficultyData.CARDS) do
        local card = Pieces.Make(GAME_CARD, self.Player)
        card.Difficulty = info.Value
        card:SetRenderOpacity(0.0)
        canvas:AddChildToCanvas(card)
        card:SetVisibility(Pieces.CLICK_THROUGH)
        cards[i], names[i] = card, DifficultyData.WordsOn(game[info.Button])
    end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_READ, function() self.Attempt("Showing the difficulty cards", function()
        self.IsReading = false
        if not self.Canvas() then return end
        local looks = {}
        for i, info in ipairs(DifficultyData.CARDS) do
            looks[i] = DifficultyData.Look(cards[i], info, names[i])
            cards[i]:RemoveFromParent()
        end
        ShowCards(self, looks)
    end) end)
end

function DifficultyChange:Lock()
    local function Leave() TakeDown(self) end
    local game = self.Find()
    if not game then return end
    PutUp(self, OwnQuestion.Ask(self.Player, { Layer = self.Layer + 1, Words = Text("Difficulty.Lock.Ask"),
        YesWords = DifficultyData.WordsOn(game.Button_Lock_0), YesIcon = LOCK_ICON,
        NoWords = Text("NewGame.Cancel"), OnNo = Leave, OnYes = function()
            Leave()
            local now = self.Find()
            if now then now:ConfirmLockDifficulty() end
            ChangedSoon(self)
        end }, self.Attempt), Leave)
end

function DifficultyChange:Close()
    if self.OnTop then self.OnTop:Close() end
    self.OnTop = nil
end

return DifficultyChange

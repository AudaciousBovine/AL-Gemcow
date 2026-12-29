--[[
    New Game Window
    Where you name a new save, in place of the game's window. The game's is still there but can't be seen, right behind
    ours, because it checks the name, opens the difficulty cards and starts the save. NewGameCards has our own version
    of those. If ours ever fails, the game's shows again. Going back from the cards, or having the name refused, brings
    this one back with the name you typed.

    You can type any name. What the game gets is the name for its files, from PlaythroughNames, which remembers what you
    typed once the game starts. While the save system is off, the game gets what you typed, like it always did.

    - NewGameWindow.Show(player, starter, menu) puts ours over the game's, if that one just opened. Starter is the part
      of the game that opens it. Menu has FadeOut for the main menu's buttons, FadeOutAll for its title too, and FadeIn.
      They stay hidden until you're back from here.
    - NewGameWindow.GiveBack() goes back to the game's.
]]

local Follow = require("Framework.Follow")
local GameClick = require("Framework.GameClick")
local NameWindow = require("Framework.NameWindow")
local NewGameCards = require("Features.Difficulty.NewGameCards")
local OverGame = require("Framework.OverGame")
local Pieces = require("Framework.Pieces")
local PlaythroughNames = require("Features.SaveSystem.PlaythroughNames")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveNames = require("Features.SaveSystem.SaveNames")
local Text = require("Framework.Localization").Text

local NewGameWindow = {}

local MENU_FOLDER = "/Game/AGCMC/MenuAndSetting/"
local GAME_CLASS = MENU_FOLDER .. "WBP_NewSave.WBP_NewSave_C"
local BACK, STARTS = "OnDifficultyBack", "OnDifficultyConfirmed"
local STARTER_CLASS = MENU_FOLDER .. "BP_MenuSubsystem.BP_MenuSubsystem_C"

local LAYER = 2

-- Our window, the game's one it's over, who's playing, and the main menu's fades. Kept while the difficulty cards are
-- up, and those are Cards.
local open
local attempt, log

local function GameWindow() return open and open.Over:Window() end

local function Close()
    if not open then return end
    if open.Window then open.Window:Close() end
    if open.Cards then open.Cards:Close() end
    open.Window, open.Cards = nil, nil
end

-- All done here, so back to the main menu.
local function Leave()
    if not open then return end
    Close()
    open.Menu.FadeIn()
    open = nil
end

function NewGameWindow.GiveBack()
    if open then open.Over:Show() end
    Leave()
end

local Run -- everything goes through this, and if something doesn't work, the game's own window comes back

-- The game checks the name, then hides its window and shows the difficulty cards. If it refuses the name, there are no
-- cards, only its question about why. This window comes back after either one (see ShowAgain).
local function Inherit()
    local window = GameWindow()
    if not window then return Leave() end
    open.Typed = open.Window.Box:Trimmed()
    -- The game says so itself if there's no name.
    open.Folder = SaveKeeper.IsReady() and open.Typed ~= "" and PlaythroughNames.NewFolder(open.Typed) or nil
    window.EditableText_SaveName:SetText(FText(open.Folder or SaveNames.ToFolder(open.Typed)))
    if not GameClick(window, "WBP_Button_CreateSave") then error("the game's button has no click", 0) end
    -- The buttons come back once you're back from the cards. If that can't be noticed, they come back now instead.
    if not Pieces.IsReal(StaticFindObject(GAME_CLASS .. ":" .. BACK)) then return Leave() end
    Close()
    open.Cards = NewGameCards.Show(open.Player, attempt, log)
    if open.Cards then open.Menu.FadeOutAll() end
end

-- The same as Escape, which the game listens for.
local function Cancel()
    local window = GameWindow()
    if window then window:Esc_Handle() end
    Leave()
end

-- The game's own word, since that one's already translated.
local function CancelWords(game)
    local worked, words = pcall(function() return game.WBP_Button_Cancel.Text:ToString() end)
    return worked and words ~= "" and words or Text("NewGame.Cancel")
end

local function Draw()
    local game = GameWindow()
    if not game then return end
    Close()
    local cancel, inherit = CancelWords(game), Text("NewGame.Inherit")
    open.Window = NameWindow.New(open.Player, { Layer = LAYER, Most = PlaythroughNames.MOST,
        Words = open.Typed or SaveNames.ToShown(game.EditableText_SaveName:GetText():ToString()),
        No = { Words = cancel, Icon = "CrossFinger_Skip", OnClick = function() Run(cancel, Cancel) end },
        Yes = { Words = inherit, Icon = "License", OnClick = function() Run(inherit, Inherit) end },
        OnProblem = NewGameWindow.GiveBack }, attempt)
    open.Over:Hide(game, false)
end

local function IsOurs(window) return open and open.Over:Is(window) end

local function OnEscape(window) if IsOurs(window) then Leave() end end

-- The cards hide the title too, so that fades back in, but the main menu's buttons stay hidden.
local function ShowAgain()
    Run("Showing the New Game window again", function()
        open.Menu.FadeIn()
        open.Menu.FadeOut()
        Draw()
    end)
end

local function OnBack(window) if IsOurs(window) then ShowAgain() end end

-- The difficulty's picked, so the game starts now.
local function OnStarts(window)
    if IsOurs(window) and open.Folder then PlaythroughNames.Set(open.Folder, open.Typed) end
end

-- The game didn't like the name, and has just finished saying why.
local function OnRefused() if open then ShowAgain() end end

function NewGameWindow.Show(player, starter, menu)
    Leave()
    local game = starter.WBP_NewSave
    if not (Pieces.IsReal(game) and game:IsInViewport()) then return end -- the button also closes it
    open = { Player = player, Menu = menu, Over = OverGame.New(game) }
    Run("Showing the New Game window", function()
        Follow(GAME_CLASS, "Esc_Handle", OnEscape, attempt)
        Follow(GAME_CLASS, BACK, OnBack, attempt)
        Follow(GAME_CLASS, STARTS, OnStarts, attempt)
        Follow(GAME_CLASS, "RefocusInvalidSaveName", OnRefused, attempt) -- refused before the cards
        Follow(STARTER_CLASS, "FocusNewSaveName", OnRefused, attempt) -- or after them
        Draw()
        menu.FadeOut()
        log("Showing our New Game window.")
    end)
end

function NewGameWindow.Start(context)
    attempt, log = context.Attempt, context.Log
    Run = OverGame.Runner("New Game window", NewGameWindow.GiveBack, attempt, log)
end

return NewGameWindow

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
local NewGameCards = require("Features.Difficulty.NewGameCards")
local OwnButton = require("Framework.OwnButton")
local OwnTextBox = require("Framework.OwnTextBox")
local OwnWindow = require("Framework.OwnWindow")
local Pieces = require("Framework.Pieces")
local PlaythroughNames = require("Features.SaveSystem.PlaythroughNames")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveNames = require("Features.SaveSystem.SaveNames")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text

local NewGameWindow = {}

local MENU_FOLDER, ICONS = "/Game/AGCMC/MenuAndSetting/", "/Game/AGCMC/UIMisc/Texture/T_Icon_"
local GAME_CLASS = MENU_FOLDER .. "WBP_NewSave.WBP_NewSave_C"
local BACK, STARTS = "OnDifficultyBack", "OnDifficultyConfirmed"
local STARTER_CLASS = MENU_FOLDER .. "BP_MenuSubsystem.BP_MenuSubsystem_C"

local LAYER, WIDTH, EDGE = 2, 640, Style.Space.Medium
-- The quill and the name are measured from the middle to their middles, and together they're centred.
local QUILL_SIZE, QUILL_GAP, NAME_WIDTH, NAME_HEIGHT = Style.Icon.Huge, 4, 500, Style.TextBox.Height
local QUILL = { OwnWindow.MIDDLE, -(NAME_WIDTH + QUILL_GAP) / 2, EDGE + (NAME_HEIGHT - QUILL_SIZE) / 2,
    QUILL_SIZE, QUILL_SIZE }
local NAME = { OwnWindow.MIDDLE, (QUILL_SIZE + QUILL_GAP) / 2, EDGE, NAME_WIDTH, NAME_HEIGHT }
-- The buttons are in the bottom corners, and grow towards each other if their words are longer. The widths are the
-- smallest they can be. If they'd get closer than the edge's space, the window gets wider.
local CANCEL_WIDTH, INHERIT_WIDTH = 180, 340
local BUTTON_TOP = EDGE + NAME_HEIGHT + Style.Space.Large
local HEIGHT = BUTTON_TOP + Style.Button.Window.Height + EDGE
local FRAMES_UNTIL_TYPING = 2

-- Our window, the game's one by name, who's playing, and the main menu's fades. Kept while the difficulty cards are up,
-- and those are Cards.
local open
local attempt, log

local function GameWindow()
    local window = open and StaticFindObject(open.Game)
    return window and Pieces.IsReal(window) and window or nil
end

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
    local window = GameWindow()
    if window then window:SetRenderOpacity(1.0) end
    Leave()
end

local function Run(what, fn)
    if attempt(what, fn) then return end
    attempt("Going back to the game's New Game window", NewGameWindow.GiveBack)
    log("The game's own New Game window is back.")
end

-- The game checks the name, then hides its window and shows the difficulty cards. If it refuses the name, there are no
-- cards, only its question about why. This window comes back after either one (see ShowAgain).
local function Inherit()
    local window = GameWindow()
    if not window then return Leave() end
    open.Typed = open.Name:Words():gsub("%c", " "):match("^%s*(.-)%s*$")
    -- The game says so itself if there's no name.
    open.Folder = SaveKeeper.IsReady() and open.Typed ~= "" and PlaythroughNames.NewFolder(open.Typed) or nil
    window.EditableText_SaveName:SetText(FText(open.Folder or SaveNames.ToFolder(open.Typed)))
    if not GameClick(window, "WBP_Button_CreateSave") then error("the game's button has no click", 0) end
    -- The buttons come back once you're back from the cards. If that can't be noticed, they come back now instead.
    if not Pieces.IsReal(StaticFindObject(GAME_CLASS .. ":" .. BACK)) then return Leave() end
    Close()
    open.Cards = NewGameCards.Show(open.Player, attempt)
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
    open.Window = OwnWindow.New(open.Player, WIDTH, HEIGHT, LAYER)
    local holder = open.Window:Holder()
    local function Put(piece, place) open.Window:Put(piece, table.unpack(place)) end
    local function Button(words, icon, side, width, onClick)
        local button = OwnButton.Make(holder, { Words = words, Icon = ICONS .. icon, Kind = "Window", Width = width,
            OnClick = function() Run(words, onClick) end })
        Put(button.Piece, { side, EDGE, BUTTON_TOP })
        return button
    end
    open.Name = OwnTextBox.Make(holder, { Width = NAME_WIDTH, Most = PlaythroughNames.MOST,
        Words = open.Typed or SaveNames.ToShown(game.EditableText_SaveName:GetText():ToString()) })
    Put(Pieces.Picture(holder, ICONS .. "QuillAndInk", Style.Colour.Icon), QUILL)
    Put(open.Name.Piece, NAME)
    local cancel = Button(CancelWords(game), "CrossFinger_Skip", OwnWindow.LEFT, CANCEL_WIDTH, Cancel)
    local inherit = Button(Text("NewGame.Inherit"), "License", OwnWindow.RIGHT, INHERIT_WIDTH, Inherit)
    open.Window:Widen(math.max(WIDTH, EDGE * 3 + cancel:Fit() + inherit:Fit()))
    game:SetRenderOpacity(0.0)
    OwnButton.Watch(holder, { cancel, inherit, open.Name }, open.Player, attempt, NewGameWindow.GiveBack)
    local mine = open.Window
    ExecuteInGameThreadAfterFrames(FRAMES_UNTIL_TYPING, function()
        if not (open and open.Window == mine and mine:Holder()) then return end
        attempt("Putting the typing cursor in the name", function() open.Name:Focus() end)
    end)
end

local function IsOurs(window) return open and window:GetFullName():match("^%S+%s+(.+)$") == open.Game end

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
    open = { Player = player, Menu = menu, Game = game:GetFullName():match("^%S+%s+(.+)$") }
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

function NewGameWindow.Start(context) attempt, log = context.Attempt, context.Log end

return NewGameWindow

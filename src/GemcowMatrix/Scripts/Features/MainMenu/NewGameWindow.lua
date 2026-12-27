--[[
    New Game Window
    Where you name a new save, in place of the game's window. The game's is still there but can't be seen, right behind
    ours, because it checks the name, opens the difficulty cards and starts the save. If ours ever fails, the game's
    shows again.

    - NewGameWindow.Show(player, starter) puts ours over the game's, if that one just opened. Starter is the part of the
      game that opens it.
    - NewGameWindow.GiveBack() goes back to the game's.
]]

local Follow = require("Framework.Follow")
local GameClick = require("Framework.GameClick")
local OwnButton = require("Framework.OwnButton")
local OwnTextBox = require("Framework.OwnTextBox")
local OwnWindow = require("Framework.OwnWindow")
local Pieces = require("Framework.Pieces")
local Text = require("Framework.Localization").Text

local NewGameWindow = {}

local MENU_FOLDER, ICONS = "/Game/AGCMC/MenuAndSetting/", "/Game/AGCMC/UIMisc/Texture/T_Icon_"
local GAME_CLASS = MENU_FOLDER .. "WBP_NewSave.WBP_NewSave_C"
local STARTER_CLASS = MENU_FOLDER .. "BP_MenuSubsystem.BP_MenuSubsystem_C"
local CREAM = { R = 1.0, G = 0.8306, B = 0.590163, A = 1.0 }

-- The sizes are from Bezel. The window's line is 8 down from its real edge, so the name is 12 under the line. The quill
-- and the name are measured from the middle to their middles, and together they're centred.
local LAYER, WIDTH, HEIGHT = 2, 640, 172
local QUILL = { OwnWindow.MIDDLE, -252, 26, 56, 56 }
local NAME_WIDTH, NAME_HEIGHT = 500, 68
local NAME = { OwnWindow.MIDDLE, 30, 20, NAME_WIDTH, NAME_HEIGHT }
-- The buttons are in the bottom corners, and grow towards each other if their words are longer. The widths are the
-- smallest they can be. If they'd get closer than the gap, the window gets wider.
local CANCEL_WIDTH, INHERIT_WIDTH, BUTTON_TOP, EDGE, GAP = 180, 340, 112, 12, 12
local FRAMES_UNTIL_TYPING = 2

local open -- ours, the game's one by name, and who's playing. Kept while the difficulty cards are up.
local attempt, log

local function GameWindow()
    local window = open and StaticFindObject(open.Game)
    return window and Pieces.IsReal(window) and window or nil
end

local function Close()
    if open and open.Window then open.Window:Close() end
    if open then open.Window = nil end
end

function NewGameWindow.GiveBack()
    local window = GameWindow()
    Close()
    if window then window:SetRenderOpacity(1.0) end
    open = nil
end

local function Run(what, fn)
    if attempt(what, fn) then return end
    attempt("Going back to the game's New Game window", NewGameWindow.GiveBack)
    log("The game's own New Game window is back.")
end

-- The game hides its window and shows the difficulty cards. Going back from those goes to the main menu.
local function Inherit()
    local window = GameWindow()
    if not window then return Close() end
    window.EditableText_SaveName:SetText(FText(open.Name:Words()))
    if not GameClick(window, "WBP_Button_CreateSave") then error("the game's button has no click", 0) end
    Close()
end

-- The same as Escape, which the game listens for.
local function Cancel()
    local window = GameWindow()
    if window then window:Esc_Handle() end
    Close()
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
        local button = OwnButton.Make(holder, { Words = words, Icon = ICONS .. icon, Framed = true, Width = width,
            OnClick = function() Run(words, onClick) end })
        Put(button.Piece, { side, EDGE, BUTTON_TOP })
        return button
    end
    open.Name = OwnTextBox.Make(holder, { Width = NAME_WIDTH, Height = NAME_HEIGHT,
        Words = game.EditableText_SaveName:GetText():ToString() })
    Put(Pieces.Picture(holder, ICONS .. "QuillAndInk", CREAM), QUILL)
    Put(open.Name.Piece, NAME)
    local cancel = Button(CancelWords(game), "CrossFinger_Skip", OwnWindow.LEFT, CANCEL_WIDTH, Cancel)
    local inherit = Button(Text("NewGame.Inherit"), "License", OwnWindow.RIGHT, INHERIT_WIDTH, Inherit)
    open.Window:Widen(math.max(WIDTH, EDGE * 2 + GAP + cancel:Fit() + inherit:Fit()))
    game:SetRenderOpacity(0.0)
    OwnButton.Watch(holder, { cancel, inherit }, open.Player, attempt, NewGameWindow.GiveBack)
    local mine = open.Window
    ExecuteInGameThreadAfterFrames(FRAMES_UNTIL_TYPING, function()
        if not (open and open.Window == mine and mine:Holder()) then return end
        attempt("Putting the typing cursor in the name", function() open.Name:Focus() end)
    end)
end

local function OnEscape(window)
    if open and window:GetFullName():match("^%S+%s+(.+)$") == open.Game then Close() end
end

-- The game didn't like the name, and has just finished saying why.
local function OnRefused() if open then Run("Showing the New Game window again", Draw) end end

function NewGameWindow.Show(player, starter)
    Close()
    open = nil
    local game = starter.WBP_NewSave
    if not (Pieces.IsReal(game) and game:IsInViewport()) then return end -- the button also closes it
    open = { Player = player, Game = game:GetFullName():match("^%S+%s+(.+)$") }
    Run("Showing the New Game window", function()
        Follow(GAME_CLASS, "Esc_Handle", OnEscape, attempt)
        Follow(STARTER_CLASS, "FocusNewSaveName", OnRefused, attempt)
        Draw()
        log("Showing our New Game window.")
    end)
end

function NewGameWindow.Start(context) attempt, log = context.Attempt, context.Log end

return NewGameWindow

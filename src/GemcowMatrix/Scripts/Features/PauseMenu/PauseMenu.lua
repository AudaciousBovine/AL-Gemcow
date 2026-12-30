--[[
    Pause Menu
    Our own pause menu, over the game's. The game's stays open behind it, since that's what stops time, blurs the shop
    and hears Escape. Only its buttons are hidden, and they come back if ours ever fails or gets turned off.

    Each of our buttons clicks the game's own one, so the game does the rest. It's also asked for their words, and
    whether you can save right now. The two that leave ask with our own question first (see LeaveQuestion). While the
    save system is on, Save Game asks for a name (see SaveNameWindow). Ones that other mods add to the game's show up
    here too (see MenuList), such as Gemcow Setting's. Settings and Mod Configuration are on the same window, so ours
    fades out while it shows those.

    The save you're playing is beside them (see PauseCard). The rest works without it.

    Shares the on/off switch of our main menu, Gemcow Menus.
]]

local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local GameClick = require("Framework.GameClick")
local Icons = require("Framework.Icons")
local LastSaved = require("Features.PauseMenu.LastSaved")
local LeaveQuestion = require("Features.PauseMenu.LeaveQuestion")
local MenuList = require("Features.MainMenu.MenuList")
local MenuPieces = require("Features.MainMenu.MenuPieces")
local OverGame = require("Framework.OverGame")
local OwnButton = require("Framework.OwnButton")
local PauseCard = require("Features.PauseMenu.PauseCard")
local Pieces = require("Framework.Pieces")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveMenu = require("Features.SaveSystem.SaveMenu")
local SaveNameWindow = require("Features.PauseMenu.SaveNameWindow")
local Soon = require("Framework.Soon")
local State = require("Framework.State.State")
local Style = require("Framework.Style")
local WhenGone = require("Framework.WhenGone")

local PauseMenu = {}

local MENU_FOLDER = "/Game/AGCMC/MenuAndSetting/"
local MENU_CLASS = MENU_FOLDER .. "WBP_PauseMenu.WBP_PauseMenu_C"
local BUTTON_CLASS = MENU_FOLDER .. "WBP_MenuButton.WBP_MenuButton_C"
local ITS_CLICK = "WBP_GCMCButton_" -- in the name of what a game button runs when it's clicked
local LAYER = 10 -- the same as the game's, so its other windows still go on top
local CORNER = { X = 1.0, Y = 1.0 }
local NOTE = { X = -104, Y = -56 } -- from the corner of the game's menu, so it's right above our language bar
local FRAMES_TO_SETTLE = 2 -- so everything that changed together is only looked at once

-- Number is the place, from the bottom up, with room for other mods between them. Game is what the game calls it.
-- Leaves is what the game runs once you've said yes to leaving. HasName is for asking what to call the save first.
-- Opens is what the game runs after its own question, for skipping that one, since our Load Game asks before it loads.
local BUTTONS = {
    { Number = 70, Game = "Button_Continue", Icon = "IllustrationHandbook" },
    { Number = 60, Game = "Button_SaveGame", Icon = "Save", HasName = true },
    { Number = 50, Game = "Button_LoadGame", Icon = "BookCover", Opens = "SpawnLoadGame" },
    { Number = 30, Game = "Button_Setting", Icon = "Cog" },
    { Number = 20, Game = "Button_TutorialReview_0", Icon = "GraduateCap" },
    { Number = 10, Game = "Button_ExitToMenu", Icon = "Compass", Leaves = "Confirm_Event_ExitToMenu" },
    { Number = 0, Game = "Button_ExitToDesktop", Icon = "Exit", Leaves = "Confirm_Event_ExitToDesktop" },
}
local NUMBERS = {} -- by the game's names
for _, info in ipairs(BUTTONS) do NUMBERS[info.Game] = info.Number end

-- Our menu, its save card, what it asks, the game's one it's over, the buttons being watched, and what they said.
local shown
local pageOn -- the game's menu that has Settings or Mod Configuration open on it, by name
local attempt, log, isActive, reload

-- The note that says the game was saved. It can stay there if the game's own buttons come back, since it's not on them.
local function MoveNote(window)
    local slot = window.Inform_GameSaved.Slot
    slot:SetAnchors({ Minimum = CORNER, Maximum = CORNER })
    slot:SetAlignment(CORNER)
    slot:SetPosition(NOTE)
end

-- Everything on the game's menu, except that note.
local function HideTheirs(window)
    local canvas, note = window.CanvasPanel_Menu, window.Inform_GameSaved:GetAddress()
    for i = 0, canvas:GetChildrenCount() - 1 do
        local piece = canvas:GetChildAt(i)
        if piece:GetAddress() ~= note then shown.Over:Hide(piece) end
    end
end

-- Takes ours down, and gives back what it was.
local function TakeDown(seconds)
    local mine = shown
    shown = nil
    if mine and mine.Card then mine.Card:Close() end
    if mine and mine.Leave then mine.Leave:Close() end
    if mine and mine.Naming then mine.Naming:Close() end
    if mine then mine.Menu:Close(seconds) end
    return mine
end

local function GiveBack()
    local mine = TakeDown(0)
    if mine then mine.Over:Show() end
end

local Run -- everything goes through this, and if something doesn't work, the game's own menu comes back

-- Gives back whether it could ask. If not, the game's own question is still there.
local function AskToLeave(info, words)
    return attempt("Asking before leaving", function()
        shown.Leave:Ask(words, info.Icon, function()
            Run(words, function()
                local window = shown and shown.Over:Window()
                if window then window[info.Leaves](window) end
            end)
        end)
    end)
end

-- Gives back whether it could ask. If not, the game just saves, and the day and time are its name.
local function AskForName(words, save)
    SaveKeeper.NameNext(nil) -- in case the last one never got saved
    return SaveKeeper.IsReady() and attempt("Asking for a name", function() shown.Naming:Ask(words, save) end)
end

local function LookFor(info, window)
    local button = MenuList.OnGame(window, info.Game)
    if not button or button:GetVisibility() == Pieces.HIDDEN then return nil end
    local words, path = button.ButtonText:ToString(), ByName.PathOf(button)
    return { Number = info.Number, Words = words, Icon = Icons.Path(info.Icon),
        IsOff = not button.WBP_GCMCButton:GetIsEnabled(), OnClick = function()
            local function Click()
                Run(words, function()
                    local now = ByName.Find(path)
                    if not (now and GameClick(now, ITS_CLICK)) then error("the game's button is gone", 0) end
                end)
            end
            if info.Opens and SaveKeeper.IsReady() then
                return Run(words, function()
                    local now = shown and shown.Over:Window()
                    if now then now[info.Opens](now) end
                end)
            end
            if info.Leaves and AskToLeave(info, words) or info.HasName and AskForName(words, Click) then return end
            Click()
        end }
end

-- What should be on it now, and all of it as words, to tell if any of it changed.
local function WhatToShow(window)
    local align, looks = isActive().PauseAlign, {}
    for _, info in ipairs(BUTTONS) do looks[#looks + 1] = LookFor(info, window) end
    for _, info in ipairs(MenuList.Buttons(window, NUMBERS, true)) do
        looks[#looks + 1] = { Number = info.Number, Words = info.Words, Icon = info.Icon,
            OnClick = function() Run(info.Words, info.Click) end }
    end
    MenuList.Sort(looks)
    local words = { align }
    for _, look in ipairs(looks) do
        look.Kind, look.Left = "Pause", align == "Left"
        words[#words + 1] = look.Words .. (look.IsOff and " (off)" or "")
    end
    return looks, table.concat(words, "\n")
end

local function AddCard(player)
    local over = shown.Over
    attempt("Adding the save card", function()
        local card = PauseCard.New({ Menu = shown.Menu, Player = player, Layer = LAYER,
            Find = function() return over:Window() end }, attempt, log)
        card:Refresh()
        shown.Card = card
    end)
end

local function AddQuestions(player)
    local look = { Menu = shown.Menu, Player = player, Layer = LAYER }
    attempt("Adding the question", function() shown.Leave = LeaveQuestion.New(look, attempt) end)
    attempt("Adding the name window", function() shown.Naming = SaveNameWindow.New(look, attempt) end)
end

-- Makes the buttons again if any of them changed.
local function Refresh()
    local window = shown and shown.Over:Window()
    if not (window and shown.Menu:Holder()) then return end
    if not isActive() then return GiveBack() end
    if shown.Card then attempt("Refreshing the save card", function() shown.Card:Refresh() end) end
    local looks, words = WhatToShow(window)
    if words == shown.Words then return end
    shown.Words = words
    local clickable = shown.Menu:Fill(looks, {})
    clickable[#clickable + 1] = shown.Card
    clickable[#clickable + 1] = shown.Leave
    clickable[#clickable + 1] = shown.Naming
    OwnButton.Replace(shown.Buttons, clickable)
end

local RefreshSoon = Soon(FRAMES_TO_SETTLE, function() Run("Refreshing the pause menu", Refresh) end)

local function IsOurs(window) return shown ~= nil and shown.Over:Is(window) end

local function SetSeen(isSeen)
    if not shown then return end
    shown.Menu:FadeButtons(isSeen, isSeen and Style.Fade.In or Style.Fade.Out)
    if isSeen then RefreshSoon() end -- the language, how it's lined up or a name may have changed
end

-- For when something else is on the game's window, such as Settings.
local function StepAside(window, isAside)
    if IsOurs(window) then SetSeen(not isAside) end
end

-- As soon as you're back in the game. The game's own window doesn't always say that it's closing.
local function OnStateChanged()
    if not shown or State.IsIn("Pause Menu") then return end
    TakeDown(Style.Fade.Out)
end

local function Show(window)
    if not isActive() or IsOurs(window) then return end
    if shown then GiveBack() end
    Run("Showing the pause menu", function()
        local player, over = window:GetOwningPlayer(), OverGame.New(window)
        shown = { Over = over, Buttons = {},
            Menu = MenuPieces.New(player, RefreshSoon, { Layer = LAYER, Window = over.Path, IsCentred = true }) }
        AddCard(player)
        AddQuestions(player)
        Refresh()
        HideTheirs(window)
        attempt("Moving the saved note", function() MoveNote(window) end)
        OwnButton.Watch(shown.Menu:Holder(), shown.Buttons, player, attempt, GiveBack)
        shown.Menu:FadeButtons(true, Style.Fade.In)
        WhenGone(window, function() -- in case it goes without closing first
            if shown and shown.Over == over then TakeDown(0) end
        end)
    end)
end

-- The game's window says it's opening right before it goes up, and whatever goes up last is on top. So ours waits.
local function OnOpens(window)
    if window.FromMainMenu then return end -- the main menu uses it for Settings
    local path = ByName.PathOf(window)
    ExecuteInGameThreadAfterFrames(1, function()
        attempt("Opening the pause menu", function()
            local now = ByName.OnScreen(path)
            if now then Show(now) end
        end)
    end)
end

-- Settings and Mod Configuration. What was changed there counts as soon as it closes, also with our menus off. The game
-- also says that none is open while its menu is still opening, so this only counts one that was.
local function OnPage(window, isOpen)
    local isAside, path = isOpen:get(), ByName.PathOf(window)
    if not isAside and pageOn == path and not window.FromMainMenu then
        attempt("Reading the settings again", reload)
        if not shown then Show(window) end -- in case our menus were just turned on
    end
    pageOn = isAside and path or nil
    StepAside(window, isAside)
end
local function OnTutorials(window) StepAside(window, true) end
local function OnTutorialsClosed(window) StepAside(window, false) end

-- Another mod adds its button to the game's menu a moment after it opens.
local function OnButtonMade() RefreshSoon() end

function PauseMenu.Start(context)
    attempt, log, isActive, reload = context.Attempt, context.Log, context.Active, context.Reload
    Run = OverGame.Runner("pause menu", GiveBack, attempt, log)
    State.Follow(function() attempt("Closing the pause menu", OnStateChanged) end)
    SaveMenu.AddBehind(SetSeen)
    ExecuteInGameThread(function()
        attempt("Following the pause menu", function()
            Pieces.Class(MENU_CLASS) -- so it's loaded, since it can't be followed until then
            Follow(MENU_CLASS, "Construct", OnOpens, attempt)
            Follow(MENU_CLASS, "SetChildSwitchState", OnPage, attempt)
            Follow(MENU_CLASS, "OpenTutorialReview", OnTutorials, attempt)
            Follow(MENU_CLASS, "OnTutorialReviewClosed", OnTutorialsClosed, attempt)
            Follow(BUTTON_CLASS, "Construct", OnButtonMade, attempt)
        end)
        attempt("Following when the game saves", function() LastSaved.Start(attempt) end)
    end)
end

return PauseMenu

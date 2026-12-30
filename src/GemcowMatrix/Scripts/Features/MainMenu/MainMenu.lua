--[[
    Main Menu
    Shows our own main menu in place of the game's. The game's stays loaded but can't be seen, because the game still
    talks to it, and it comes back if ours ever fails or gets turned off.

    The game's menu is only asked for its translated words, its logo, and which buttons are hidden, such as Continue
    when there are no saves. If it doesn't have one of those anymore, ours has its own. MenuList has the buttons that
    other mods add, such as Gemcow Setting.
]]

local BehindSettings = require("Features.MainMenu.BehindSettings")
local ContinueCard = require("Features.MainMenu.ContinueCard")
local Curtain = require("Framework.Curtain")
local Fade = require("Framework.Fade")
local Follow = require("Framework.Follow")
local MenuActions = require("Features.MainMenu.MenuActions")
local MenuList = require("Features.MainMenu.MenuList")
local MenuPieces = require("Features.MainMenu.MenuPieces")
local NewGameWindow = require("Features.MainMenu.NewGameWindow")
local Opening = require("Features.MainMenu.Opening")
local OverGame = require("Framework.OverGame")
local OwnButton = require("Framework.OwnButton")
local PatchNotes = require("Features.MainMenu.PatchNotes")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local SaveMenu = require("Features.SaveSystem.SaveMenu")
local SettingButton = require("Features.MainMenu.SettingButton")
local Soon = require("Framework.Soon")
local State = require("Framework.State.State")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text
local WhenSharp = require("Framework.WhenSharp")

local MainMenu = {}

local MENU_FOLDER, ICONS = "/Game/AGCMC/MenuAndSetting/", "/Game/AGCMC/UIMisc/Texture/T_Icon_"
local MENU, MENU_CLASS = "WBP_Menu_C", MENU_FOLDER .. "WBP_Menu.WBP_Menu_C"
local BUTTON_CLASS = MENU_FOLDER .. "WBP_MenuButton.WBP_MenuButton_C"
local LOGO = MENU_FOLDER .. "logo_en"
local ESCAPE_LIBRARY = "/Script/GCMC.Default__EscInteractionLibrary"

-- Our buttons. Number is the place, from the bottom up, with room for other mods between them. Game is what the game
-- calls its own one. Ours is a picture from Matrix's Assets folder to use instead of Icon, if it can be loaded.
local BIG = {
    { Number = 60, Name = "Continue", Game = "WBP_MenuButton_Continue", Icon = ICONS .. "IllustrationHandbook" },
    { Number = 50, Name = "LoadGame", Game = "WBP_MenuButton_LoadSave", Icon = ICONS .. "BookCover" },
    { Number = 40, Name = "NewGame", Game = "WBP_MenuButton_NewSave", Icon = ICONS .. "QuillAndInk" },
    { Number = 30, Name = "Settings", Game = "WBP_MenuButton_Setting", Icon = ICONS .. "Cog" },
    { Number = 20, Name = "PatchNotes", Game = "Button_PatchNotes_0", Ours = "Icons/UI_Icon_Newspaper",
        Icon = ICONS .. "Scroll" },
    { Number = 10, Name = "Credits", Game = "WBP_MenuButton_Credits", Icon = ICONS .. "Reputation" },
    { Number = 0, Name = "Quit", Game = "WBP_MenuButton_Quit", Icon = ICONS .. "Exit" },
}
local SMALL = {
    { Name = "Discord", Icon = ICONS .. "Discord" },
    { Name = "QQ", Icon = ICONS .. "QQ", IsLabel = true }, -- only a number to read, like on the game's
}

local FRAMES_TO_SETTLE = 2
local NUMBERS = {} -- by the game's names
for _, info in ipairs(BIG) do NUMBERS[info.Game] = info.Number end

local shown -- our menu, the game's one it's over, the buttons being watched, and what they said when they were made
local attempt, log, isActive
local isStarting = true -- until our menu has opened, or a save has loaded

-- The game's menu, or nil once it's gone.
local function GameMenu() return shown and shown.Over:Window() end

local function TakeDown()
    if not shown then return end
    NewGameWindow.GiveBack()
    shown.Menu:Remove()
    shown.Over:Show()
    shown = nil
end

-- For when ours doesn't work.
local function GiveBack()
    TakeDown() -- first, so it doesn't fade in when the black screen lifts
    Curtain.Lift(Style.Fade.In)
end

local Run -- everything goes through this, and if something doesn't work, the game's own menu comes back

local function SetSeen(isSeen)
    local holder = shown and shown.Menu:Holder()
    if holder then holder:SetVisibility(isSeen and Pieces.ONLY_INSIDE or Pieces.HIDDEN) end
end

local function FadeButtons(isSeen)
    if shown then shown.Menu:FadeButtons(isSeen, isSeen and Style.Fade.In or Style.Fade.Out) end
end

-- The buttons and the title. Gives back whether there's a menu to fade.
local function FadeAll(isSeen)
    if not (shown and shown.Menu:Holder()) then return false end
    FadeButtons(isSeen)
    shown.Menu:FadeLogo(isSeen, isSeen and Style.Fade.In or Style.Fade.Out)
    return true
end

-- What a button's action can do to the menu.
local FOR_ACTIONS = {
    Hide = function() SetSeen(false) end, Show = function() SetSeen(true) end,
    FadeOut = function() FadeButtons(false) end, FadeOutAll = function() FadeAll(false) end,
    FadeIn = function() FadeAll(true) end,
}

local function LookFor(info, menu, player)
    local game = info.Game and MenuList.OnGame(menu, info.Game)
    if game and game:GetVisibility() == Pieces.HIDDEN then return nil end
    local words = game and game.ButtonText:ToString() or ""
    return {
        Name = info.Name,
        Number = info.Number,
        Words = words ~= "" and words or Text("MainMenu." .. info.Name),
        Icon = info.Ours and Picture.Load(menu, info.Ours) or info.Icon,
        OnClick = not info.IsLabel and function()
            Run(info.Name, function() MenuActions[info.Name](player, FOR_ACTIONS) end)
        end or nil,
    }
end

-- One that another mod added. If it's on the game's menu and that didn't work, going back there might. Otherwise it's
-- that mod's own problem, so ours stays.
local function LookForTheirs(info)
    return { Number = info.Number, Words = info.Words, Icon = info.Icon, OnClick = function()
        if info.OnGame then return Run(info.Words, info.Click) end
        attempt(info.Words, info.Click)
    end }
end

-- Everything that should be on it now, and all the words with how they're lined up, to tell if any of it changed.
local function WhatToShow(menu, player)
    local align = isActive().Align
    local big, small, words = {}, {}, { align }
    for _, info in ipairs(BIG) do big[#big + 1] = LookFor(info, menu, player) end
    local theirs = MenuList.Buttons(menu, NUMBERS)
    for _, info in ipairs(theirs) do big[#big + 1] = LookForTheirs(info) end
    big[#big + 1] = SettingButton.Look(theirs, menu)
    MenuList.Sort(big)
    for _, info in ipairs(SMALL) do
        local look = LookFor(info, menu, player)
        look.Kind, look.Left = "Corner", true
        small[#small + 1] = look
    end
    for _, look in ipairs(big) do
        look.Left = align == "Left"
        words[#words + 1] = look.Words .. (look.IsOff and " (off)" or "")
    end
    for _, look in ipairs(small) do words[#words + 1] = look.Words end
    return big, small, table.concat(words, "\n")
end

-- The one the game picked for the language, or the English one.
local function SetLogo(menu)
    local worked, picture = pcall(function() return menu.Image_96.Brush.ResourceObject end)
    if not (worked and Pieces.IsReal(picture)) then picture = Pieces.Load(LOGO) end
    shown.Menu:SetLogo(picture)
end

-- Makes the buttons again if any of them changed.
local function Refresh()
    local menu = GameMenu()
    if not menu or not isActive() or shown.IsLeaving or not shown.Menu:Holder() then return end
    local big, small, words = WhatToShow(menu, shown.Player)
    if words == shown.Words then return end
    shown.Words = words
    local clickable = shown.Menu:Fill(big, small)
    if shown.Card then shown.Card:Follow(big) end
    clickable[#clickable + 1] = shown.Card
    OwnButton.Replace(shown.Buttons, clickable)
    SetLogo(menu)
end

-- A moment later, so everything that changed together is only looked at once.
local RefreshSoon = Soon(FRAMES_TO_SETTLE, function() Run("Refreshing the main menu", Refresh) end)

-- The black screen stays up until the scene behind the menu is sharp. The menu fades in as soon as that lifts, whether
-- it was sharp or it took too long. Only the first time gets the whole opening.
local function FadeInWhenReady()
    local mine, isFirst = shown, isStarting
    isStarting = false
    local function FadeIn()
        if shown ~= mine or mine.IsLeaving then return end
        Run("Fading in the main menu", function()
            if isFirst then return Opening.Play(mine.Menu, log) end
            mine.Menu:FadeLogo(true, Style.Fade.Slow)
            mine.Menu:FadeButtons(true, Style.Fade.Slow)
        end)
    end
    -- Without one, wait until the screen can be seen, or the fade would be over before the game's own black is gone.
    if not Curtain.WhenLifted(FadeIn) then return Fade.WhenSmooth(Style.Fade.Beat, FadeIn) end
    attempt("Looking for when the scene is sharp", function()
        WhenSharp(Curtain.IsDown, function(waited, most)
            log(("The scene is sharp after %.2f seconds. At most %d were sharpening."):format(waited, most))
            Curtain.Lift(Style.Fade.Slow)
        end)
    end)
end

-- IsOpening is when the whole screen is, and not only ours.
local function Show(menu, isOpening)
    if not isActive() or shown and shown.Over:Is(menu) and shown.Menu:Holder() then return end
    TakeDown()
    Run("Showing the main menu", function()
        local player = menu:GetOwningPlayer()
        if isOpening then attempt("Putting up the black screen", function() Curtain.Down(player, log) end) end
        shown = { Over = OverGame.New(menu), Player = player, Buttons = {},
            Menu = MenuPieces.New(player, RefreshSoon) }
        attempt("Adding Continue's card", function() shown.Card = ContinueCard.New(shown.Menu, attempt, log) end)
        Refresh()
        shown.Over:Hide(menu)
        -- Escape asks if you want to quit, and that's only for the button. Windows on top of the menu keep their own.
        attempt("Turning off Escape", function()
            StaticFindObject(ESCAPE_LIBRARY):UnregisterEscWindow(menu, menu)
        end)
        OwnButton.Watch(shown.Menu:Holder(), shown.Buttons, player, attempt, GiveBack)
        if isOpening then
            FadeInWhenReady()
        else
            shown.Menu:FadeLogo(true, Style.Fade.In)
            shown.Menu:FadeButtons(true, Style.Fade.In)
        end
        log("Showing our main menu.")
    end)
end

-- One that's already open, since the first can open before the mod is ready.
local function ShowOpenOne(isOpening)
    local menu = FindFirstOf(MENU)
    if Pieces.IsReal(menu) and menu:IsInViewport() then Show(menu, isOpening) end
end

-- A save is starting, and the screen fades to black. Nothing can be clicked from here.
local function OnLeaving(menu)
    if not shown or not shown.Over:Is(menu) then return end
    shown.IsLeaving = true
    OwnButton.Replace(shown.Buttons, {})
    shown.Menu:FadeLogo(false, Style.Fade.Slow)
    shown.Menu:FadeButtons(false, Style.Fade.Slow)
end

-- Another mod adds its button to the game's menu a moment after it opens.
local function OnButtonMade(button)
    local menu = GameMenu()
    local settings = menu and MenuList.OnGame(menu, "WBP_MenuButton_Setting")
    local list, mine = settings and settings:GetParent(), button:GetParent()
    if list and Pieces.IsReal(list) and Pieces.IsReal(mine) and list:GetAddress() == mine:GetAddress() then
        RefreshSoon()
    end
end

local function OnMenuOpens(menu) Show(menu, true) end

function MainMenu.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active
    Run = OverGame.Runner("main menu", GiveBack, attempt, log)
    NewGameWindow.Start(context)
    SaveMenu.AddBehind(FadeAll)
    PatchNotes.AddBehind(FadeAll, RefreshSoon)

    local function Connect()
        attempt("Following the main menu", function()
            Pieces.Class(MENU_CLASS) -- so it's loaded, since it can't be followed until then
            Follow(MENU_CLASS, "Construct", OnMenuOpens, attempt)
            Follow(MENU_CLASS, "CustomDestroy", OnLeaving, attempt)
            Follow(MENU_CLASS, "HideWhileNoSaveFile", RefreshSoon, attempt)
            Follow(BUTTON_CLASS, "Construct", OnButtonMade, attempt)
            BehindSettings.Connect(FadeAll, context.Reload, attempt)
        end)
    end

    State.OnArrive(function() isStarting = false end)
    State.Follow(function()
        if State.Place() ~= "Main Menu" then return end
        Connect()
        RefreshSoon() -- the language, or a name in Gemcow Setting, may have changed
    end)
    ExecuteInGameThread(function()
        attempt("Reading other mods' menu buttons", function() MenuList.Read(log) end)
        Connect()
        attempt("Looking for the main menu", function() ShowOpenOne(true) end)
    end)
end

-- Turned on or off, or lined up differently, while it's open.
function MainMenu.OnSettingsChanged()
    ExecuteInGameThread(function()
        if not isActive() then return attempt("Going back to the game's menu", TakeDown) end
        if State.Place() ~= "Main Menu" then return end
        attempt("Looking for the main menu", function() ShowOpenOne(false) end)
        RefreshSoon()
    end)
end

return MainMenu

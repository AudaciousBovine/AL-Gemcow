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
local Fade = require("Framework.Fade")
local Follow = require("Framework.Follow")
local MenuActions = require("Features.MainMenu.MenuActions")
local MenuList = require("Features.MainMenu.MenuList")
local MenuPieces = require("Features.MainMenu.MenuPieces")
local NewGameWindow = require("Features.MainMenu.NewGameWindow")
local OwnButton = require("Framework.OwnButton")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local SaveMenu = require("Features.SaveSystem.SaveMenu")
local State = require("Framework.State.State")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text

local MainMenu = {}

local MENU_FOLDER, ICONS = "/Game/AGCMC/MenuAndSetting/", "/Game/AGCMC/UIMisc/Texture/T_Icon_"
local MENU, MENU_CLASS = "WBP_Menu_C", MENU_FOLDER .. "WBP_Menu.WBP_Menu_C"
local BUTTON_CLASS = MENU_FOLDER .. "WBP_MenuButton.WBP_MenuButton_C"
local LOGO = MENU_FOLDER .. "logo_en"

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

local NUMBERS = {} -- by the game's names
for _, info in ipairs(BIG) do NUMBERS[info.Game] = info.Number end

local shown -- our menu, the game's one, the buttons being watched, and what they said when they were made
local attempt, log, isActive

-- The game's menu, by name, or nil once it's gone.
local function GameMenu()
    local menu = shown and StaticFindObject(shown.GameMenu)
    return menu and Pieces.IsReal(menu) and menu or nil
end

local function PathOf(object) return object:GetFullName():match("^%S+%s+(.+)$") end

local function TakeDown()
    if not shown then return end
    NewGameWindow.GiveBack()
    local holder, menu = shown.Menu:Holder(), GameMenu()
    if holder then holder:RemoveFromParent() end
    if menu then
        menu:SetVisibility(shown.Was)
        menu:SetRenderOpacity(1.0)
    end
    shown = nil
end

-- If something doesn't work, the game's own menu comes back, so there's always one you can use.
local function Run(what, fn)
    if not attempt(what, fn) then
        attempt("Going back to the game's menu", TakeDown)
        log("The game's own main menu is back.")
    end
end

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

local function IsHigher(a, b)
    if a.Number ~= b.Number then return a.Number > b.Number end
    return a.Words < b.Words
end

-- Everything that should be on it now, and all the words with how they're lined up, to tell if any of it changed.
local function WhatToShow(menu, player)
    local align = isActive().Align
    local big, small, words = {}, {}, { align }
    for _, info in ipairs(BIG) do big[#big + 1] = LookFor(info, menu, player) end
    local worked, theirs = pcall(MenuList.Buttons, menu, NUMBERS)
    if not worked then log("Other mods' buttons couldn't be read: " .. tostring(theirs)) end
    for _, info in ipairs(worked and theirs or {}) do big[#big + 1] = LookForTheirs(info) end
    table.sort(big, IsHigher)
    for _, info in ipairs(SMALL) do
        local look = LookFor(info, menu, player)
        look.Kind, look.Left = "Corner", true
        small[#small + 1] = look
    end
    for _, look in ipairs(big) do
        look.Left = align == "Left"
        words[#words + 1] = look.Words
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
    for i = 1, math.max(#clickable, #shown.Buttons) do shown.Buttons[i] = clickable[i] end
    SetLogo(menu)
end

local isWaiting = false
-- A moment later, so everything that changed together is only looked at once.
local function RefreshSoon()
    if isWaiting or not shown then return end
    isWaiting = true
    ExecuteInGameThreadAfterFrames(2, function()
        isWaiting = false
        Run("Refreshing the main menu", Refresh)
    end)
end

-- Hidden until the screen can be seen, or the fade would be over before the black is gone.
local function FadeInWhenReady()
    local mine = shown
    Fade.WhenSmooth(Style.Fade.Beat, function(waited)
        if shown ~= mine or mine.IsLeaving then return end
        Run("Fading in the main menu", function()
            mine.Menu:FadeLogo(true, Style.Fade.Slow)
            mine.Menu:FadeButtons(true, Style.Fade.Slow)
        end)
        log(("Fading in the main menu, after waiting %.2f seconds for the screen."):format(waited))
    end)
end

-- IsOpening is when the whole screen is, and not only ours.
local function Show(menu, isOpening)
    if not isActive() or shown and shown.GameMenu == PathOf(menu) and shown.Menu:Holder() then return end
    TakeDown()
    Run("Showing the main menu", function()
        local player = menu:GetOwningPlayer()
        shown = { GameMenu = PathOf(menu), Was = menu:GetVisibility(), Player = player, Buttons = {},
            Menu = MenuPieces.New(player, RefreshSoon) }
        attempt("Adding Continue's card", function() shown.Card = ContinueCard.New(shown.Menu, attempt, log) end)
        Refresh()
        menu:SetVisibility(Pieces.CLICK_THROUGH)
        menu:SetRenderOpacity(0.0)
        OwnButton.Watch(shown.Menu:Holder(), shown.Buttons, player, attempt, TakeDown)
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
    if not shown or shown.GameMenu ~= PathOf(menu) then return end
    shown.IsLeaving = true
    for i = #shown.Buttons, 1, -1 do shown.Buttons[i] = nil end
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
    NewGameWindow.Start(context)
    SaveMenu.AddBehind(FadeAll)

    local function Connect()
        attempt("Following the main menu", function()
            Pieces.Class(MENU_CLASS) -- so it's loaded, since it can't be followed until then
            Follow(MENU_CLASS, "Construct", OnMenuOpens, attempt)
            Follow(MENU_CLASS, "CustomDestroy", OnLeaving, attempt)
            Follow(MENU_CLASS, "HideWhileNoSaveFile", RefreshSoon, attempt)
            Follow(BUTTON_CLASS, "Construct", OnButtonMade, attempt)
            BehindSettings.Connect(FadeAll, attempt)
        end)
    end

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

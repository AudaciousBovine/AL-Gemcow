--[[
    Main Menu
    Shows our own main menu in place of the game's. The game's stays loaded but can't be seen, because the game still
    talks to it, and it comes back if ours ever fails or gets turned off.

    The game's menu is only asked for its translated words, its logo, and which buttons are hidden, such as Continue
    when there are no saves. If it doesn't have one of those anymore, ours has its own. Buttons that other mods add to
    the game's menu, such as Gemcow Settings, show up on ours in the same place.
]]

local Follow = require("Framework.Follow")
local MenuActions = require("Features.MainMenu.MenuActions")
local MenuPieces = require("Features.MainMenu.MenuPieces")
local OwnButton = require("Framework.OwnButton")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local MainMenu = {}

local MENU_FOLDER, TEXTURES = "/Game/AGCMC/MenuAndSetting/", "/Game/AGCMC/UIMisc/Texture/"
local MENU, MENU_CLASS = "WBP_Menu_C", MENU_FOLDER .. "WBP_Menu.WBP_Menu_C"
local BUTTON_CLASS = MENU_FOLDER .. "WBP_MenuButton.WBP_MenuButton_C"
local ITS_CLICK = "WBP_GCMCButton_" -- in the name of what a game button runs when it's clicked
local LOGO = MENU_FOLDER .. "logo_en"
local WIPE_IN, WIPE_OUT = 2, 1 -- seconds, the same as the game

-- Our buttons, top to bottom. Game is what the game calls its own one.
local BIG = {
    { Name = "Continue", Game = "WBP_MenuButton_Continue" },
    { Name = "NewGame", Game = "WBP_MenuButton_NewSave" },
    { Name = "LoadGame", Game = "WBP_MenuButton_LoadSave" },
    { Name = "PatchNotes", Game = "Button_PatchNotes_0" },
    { Name = "Settings", Game = "WBP_MenuButton_Setting", Icon = TEXTURES .. "T_Icon_Cog" },
    { Name = "Credits", Game = "WBP_MenuButton_Credits" },
    { Name = "Quit", Game = "WBP_MenuButton_Quit", Icon = TEXTURES .. "T_Icon_Exit" },
}
local SMALL = {
    { Name = "QQ", Icon = TEXTURES .. "T_Icon_QQ", IsLabel = true }, -- only a number to read, like on the game's
    { Name = "Discord", Icon = TEXTURES .. "T_Icon_Discord" },
}

local shown -- our menu, the game's one, the buttons being watched, and what they said when they were made
local attempt, log, isActive

-- The game's menu, by name, or nil once it's gone.
local function GameMenu()
    local menu = shown and StaticFindObject(shown.GameMenu)
    return menu and Pieces.IsReal(menu) and menu or nil
end

local function PathOf(object) return object:GetFullName():match("^%S+%s+(.+)$") end

-- One of the game's buttons, or nil if it isn't there anymore.
local function GameButton(menu, name)
    local worked, button = pcall(function() return menu[name] end)
    return worked and button and Pieces.IsReal(button) and button or nil
end

local function TakeDown()
    if not shown then return end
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

-- Clicks one that another mod added, the same way the game does it.
local function ClickTheirs(path)
    local button, click = StaticFindObject(path), nil
    if not Pieces.IsReal(button) then error("that button is gone", 0) end
    button:GetClass():ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if name:find("^BndEvt") and name:find(ITS_CLICK, 1, true) then click = name end
    end)
    if not click then error("the game's button has no click", 0) end
    button[click](button)
end

local function SetSeen(isSeen)
    local holder = shown and shown.Menu:Holder()
    if holder then holder:SetVisibility(isSeen and Pieces.ONLY_INSIDE or Pieces.HIDDEN) end
end

local function LookFor(info, menu, player)
    local game = info.Game and GameButton(menu, info.Game)
    if game and game:GetVisibility() == Pieces.HIDDEN then return nil end
    local words = game and game.ButtonText:ToString() or ""
    return {
        Words = words ~= "" and words or Text("MainMenu." .. info.Name),
        Icon = info.Icon,
        OnClick = not info.IsLabel and function()
            Run(info.Name, function()
                MenuActions[info.Name](player, function() SetSeen(false) end, function() SetSeen(true) end)
            end)
        end or nil,
    }
end

-- The ones other mods added, by the game's button that they come after.
local function TheirButtons(menu)
    local ours, theirs, after = {}, {}, "WBP_MenuButton_Setting"
    for _, info in ipairs(BIG) do
        local game = GameButton(menu, info.Game)
        if game then ours[game:GetAddress()] = info.Game end
    end
    local settings = GameButton(menu, after)
    local list = settings and settings:GetParent()
    if not (list and Pieces.IsReal(list)) then return theirs end
    for i = 0, list:GetChildrenCount() - 1 do
        local button = list:GetChildAt(i)
        local name = ours[button:GetAddress()]
        if name then
            after = name
        elseif button:GetClass():GetFName():ToString() == "WBP_MenuButton_C"
            and button:GetVisibility() ~= Pieces.HIDDEN then
            local path = PathOf(button)
            local picture = Pieces.IsReal(button.TextureIcon) and button.TextureIcon or nil
            theirs[after] = theirs[after] or {}
            table.insert(theirs[after], { Words = button.ButtonText:ToString(), Icon = picture,
                OnClick = function() Run("Another mod's button", function() ClickTheirs(path) end) end })
        end
    end
    return theirs
end

-- Everything that should be on it now, and one line with all the words, to tell if any of it changed.
local function WhatToShow(menu, player)
    local big, small, words = {}, {}, {}
    local function Add(list, look)
        if not look then return end
        list[#list + 1] = look
        words[#words + 1] = look.Words
    end
    local worked, theirs = pcall(TheirButtons, menu)
    if not worked then
        log("Other mods' buttons couldn't be read: " .. tostring(theirs))
        theirs = {}
    end
    for _, info in ipairs(BIG) do
        Add(big, LookFor(info, menu, player))
        for _, look in ipairs(theirs[info.Game] or {}) do Add(big, look) end
    end
    for _, info in ipairs(SMALL) do
        local look = LookFor(info, menu, player)
        look.Small = true
        Add(small, look)
    end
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
    if not menu or shown.IsLeaving or not shown.Menu:Holder() then return end
    local big, small, words = WhatToShow(menu, shown.Player)
    if words == shown.Words then return end
    shown.Words = words
    local clickable = shown.Menu:Fill(big, small)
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

local function Show(menu, isNew)
    if not isActive() or shown and shown.GameMenu == PathOf(menu) and shown.Menu:Holder() then return end
    TakeDown()
    Run("Showing the main menu", function()
        local player = menu:GetOwningPlayer()
        shown = { GameMenu = PathOf(menu), Was = menu:GetVisibility(), Player = player, Buttons = {},
            Menu = MenuPieces.New(player) }
        Refresh()
        menu:SetVisibility(Pieces.CLICK_THROUGH)
        menu:SetRenderOpacity(0.0)
        OwnButton.Watch(shown.Menu:Holder(), shown.Buttons, player, attempt, TakeDown)
        if isNew then attempt("Wiping the logo in", function() shown.Menu:Wipe(0, 1, WIPE_IN) end) end
        log("Showing our main menu.")
    end)
end

-- One that's already open, since the first can open before the mod is ready.
local function ShowOpenOne()
    local menu = FindFirstOf(MENU)
    if Pieces.IsReal(menu) and menu:IsInViewport() then Show(menu, false) end
end

-- A save is starting, and the screen fades to black. Nothing can be clicked from here.
local function OnLeaving(menu)
    if not shown or shown.GameMenu ~= PathOf(menu) then return end
    shown.IsLeaving = true
    for i = #shown.Buttons, 1, -1 do shown.Buttons[i] = nil end
    shown.Menu:Wipe(1, 0, WIPE_OUT)
end

-- Another mod adds its button to the game's menu a moment after it opens.
local function OnButtonMade(button)
    local menu = GameMenu()
    local settings = menu and GameButton(menu, "WBP_MenuButton_Setting")
    local list, mine = settings and settings:GetParent(), button:GetParent()
    if list and Pieces.IsReal(list) and Pieces.IsReal(mine) and list:GetAddress() == mine:GetAddress() then
        RefreshSoon()
    end
end

local function OnMenuOpens(menu) Show(menu, true) end

function MainMenu.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active

    local function Connect()
        attempt("Following the main menu", function()
            Pieces.Class(MENU_CLASS) -- so it's loaded, since it can't be followed until then
            Follow(MENU_CLASS, "Construct", OnMenuOpens, attempt)
            Follow(MENU_CLASS, "CustomDestroy", OnLeaving, attempt)
            Follow(MENU_CLASS, "HideWhileNoSaveFile", RefreshSoon, attempt)
            Follow(BUTTON_CLASS, "Construct", OnButtonMade, attempt)
        end)
    end

    State.Follow(function()
        if State.Place() ~= "Main Menu" then return end
        Connect()
        RefreshSoon() -- the language, or a name in Gemcow Settings, may have changed
    end)
    ExecuteInGameThread(function()
        Connect()
        attempt("Looking for the main menu", ShowOpenOne)
    end)
end

-- Turned on or off while it's open.
function MainMenu.OnSettingsChanged()
    ExecuteInGameThread(function()
        if not isActive() then return attempt("Going back to the game's menu", TakeDown) end
        if State.Place() == "Main Menu" then attempt("Looking for the main menu", ShowOpenOne) end
    end)
end

return MainMenu

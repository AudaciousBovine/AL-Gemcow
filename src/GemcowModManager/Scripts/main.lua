--[[
    Gemcow Settings - Mod Manager
    TEST 3: clicking "Mod Manager" opens our own page, with one tab and one on/off row.
    Changing the row only writes a line in UE4SS.log for now.

    The page is the game's own Settings page with our tab and row showing instead of the game's.
    The game's are hidden, not removed, so its code still finds everything it expects.
      Pause menu: it already has the Settings page inside it, so ours shares it.
      Main menu:  it has no Settings page of its own, so ours is a separate copy.
]]

local BUTTON_TEXT = "Mod Manager"
local ICON_NAME = "T_Icon_JewelryDesign_GearGem" -- a gear with a cut gem in it
local ICON_FILE = "/Game/AGCMC/UIMisc/Texture/" .. ICON_NAME

-- Each menu, its Settings button, and what the class is called.
local MENUS = {
    { Name = "pause menu", Class = "WBP_PauseMenu_C", Settings = "Button_Setting",
      Path = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C" },
    { Name = "main menu", Class = "WBP_Menu_C", Settings = "WBP_MenuButton_Setting",
      Path = "/Game/AGCMC/MenuAndSetting/WBP_Menu.WBP_Menu_C" },
}
local MENU_BUTTON_PATH = "/Game/AGCMC/MenuAndSetting/WBP_MenuButton.WBP_MenuButton_C"
local CLICK_FUNCTION = "BndEvt__WBP_MenuButton_WBP_GCMCButton_" -- ends in a number that updates can change

local PAGE_PATH = MENUS[1].Path -- the Settings page is part of the pause menu
local HIDDEN = 1 -- hidden, and takes up no room
local VISIBLE = 0
local OPEN_SETTINGS = "BndEvt__WBP_PauseMenu_Button_Setting_K2Node_" -- what pressing Settings runs

local hooked = {}
local openingPage = false -- true while our page is being built, so it doesn't get a button too
local pages = {}          -- what we added to each Settings page, by the page's address
local ourButtons = {} -- each one with its menu, by the menu's address

local function Log(message)
    print("[GemcowModManager] " .. message .. "\n")
end

local function Attempt(what, fn)
    local worked, problem = pcall(fn)
    if not worked then Log(what .. " didn't work: " .. tostring(problem)) end
end

local function IsReal(object)
    return object ~= nil and object:IsValid()
end

-- The game may not have loaded this picture yet, so load it if it's missing.
local function Icon()
    local path = ICON_FILE .. "." .. ICON_NAME
    local icon = StaticFindObject(path)
    if not IsReal(icon) then
        LoadAsset(ICON_FILE)
        icon = StaticFindObject(path)
    end
    return IsReal(icon) and icon or nil
end

-- New things can only go at the end of the list, so move everything after Settings behind ours.
local function MoveUnder(list, settingsButton, count)
    local settingsAddress = settingsButton:GetAddress()
    local after, found = {}, false
    for i = 0, count - 1 do
        local child = list:GetChildAt(i)
        if found then table.insert(after, child) end
        if child:GetAddress() == settingsAddress then found = true end
    end
    for _, child in ipairs(after) do
        local alignment = child.Slot.HorizontalAlignment
        list:AddChild(child)
        child.Slot:SetHorizontalAlignment(alignment) -- adding it again resets this
    end
end

-- Makes another of one of the game's own pieces.
local function MakeAnother(class, controller)
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local piece = library:Create(controller, class, controller)
    if not IsReal(piece) then error("the game didn't make a new " .. class:GetFName():ToString()) end
    return piece
end

local function FindFunction(class, nameStart)
    local found
    class:ForEachFunction(function(fn)
        if fn:GetFName():ToString():sub(1, #nameStart) == nameStart then found = fn end
    end)
    return found
end

-- Runs the callback after any function on that class whose name starts with nameStart.
local function Follow(classPath, nameStart, callback)
    local id = classPath .. nameStart
    if hooked[id] then return end
    local class = StaticFindObject(classPath)
    if not IsReal(class) then return end
    local fn = FindFunction(class, nameStart)
    if not fn then return end
    hooked[id] = true
    RegisterHook(fn:GetFullName():match("^%S+%s+(.+)$"), function(self)
        Attempt("Hearing a click", function() callback(self:get()) end)
    end)
end

local function OnControlChanged(changed)
    local address = changed:GetAddress()
    for _, ours in pairs(pages) do
        if IsReal(ours.Control) and ours.Control:GetAddress() == address then
            Log("Get Up Exits More is now " .. (changed:GetCurrentIndex() == 1 and "on" or "off") .. ".")
        end
    end
end

-- Adds our tab and row to a Settings page. They start hidden.
local function AddOurs(menu, controller)
    local tabs = menu.Button_Setting_GamePlay:GetParent()
    local rows = menu.VerticalBox_Others
    local ours = { Menu = menu, Rows = rows, Games = {}, Showing = false }
    for _, list in ipairs({ tabs, rows }) do
        for i = 0, list:GetChildrenCount() - 1 do table.insert(ours.Games, { Piece = list:GetChildAt(i) }) end
    end
    table.insert(ours.Games, { Piece = menu.Button_Apply })

    ours.Tab = MakeAnother(menu.Button_Setting_GamePlay:GetClass(), controller)
    ours.Tab.ButtonText = FText("Gemcow Polished")
    ours.Tab:SetVisibility(HIDDEN)
    tabs:AddChild(ours.Tab)

    -- This control is only the arrows and the text. Unlike the ones in Settings, it isn't tied to a game setting.
    ours.Control = MakeAnother(menu.DefaultSpinner_QualityPreset:GetClass(), controller)
    local controlPath = ours.Control:GetClass():GetFullName():match("^%S+%s+(.+)$")
    Follow(controlPath, "BndEvt__LeftButton_", OnControlChanged)
    Follow(controlPath, "BndEvt__RightButton_", OnControlChanged)
    ours.Control.Options = menu.Gameplay_QuickMove_Content.Options -- the game's own Disabled and Enabled

    ours.Row = MakeAnother(menu.Gameplay_QuickMove_0:GetClass(), controller)
    ours.Row.Text = FText("Get Up Exits More")
    ours.Row.DetailText = FText("Get Up closes more screens, the same way Escape does.")
    ours.Row.CanResetToDefault = false
    ours.Row.NamedSlot:SetContent(ours.Control)
    ours.Row:SetVisibility(HIDDEN)
    rows:AddChild(ours.Row)
    ours.Control:SelectIndex(1)

    pages[menu:GetAddress()] = ours
    return ours
end

local function ShowOurs(ours)
    if not ours.Showing then
        for _, game in ipairs(ours.Games) do
            game.Was = game.Piece:GetVisibility() -- so it goes back exactly how it was
            game.Piece:SetVisibility(HIDDEN)
        end
        ours.Tab:SetVisibility(VISIBLE)
        ours.Row:SetVisibility(VISIBLE)
        ours.Showing = true
    end
    ours.Menu:SelectSettingField(ours.Tab, ours.Rows)
    Log("Showing our page.")
end

local function ShowGames(ours)
    if not ours.Showing then return end
    ours.Tab:SetVisibility(HIDDEN)
    ours.Row:SetVisibility(HIDDEN)
    for _, game in ipairs(ours.Games) do game.Piece:SetVisibility(game.Was) end
    ours.Showing = false
    ours.Menu:SelectSettingField(ours.Menu.Button_Setting_GamePlay, ours.Menu.VerticalBox_Gameplay)
    Log("Showing the game's settings again.")
end

-- The pause menu: open its own Settings page, then swap ours in.
local function OpenInPauseMenu(menu, controller)
    local ours = pages[menu:GetAddress()]
    if not (ours and IsReal(ours.Tab) and IsReal(ours.Tab:GetParent())) then ours = AddOurs(menu, controller) end
    local press = FindFunction(menu:GetClass(), OPEN_SETTINGS)
    if not press then error("the game's Settings button has changed") end
    menu[press:GetFName():ToString()](menu)
    ShowOurs(ours)
end

-- The main menu: open a separate copy of the Settings page, then swap ours in.
local function OpenOverMainMenu(controller)
    for _, ours in pairs(pages) do
        if IsReal(ours.Menu) and ours.Separate and ours.Menu:IsInViewport() then return end
    end
    local page = MakeAnother(StaticFindObject(PAGE_PATH), controller)
    page.FromMainMenu = true -- opens straight to Settings, the way the main menu does it
    openingPage = true
    local worked, problem = pcall(function() page:AddToViewport(50) end)
    openingPage = false
    if not worked then error(problem) end
    local ours = AddOurs(page, controller)
    ours.Separate = true
    ShowOurs(ours)
end

local function AddButton(menu, info)
    if openingPage then return end
    local address = menu:GetAddress()
    local existing = ourButtons[address]
    if existing and IsReal(existing.Button) and IsReal(existing.Button:GetParent()) then return end

    local settingsButton = menu[info.Settings]
    local list = IsReal(settingsButton) and settingsButton:GetParent()
    if not (list and IsReal(list)) then
        Log("The Settings button wasn't found on the " .. info.Name .. ".")
        return
    end

    -- Make another of the game's own menu buttons, so it looks and feels the same.
    local controller = menu:GetOwningPlayer()
    local button = MakeAnother(settingsButton:GetClass(), controller)

    local count = list:GetChildrenCount()
    button.ButtonText = FText(BUTTON_TEXT) -- set before adding it, because the button reads these as it's drawn
    local found, icon = pcall(Icon)
    if found and icon then button.TextureIcon = icon else Log("The icon wasn't found, so the button has none.") end
    list:AddChild(button)
    ourButtons[address] = { Button = button, Menu = menu, IsPauseMenu = info.Path == PAGE_PATH }
    MoveUnder(list, settingsButton, count)
    Log("Button added to the " .. info.Name .. ".")
end

local function OnClick(clicked)
    local address = clicked:GetAddress()
    for menuAddress, ours in pairs(ourButtons) do
        if not IsReal(ours.Button) then
            ourButtons[menuAddress] = nil
        elseif ours.Button:GetAddress() == address then
            if ours.IsPauseMenu then
                OpenInPauseMenu(ours.Menu, clicked:GetOwningPlayer())
            else
                OpenOverMainMenu(clicked:GetOwningPlayer())
            end
            return
        end
    end
    for menuAddress, ours in pairs(pages) do
        if not (IsReal(ours.Menu) and IsReal(ours.Tab)) then
            pages[menuAddress] = nil
        elseif ours.Tab:GetAddress() == address then
            ShowOurs(ours)
            return
        elseif ours.Menu.Button_Setting:GetAddress() == address then
            ShowGames(ours) -- the game's own Settings button, so give it its page back
            return
        end
    end
end

local function Connect()
    Follow(MENU_BUTTON_PATH, CLICK_FUNCTION, OnClick)
    for _, info in ipairs(MENUS) do
        if not hooked[info.Path] and IsReal(StaticFindObject(info.Path)) then
            hooked[info.Path] = true
            RegisterHook(info.Path .. ":Construct", function(self)
                Attempt("Adding the button", function() AddButton(self:get(), info) end)
            end)
            Log("Watching for the " .. info.Name .. ".")

            -- It may already be open by the time we start watching.
            for _, menu in ipairs(FindAllOf(info.Class) or {}) do
                if menu:IsValid() and menu:IsInViewport() then
                    Attempt("Adding the button", function() AddButton(menu, info) end)
                end
            end
        end
    end
end

-- The menus may not be loaded yet, so try again each time the player takes control.
RegisterHook("/Script/Engine.PlayerController:ClientRestart", function() Attempt("Connecting", Connect) end)
ExecuteInGameThread(function() Attempt("Connecting", Connect) end)
Log("Ready.")

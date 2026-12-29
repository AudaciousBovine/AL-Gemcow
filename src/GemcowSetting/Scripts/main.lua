--[[
    Gemcow Setting - Mod Configuration Menu
    Adds a "Mod Configuration Menu" button to the main menu and the pause menu (MenuButton). It opens a page with a tab
    for every installed mod, and that mod's settings as rows. ModList finds the mods. Changing one changes it in the
    mod's own config.lua (Config does that), and mods see it when they next read their config. "Load Mod" turns a whole
    mod on or off (Loading).

    With Gemcow Matrix, the page is our own settings screen (NewPage). Without it, or with its Gemcow Menus turned off,
    it's the game's Settings page with our tabs and rows on it (OldPage). Either way the game's page has to be open.
      Pause menu: it already has the Settings page inside it, so ours shares it.
      Main menu:  it has no Settings page of its own, so ours is a separate copy.
]]

local MenuButton = require("MenuButton")
local OldPage = require("OldPage")
local Startup = require("Startup")
local Tools = require("Tools")

local hasNewPage, NewPage = pcall(require, "NewPage") -- it can't load without Gemcow Matrix

local Log, Attempt, IsReal = Tools.Log, Tools.Attempt, Tools.IsReal

-- Each menu, its Settings button, and what the class is called.
local MENUS = {
    { Name = "pause menu", Class = "WBP_PauseMenu_C", Settings = "Button_Setting", IsPauseMenu = true,
      Path = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C" },
    { Name = "main menu", Class = "WBP_Menu_C", Settings = "WBP_MenuButton_Setting",
      Path = "/Game/AGCMC/MenuAndSetting/WBP_Menu.WBP_Menu_C" },
}
local MENU_BUTTON_PATH = "/Game/AGCMC/MenuAndSetting/WBP_MenuButton.WBP_MenuButton_C"
local CLICK_FUNCTION = "BndEvt__WBP_MenuButton_WBP_GCMCButton_" -- ends in a number that updates can change

local ANY_CONTROLLER = "/Script/Engine.PlayerController"
local PAGE_PATH = MENUS[1].Path -- the Settings page is part of the pause menu
local OPEN_SETTINGS = "BndEvt__WBP_PauseMenu_Button_Setting_K2Node_" -- what pressing Settings runs

local connected = {} -- the menus we're watching for
local openingPage = false -- true while a separate page is being built, so it doesn't get a button too
local separatePage -- the one over the main menu, by name

local function ShowPage(menu, controller, isSeparate)
    if hasNewPage and NewPage.IsWanted() and NewPage.Show(menu, controller, isSeparate) then return end
    OldPage.Show(menu, controller)
end

-- The pause menu: open its own Settings page, then ours.
local function OpenInPauseMenu(menu, controller)
    local press = Tools.FindFunction(menu:GetClass(), OPEN_SETTINGS)
    if not press then error("the game's Settings button has changed") end
    menu[press:GetFName():ToString()](menu)
    ShowPage(menu, controller, false)
end

-- The main menu: open a separate copy of the Settings page, then ours.
local function OpenOverMainMenu(controller)
    local before = separatePage and StaticFindObject(separatePage)
    if before and IsReal(before) and before:IsInViewport() then return end
    local page = Tools.MakeAnother(StaticFindObject(PAGE_PATH), controller)
    page.FromMainMenu = true -- opens straight to Settings, the way the main menu does it
    openingPage = true
    local worked, problem = pcall(function() page:AddToViewport(50) end)
    openingPage = false
    if not worked then error(problem) end
    separatePage = Tools.PathOf(page)
    ShowPage(page, controller, true)
end

local function OnClick(clicked)
    local menu, isPauseMenu = MenuButton.MenuOf(clicked)
    if not menu then return OldPage.OnClick(clicked) end
    if isPauseMenu then return OpenInPauseMenu(menu, clicked:GetOwningPlayer()) end
    OpenOverMainMenu(clicked:GetOwningPlayer())
end

local function Connect()
    Tools.Follow(MENU_BUTTON_PATH, CLICK_FUNCTION, OnClick)
    for _, info in ipairs(MENUS) do
        if not connected[info.Path] and IsReal(StaticFindObject(info.Path)) then
            connected[info.Path] = true
            RegisterHook(info.Path .. ":Construct", function(self)
                Attempt("Adding the button", function()
                    if not openingPage then MenuButton.Add(self:get(), info) end
                end)
            end)
            Log("Watching for the " .. info.Name .. ".")

            -- It may already be open by the time we start watching.
            for _, menu in ipairs(FindAllOf(info.Class) or {}) do
                if menu:IsValid() and menu:IsInViewport() then
                    Attempt("Adding the button", function() MenuButton.Add(menu, info) end)
                end
            end
        end
    end
end

-- The menus may not be loaded yet, so try again a frame after each new controller. There's one for each save, and one
-- for the main menu. Don't hook the engine's functions for this, since that can crash a mod that listens for keys.
local function Start()
    NotifyOnNewObject(ANY_CONTROLLER, function()
        ExecuteInGameThreadAfterFrames(1, function() Attempt("Connecting", Connect) end)
    end)
    Connect()
end

Startup.Begin("GemcowSetting", Log, Start)

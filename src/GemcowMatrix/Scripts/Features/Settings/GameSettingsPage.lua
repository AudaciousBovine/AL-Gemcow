--[[
    Game Settings Page
    Shows the game's settings on our own settings screen. The game's Settings page is part of its pause menu, and stays
    open behind ours, hidden: its rows say what the settings are (see GameRows), and Escape closes it.

    - GameSettingsPage.Show(window, player, isSeparate, start) puts ours over a Settings page that's open. IsSeparate is
      for the copy over the main menu, which nothing else is on. Start is the tab to begin on.
    - The tabs that aren't ours yet open the game's own page. So does Difficulty.
    - Shares the on/off switch of our main menu, Gemcow Menus.
]]

local Follow = require("Framework.Follow")
local GameRows = require("Features.Settings.GameRows")
local Icons = require("Framework.Icons")
local Localization = require("Framework.Localization")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")
local SettingsScreen = require("Framework.SettingsScreen")
local State = require("Framework.State.State")
local WhenGone = require("Framework.WhenGone")

local GameSettingsPage = {}

local Text = Localization.Text
local FOLDER = "/Game/AGCMC/MenuAndSetting/"
local PAGE_CLASS = FOLDER .. "WBP_PauseMenu.WBP_PauseMenu_C"
local BUTTON_CLASS = FOLDER .. "WBP_MenuButton.WBP_MenuButton_C"
local CLICK = "BndEvt__WBP_MenuButton_WBP_GCMCButton_" -- part of the name of what a click on one of those runs
local LAYER = 2000 -- above everything else, the same as Mod Configuration
local FRAMES_TO_CHANGE = 2 -- for the game to change its own words to another language

-- In the game's order. Button and List are the names of the game's tab and what's on it. One without a List isn't ours
-- yet. Language is the bar in the corner.
local TABS = {
    { Button = "GamePlay", List = "VerticalBox_Gameplay", Icon = "Click_Manual", HasDifficulty = true },
    { Button = "Display", List = "VerticalBox_Display", Ours = "Icons/UI_Icon_Loupe_Open", Icon = "Talent_MonocleHighlight" },
    { Button = "Quality", Icon = "JewelryDesign_FacetEye" },
    { Button = "Audio", List = "VerticalBox_Audio", Icon = "Talent_BuyerForecast" },
    { Button = "Keybinds", Icon = "Key" },
    { Button = "Accessibility_0", Icon = "T_UI_EyeOpen" },
    { Button = "Others", List = "VerticalBox_Others", Icon = "Cube" },
}

local attempt, log, isActive
local open -- the screen that's up, and the game's window behind it, by name

local function PathOf(object) return object:GetFullName():match("^%S+%s+(.+)$") end

local function Window()
    local window = open and StaticFindObject(open.Path)
    return Pieces.IsReal(window) and window or nil
end

-- Its own opacity is left alone, since the game fades it in.
local function ShowWindow(window, isSeparate, isShown)
    local opacity = isShown and 1.0 or 0.0
    if isSeparate then return window.WidgetSwitcher:GetParent():SetRenderOpacity(opacity) end
    window.WidgetSwitcher:SetRenderOpacity(opacity)
    window.Button_Return:SetRenderOpacity(opacity)
end

-- Runs what one of the page's buttons does. Its name has a number in it that updates can change.
local function Press(window, button)
    local start, found = "BndEvt__WBP_PauseMenu_" .. button .. "_K2Node_", nil
    window:GetClass():ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if name:sub(1, #start) == start then found = name end
    end)
    if not found then error("the game's " .. button .. " has changed", 0) end
    window[found](window)
end

-- Showing the game's page again isn't needed when it's fading out over the main menu.
local function Close(isKept)
    local closing, window = open, Window()
    if not closing then return end
    open = nil
    closing.Screen:Close()
    if window and (isKept or not closing.IsSeparate) then ShowWindow(window, closing.IsSeparate, true) end
end

-- Leaves the way the game's own button does: back to the pause menu, or the main menu.
local function Return()
    local window = Window()
    if window then attempt("Going back", function() Press(window, "Button_Return") end) end
    Close()
end

local function OnLeaves(window)
    if open and open.Path == PathOf(window) then Close() end
end

local function OpenTheirs(tab)
    local window = Window()
    if not window then return end
    Press(window, "Button_Setting_" .. tab.Button)
    Close(true)
end

-- The same page again, in the language that was just picked.
local function Reopen()
    local mine = open
    ExecuteInGameThreadAfterFrames(FRAMES_TO_CHANGE, function()
        local window = open == mine and Window()
        if not window then return end
        attempt("Opening the settings again", function()
            GameSettingsPage.Show(window, mine.Player, mine.IsSeparate, mine.Screen:Where())
        end)
    end)
end

local function AddDifficulty(tab, add, owner)
    add(SettingRow.Action(owner, { Name = Text("Settings.Difficulty"), Words = Text("Settings.Open"),
        Explain = Text("Settings.Difficulty.Info"), OnClick = function() OpenTheirs(tab) end }))
end

local function MakeTab(window, tab, rows, player)
    local name = window["Button_Setting_" .. tab.Button].ButtonText:ToString()
    local made = { Name = name, Icon = tab.Ours and Picture.Load(player, tab.Ours) or Icons.Path(tab.Icon) }
    if not tab.List then
        made.OnClick = function() OpenTheirs(tab) end
        return made
    end
    made.Sections = { { Name = name, Fill = function(add, owner)
        local now = Window() or window
        if tab.HasDifficulty and not now.FromMainMenu then AddDifficulty(tab, add, owner) end
        rows:Fill(now[tab.List], add, owner, now.Button_Apply.Text:ToString())
    end } }
    return made
end

function GameSettingsPage.Show(window, player, isSeparate, start)
    local settings = isActive()
    if not settings then return end
    Close()
    local path, tabs, rows = PathOf(window), {}, GameRows.New(log)
    local worked = attempt("Showing the settings", function()
        for _, tab in ipairs(TABS) do
            if window["Button_Setting_" .. tab.Button]:GetVisibility() ~= Pieces.HIDDEN then
                tabs[#tabs + 1] = MakeTab(window, tab, rows, player)
            end
        end
        local screen = SettingsScreen.New(player, { Layer = LAYER, Tabs = tabs, OnReturn = Return,
            ReturnWords = window.Button_Return.Text:ToString(), Window = path, Place = start, OnLanguage = Reopen,
            IsLeft = settings.SystemAlign == "Left" }, attempt)
        open = { Screen = screen, Path = path, IsSeparate = isSeparate, Player = player }
    end)
    if not worked then return end -- the game's page is still there
    Follow(PAGE_CLASS, "Esc_Handle", OnLeaves, attempt)
    Follow(PAGE_CLASS, "CustomDestroy", OnLeaves, attempt)
    WhenGone(window, function() -- in case it goes without closing first
        if open and open.Path == path then Close() end
    end)
    ShowWindow(window, isSeparate, false)
end

-- In a save: the pause menu's own Settings button. Its page is already open by now.
local function OnClicked(button)
    if button:GetFName():ToString() ~= "Button_Setting" then return end
    local window = button:GetOuter():GetOuter() -- the first one is only the list of its pieces
    if window:GetClass():GetFName():ToString() ~= "WBP_PauseMenu_C" then return end
    GameSettingsPage.Show(window, window:GetOwningPlayer(), false)
end

function GameSettingsPage.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active
    local function Connect()
        attempt("Following the Settings button", function()
            Pieces.Class(BUTTON_CLASS) -- so it's loaded, since it can't be followed until then
            Follow(BUTTON_CLASS, CLICK, OnClicked, attempt)
        end)
    end
    State.Follow(function()
        if State.IsIn("Pause Menu") then Connect() end
    end)
    ExecuteInGameThread(Connect)
end

return GameSettingsPage

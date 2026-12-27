--[[
    Game Settings Page
    Shows the game's settings on our own settings screen. The game's Settings page is part of its pause menu, and stays
    open behind ours, hidden: its rows say what the settings are (see GameRows), and Escape closes it.

    - GameSettingsPage.Show(window, player, isSeparate, start) puts ours over a Settings page that's open. IsSeparate is
      for the copy over the main menu, which nothing else is on. Start is the tab to begin on.
    - Difficulty opens the game's own page.
    - Shares the on/off switch of our main menu, Gemcow Menus.
]]

local Follow = require("Framework.Follow")
local GameRows = require("Features.Settings.GameRows")
local GraphicsRows = require("Features.Settings.GraphicsRows")
local KeyRows = require("Features.Settings.KeyRows")
local Icons = require("Framework.Icons")
local Localization = require("Framework.Localization")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")
local SettingsScreen = require("Framework.SettingsScreen")
local State = require("Framework.State.State")
local Style = require("Framework.Style")
local WhenGone = require("Framework.WhenGone")

local GameSettingsPage = {}

local Text = Localization.Text
local FOLDER = "/Game/AGCMC/MenuAndSetting/"
local PAGE_CLASS = FOLDER .. "WBP_PauseMenu.WBP_PauseMenu_C"
local BUTTON_CLASS = FOLDER .. "WBP_MenuButton.WBP_MenuButton_C"
local CLICK = "BndEvt__WBP_MenuButton_WBP_GCMCButton_" -- part of the name of what a click on one of those runs
local LAYER = 2000 -- above everything else, the same as Mod Configuration
local FRAMES_TO_CHANGE = 2 -- for the game to change its own words to another language

local PREVIEW, PREVIEW_HEIGHT = "/Script/GCMC.ComfortVisualPreview", 240
local PREVIEW_BACK = { R = 0.012, G = 0.016, B = 0.02, A = 1.0 }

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

local function OpenTheirs(button)
    local window = Window()
    if not window then return end
    Press(window, "Button_Setting_" .. button)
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

-- There's no save to change it for in the main menu.
local function AddDifficulty(rows, _, add, owner)
    if not rows.IsInSave then return end
    add(SettingRow.Action(owner, { Name = Text("Settings.Difficulty"), Words = Text("Settings.Open"),
        Explain = Text("Settings.Difficulty.Info"), OnClick = function() OpenTheirs("GamePlay") end }))
end

-- The moving picture on Accessibility that shows what its settings look like. It's the game's own piece. The rest of
-- the page is fine without it.
local function AddPreview(_, _, add, owner)
    attempt("Adding the preview", function()
        local layers = Pieces.Plain("Overlay", owner)
        Pieces.Layer(layers, Pieces.Block(owner, PREVIEW_BACK), Pieces.FILL, Pieces.FILL)
        Pieces.Layer(layers, Pieces.Make(PREVIEW, owner:GetOwningPlayer()), Pieces.FILL, Pieces.FILL)
        layers:SetVisibility(Pieces.CLICK_THROUGH)
        add({ Piece = Pieces.InBox(owner, layers, Style.Button.Row.Width, PREVIEW_HEIGHT) })
    end)
end

-- In the game's order. Button and List are the names of the game's tab and what's on it. One with keys has IsKeys.
-- Apply is the name for its button to use what's been picked, and IsLong puts one at the top too. Language is the bar
-- in the corner.
local TABS = {
    { Button = "GamePlay", List = "VerticalBox_Gameplay", Icon = "Click_Manual",
        Specials = { WBP_DifficultySelector_C = AddDifficulty } },
    { Button = "Display", List = "VerticalBox_Display", Ours = "Icons/UI_Icon_Loupe_Open",
        Icon = "Talent_MonocleHighlight", Apply = "Settings.ApplyScreen" },
    { Button = "Quality", List = "VerticalBox_Quality", Icon = "JewelryDesign_FacetEye",
        Apply = "Settings.ApplyGraphics", IsLong = true, Specials = { DefaultSpinner_C = GraphicsRows.AddPreset } },
    { Button = "Audio", List = "VerticalBox_Audio", Icon = "Talent_BuyerForecast" },
    { Button = "Keybinds", List = "VerticalBox_KeyBinds", Icon = "Key", IsKeys = true },
    { Button = "Accessibility_0", List = "VerticalBox_Accessibility_0", Icon = "T_UI_EyeOpen",
        Specials = { SizeBox = AddPreview } },
    { Button = "Others", List = "VerticalBox_Others", Icon = "Cube" },
}

-- For the keys.
local HELPERS = {
    Attempt = function(what, fn) return attempt(what, fn) end,
    Tell = function(words) if open then open.Screen:Explain(words) end end,
}

local function MakeTab(window, tab, rows, player)
    local name = window["Button_Setting_" .. tab.Button].ButtonText:ToString()
    local made = { Name = name, Icon = tab.Ours and Picture.Load(player, tab.Ours) or Icons.Path(tab.Icon) }
    made.Sections = { { Name = name, Fill = function(add, owner)
        local now = Window() or window
        if tab.IsKeys then return KeyRows.Fill(now[tab.List], add, owner, HELPERS) end
        rows:Fill(now[tab.List], add, owner, { Specials = tab.Specials, Name = tab.Apply and Text(tab.Apply),
            Words = now.Button_Apply.Text:ToString(), IsOnTop = tab.IsLong })
    end } }
    return made
end

function GameSettingsPage.Show(window, player, isSeparate, start)
    local settings = isActive()
    if not settings then return end
    Close()
    local path, tabs, rows = PathOf(window), {}, GameRows.New(log)
    rows.IsInSave = not isSeparate
    rows.OnSaved = function() GraphicsRows.Tell(Window()) end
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

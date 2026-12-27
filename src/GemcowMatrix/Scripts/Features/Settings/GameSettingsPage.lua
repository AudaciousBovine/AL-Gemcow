--[[
    Game Settings Page
    Shows the game's settings on our own settings screen. The game's Settings page is part of its pause menu, and stays
    open behind ours, hidden: its rows say what the settings are (see GameRows), and Escape closes it. SettingsTabs is
    where each one goes on ours.

    - GameSettingsPage.Show(window, player, isSeparate, start, section) puts ours over a Settings page that's open.
      IsSeparate is for the copy over the main menu, which nothing else is on. Start and section are the tab and subtab
      to begin on.
    - Shares the on/off switch of our main menu, Gemcow Menus.
]]

local DifficultyPage = require("Features.Difficulty.DifficultyPage")
local Follow = require("Framework.Follow")
local GameRows = require("Features.Settings.GameRows")
local GraphicsRows = require("Features.Settings.GraphicsRows")
local KeyRows = require("Features.Settings.KeyRows")
local Icons = require("Framework.Icons")
local Localization = require("Framework.Localization")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local SettingsScreen = require("Framework.SettingsScreen")
local SettingsTabs = require("Features.Settings.SettingsTabs")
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
local DIFFICULTY_CLASS = "WBP_DifficultySelector_C"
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
local function Close()
    local closing, window = open, Window()
    if not closing then return end
    open = nil
    DifficultyPage.Close()
    closing.Screen:Close()
    if window and not closing.IsSeparate then ShowWindow(window, closing.IsSeparate, true) end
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

-- The same page again, for a new language or how the tabs line up.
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

-- The game's version of the Difficulty page, which is on its first tab.
local function FindDifficulty()
    local window = Window()
    local list = window and window.VerticalBox_Gameplay
    for i = 0, list and list:GetChildrenCount() - 1 or -1 do
        local piece = list:GetChildAt(i)
        if piece:GetClass():GetFName():ToString() == DIFFICULTY_CLASS then return piece end
    end
    return nil
end

local function AddDifficulty(add, owner)
    local window = Window()
    add(DifficultyPage.Make(owner, { Player = window:GetOwningPlayer(), Layer = LAYER, Find = FindDifficulty,
        BackWords = window.Button_Return.Text:ToString() }, attempt))
end

-- The moving picture that shows what the visual aids look like. It's the game's own piece. The rest of the page is fine
-- without it.
local function AddPreview(add, owner)
    attempt("Adding the preview", function()
        local layers = Pieces.Plain("Overlay", owner)
        Pieces.Layer(layers, Pieces.Block(owner, PREVIEW_BACK), Pieces.FILL, Pieces.FILL)
        Pieces.Layer(layers, Pieces.Make(PREVIEW, owner:GetOwningPlayer()), Pieces.FILL, Pieces.FILL)
        layers:SetVisibility(Pieces.CLICK_THROUGH)
        add({ Piece = Pieces.InBox(owner, layers, Style.Button.Row.Width, PREVIEW_HEIGHT) })
    end)
end

-- The game's own tabs, by their buttons, and the lists of what's on them. The keys are separate.
local LISTS = {
    { Button = "GamePlay", List = "VerticalBox_Gameplay" }, { Button = "Display", List = "VerticalBox_Display" },
    { Button = "Quality", List = "VerticalBox_Quality" }, { Button = "Audio", List = "VerticalBox_Audio" },
    { Button = "Accessibility_0", List = "VerticalBox_Accessibility_0" },
    { Button = "Others", List = "VerticalBox_Others" },
}
local KEY_LIST = "VerticalBox_KeyBinds"
local SPECIALS = { DefaultSpinner_C = GraphicsRows.AddPreset }
local SYSTEM_ALIGN = "Features.MainMenu.SystemAlign"

-- For the keys.
local function Tell(words)
    if open then open.Screen:Explain(words) end
end
local HELPERS = { Attempt = function(what, fn) return attempt(what, fn) end, Tell = Tell }

local function OnOurs(setting, problem)
    if problem then return Tell(problem) end
    if setting == SYSTEM_ALIGN then Reopen() end
end

local function IsShown(window, button) return window["Button_Setting_" .. button]:GetVisibility() ~= Pieces.HIDDEN end

local function FindRows(window, isSeparate)
    local rows = GameRows.New(log, attempt)
    rows.IsInSave, rows.OnOurs = not isSeparate, OnOurs
    rows.OnSaved = function() GraphicsRows.Tell(Window()) end
    for _, tab in ipairs(LISTS) do
        if IsShown(window, tab.Button) then rows:Find(window[tab.List], SPECIALS) end
    end
    return rows
end

-- What's not on any of the tabs, added after the ones that are here.
local function WithRest(rows, names)
    local used, all = {}, { table.unpack(names) }
    for _, name in ipairs(SettingsTabs.LEFT_OUT) do used[GameRows.KeyOf(name)] = true end
    for _, tab in ipairs(SettingsTabs.LIST) do
        for _, section in ipairs(tab.Sections or {}) do
            for _, name in ipairs(section.Rows) do used[GameRows.KeyOf(name)] = true end
        end
    end
    for _, name in ipairs(rows:Rest(used)) do
        log("Settings: " .. name .. " isn't in SettingsTabs, so it's in Other.")
        all[#all + 1] = name
    end
    return all
end

local function IconOf(entry, player)
    return entry.Ours and Picture.Load(player, entry.Ours) or Icons.Path(entry.Icon)
end

-- Nothing if there's nothing to show on it. There's no save to change the difficulty of in the main menu.
local function MakeSection(window, section, rows, tabName, player)
    local names = section.HasRest and WithRest(rows, section.Rows) or section.Rows
    if section.InSave and not rows.IsInSave then return nil end
    if not section.IsDifficulty and not rows:Has(names) then return nil end
    local words = window.Button_Apply.Text:ToString()
    local icon = section.Icon and IconOf(section, player)
    return { Name = section.Tag and Text(section.Tag) or tabName, Icon = icon,
        Fill = function(add, owner, addBeside)
            if section.IsDifficulty then AddDifficulty(add, owner) end
            if section.HasPreview then AddPreview(add, owner) end
            rows:Fill(names, add, owner, { Name = section.Apply and Text(section.Apply), Words = words },
                addBeside)
        end }
end

local function MakeTab(window, tab, rows, player)
    local name = tab.Tag and Text(tab.Tag) or window["Button_Setting_" .. tab.Button].ButtonText:ToString()
    local made = { Name = name, Icon = IconOf(tab, player) }
    if tab.IsKeys then
        made.Sections = KeyRows.Sections(window[KEY_LIST], HELPERS)
        return made
    end
    made.Sections = {}
    for _, section in ipairs(tab.Sections) do
        made.Sections[#made.Sections + 1] = MakeSection(window, section, rows, name, player)
    end
    return made
end

function GameSettingsPage.Show(window, player, isSeparate, start, section)
    local settings = isActive()
    if not settings then return end
    Close()
    local path, tabs = PathOf(window), {}
    local worked = attempt("Showing the settings", function()
        local rows = FindRows(window, isSeparate)
        for _, tab in ipairs(SettingsTabs.LIST) do
            local made = MakeTab(window, tab, rows, player)
            if #made.Sections > 0 then tabs[#tabs + 1] = made end
        end
        local screen = SettingsScreen.New(player, { Layer = LAYER, Tabs = tabs, OnReturn = Return,
            ReturnWords = window.Button_Return.Text:ToString(), Window = path, Place = start, Section = section,
            OnLanguage = Reopen, IsLeft = settings.SystemAlign == "Left" }, attempt)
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

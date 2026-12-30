--[[
    New Page
    The Mod Configuration Menu on Gemcow Matrix's settings screen. This file can't load without that mod. The game's
    Settings page stays open behind it, hidden, since Escape closes that.

    - NewPage.Show(window, controller, isSeparate) puts it over a Settings page that's open. IsSeparate is for the copy
      over the main menu, which nothing else is on. Gives back whether it worked.
    - Each mod's first subtab is about the mod (see InfoPage), and the rest are its settings, with
      its keys last (see KeysPage).
    - NewPage.IsWanted() is whether Gemcow Matrix is on, and its Gemcow Menus setting.
]]

require("KeyRow") -- adds Matrix's folder

local ActionKeys = require("Framework.ActionKeys")
local Cap = require("Framework.Cap")
local Changing = require("Changing")
local Config = require("Config")
local Icons = require("Framework.Icons")
local InfoPage = require("InfoPage")
local KeysPage = require("KeysPage")
local Loading = require("Loading")
local Localization = require("Localization")
local ModList = require("ModList")
local Picture = require("Framework.Picture")
local OwnKeyPair = require("Framework.OwnKeyPair")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")
local SettingsScreen = require("Framework.SettingsScreen")
local Tools = require("Tools")
local WhenGone = require("Framework.WhenGone")

local NewPage = {}

local Say = Localization.Text
local PAGE_CLASS = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C"
local RETURN = "Button_Return_K2Node_" -- part of the name of what the game's Return runs
local MODS_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][^/\\]+[/\\][^/\\]+[/\\][^/\\]+$")
local LAYER = 2000 -- above everything else
local INFO_ICON, SETTINGS_ICON = "JewelryDesign_GearGem", "Cog" -- for a mod that doesn't have its own
local KEYS_ICON = "Key"
local UNBOUND = "NONE"
local FRAMES_TO_CHANGE = 2
local MATRIX = "GemcowMatrix"
local IS_MATRIX_ON = Loading.IsOn(MODS_FOLDER, MATRIX) -- once, since turning it off needs a restart

local open -- the screen that's up, and the game's window behind it, by name

local function FindWindow(path)
    local window = StaticFindObject(path)
    return Tools.IsReal(window) and window or nil
end

-- Its own opacity is left alone, since the game fades it in.
local function ShowWindow(window, isSeparate, isShown)
    local opacity = isShown and 1.0 or 0.0
    if isSeparate then return window.WidgetSwitcher:GetParent():SetRenderOpacity(opacity) end
    window.WidgetSwitcher:SetRenderOpacity(opacity)
    window.Button_Return:SetRenderOpacity(opacity)
end

local function Close()
    local closing = open
    if not closing then return end
    open = nil
    closing.Screen:Close()
    local window = FindWindow(closing.Path)
    if window and not closing.IsSeparate then ShowWindow(window, false, true) end
end

-- Leaves the way the game's own button does: back to the pause menu, or the main menu.
local function Return()
    local window = open and FindWindow(open.Path)
    if window then
        local press = Tools.FindFunction(window:GetClass(), RETURN)
        if press then window[press:GetFName():ToString()](window) end
    end
    Close()
end

local function OnLeaves(window)
    if open and open.Path == Tools.PathOf(window) then Close() end
end

-- One of the game's icons by its name, or one of the mod's own by its file. The same as for a main menu button.
local function FindIcon(mod, icon, owner)
    if not icon then return nil end
    if icon:lower():find("%.png$") then return Picture.From(owner, MODS_FOLDER .. "/" .. mod.Folder .. "/" .. icon) end
    return icon:find("^/") and icon or Icons.Path(icon)
end

local function ShowNotice(screen, mods)
    screen:SetNotice(Changing.NeedsRestart(mods) and Say("Menu.RestartForChanges") or "")
end

-- A mod that's off has a red name.
local function ColourTab(screen, place, setting) screen:MarkTab(place, not setting.Value) end

local function RefreshKeys(page, place)
    local keys = page.Keys[place]
    if not keys then return end
    keys.Page:Refresh()
    page.Screen:EnableSubtab(place, keys.Section, keys.Page:IsOn())
end

-- Kind is "string" for a setting that's a word.
local function MatrixSetting(name, kind)
    return Config.Read(MODS_FOLDER .. "/" .. MATRIX .. "/config.lua", name, kind)
end

local function IsLeft() return MatrixSetting("Features.MainMenu.SystemAlign", "string") == "Left" end

-- The same page again, for when the language or the look has just changed. A moment later, once the game's own words
-- have changed too.
local function Reopen()
    local mine = open
    ExecuteInGameThreadAfterFrames(FRAMES_TO_CHANGE, function()
        local window = open == mine and mine and FindWindow(mine.Path)
        if not window then return end
        Localization.AskAgain()
        local place, section = mine.Screen:Where()
        Tools.Attempt("Opening it again", function()
            NewPage.Show(window, mine.Player, mine.IsSeparate, { Place = place, Section = section })
        end)
    end)
end

-- A key, with a box for its second one if it can have that. Look is what MakeRow has so far.
local function MakeKeyRow(page, mod, setting, look, owner)
    look.Value, look.IsAny = setting.Value:upper(), setting.IsAnyKey
    look.Explain = ((setting.Description or "") .. " " .. Say("Key.Unbind")):gsub("^ ", "")
    look.OnCant = function(key) page.Screen:Explain(Say("Problem.CantUseKey", { key = key })) end
    local second = setting.Second
    if not second then return SettingRow.Keybind(owner, look) end
    look.Value = OwnKeyPair.Both(look.Value, second.Value:upper())
    look.Default = look.Default and OwnKeyPair.Both(look.Default, UNBOUND)
    function look.OnChange(keys, _, place)
        local first, other = OwnKeyPair.Split(keys)
        if place and ActionKeys.IsSame(first, other) then
            page.Screen:Explain(Say("Problem.SameKey", { key = Cap.NameOf(place == 1 and first or other) }))
            return false
        end
        for _, change in ipairs({ { setting, first }, { second, other } }) do
            local part, key = table.unpack(change)
            local saved, problem = true, nil
            if key ~= part.Value:upper() then saved, problem = Changing.Set(mod, part, key) end
            if not saved then
                page.Screen:Explain(problem)
                return false
            end
        end
        return true
    end
    return SettingRow.KeyPair(owner, look)
end

-- The row for one setting. Page has the Mods, their Keys, and the Screen once it's up.
local function MakeRow(page, place, setting, owner)
    local mod = page.Mods[place]
    local look = { Name = setting.Name, Explain = setting.Description, Value = setting.Value,
        Default = setting.Default }
    if setting.Problem then -- show the setting, and say why it can't be changed
        look.Explain = setting.Problem
        return SettingRow.Note(owner, look)
    end
    if setting.Press then
        look.Words, look.OnClick = setting.ButtonText, setting.Press
        return SettingRow.Action(owner, look)
    end
    function look.OnChange(value)
        local saved, words = Changing.Set(mod, setting, value)
        if words then page.Screen:Explain(words) end
        if setting.IsLoadSwitch then
            ColourTab(page.Screen, place, setting)
            ShowNotice(page.Screen, page.Mods)
        end
        RefreshKeys(page, place)
        if mod.Folder == MATRIX and open and IsLeft() ~= open.IsLeft then Reopen() end
        return saved
    end
    if setting.IsKey then return MakeKeyRow(page, mod, setting, look, owner) end
    if setting.IsNumber then
        look.Least, look.Most, look.Step, look.Unit = setting.Least, setting.Most, setting.Step, setting.Unit
        return SettingRow.Number(owner, look)
    end
    if not setting.Choices then return SettingRow.Toggle(owner, look) end
    look.Options = setting.Choices
    return SettingRow.Choice(owner, look)
end

-- What fills one subtab. One setting that goes wrong doesn't take the others with it.
local function Filler(page, place, settings)
    return function(add, owner)
        for i, setting in ipairs(settings) do
            Tools.Attempt("Adding " .. (setting.Header or setting.Name), function()
                add(setting.Header and SettingRow.Heading(owner, setting.Header, i > 1)
                    or MakeRow(page, place, setting, owner))
            end)
        end
    end
end

-- Every mod starts with Mod Info, and ends with Keybinds if it has any keys. Each header with an icon is a subtab in
-- between, and any settings before the first of those get one called Settings.
local function MakeTab(page, place, owner)
    local mod = page.Mods[place]
    local sections, settings, header, addLoad = {}, nil, nil, nil
    local keys, keysHeader = KeysPage.New(mod), nil
    local function AddSection(name, icon, fill, at)
        table.insert(sections, at or #sections + 1, { Name = name, Fill = fill,
            Icon = function() return FindIcon(mod, icon, owner) end }) -- loaded once it's needed
    end
    local function AddSettings(name, icon)
        settings = {}
        AddSection(name, icon, Filler(page, place, settings))
    end
    for _, setting in ipairs(mod.Settings) do
        if setting.Problem then Tools.Log(mod.Folder .. ": " .. setting.Problem) end
        if setting.IsLoadSwitch then
            addLoad = Filler(page, place, { setting })
        elseif setting.Header then -- added once something goes under it, since all it has could be keys
            header, keysHeader = setting, setting
        elseif setting.IsKey then
            if keysHeader then table.insert(keys.Settings, { Header = keysHeader.Header }) end
            keysHeader = nil
            table.insert(keys.Settings, setting)
        else
            if header and header.Icon then
                AddSettings(header.Header, header.Icon)
            else
                if not settings then AddSettings(Say("Info.Settings"), SETTINGS_ICON) end
                if header then table.insert(settings, header) end
            end
            header = nil
            table.insert(settings, setting)
        end
    end
    AddSection(Say("Info.Tab"), mod.Icon or INFO_ICON, InfoPage.Fill(mod, addLoad), 1)
    if #keys.Settings > 0 then
        AddSection(Say("Keys.Tab"), KEYS_ICON, keys:Fill(function(setting, by)
            return MakeRow(page, place, setting, by)
        end))
        sections[#sections].IsOff = not keys:IsOn()
        page.Keys[place] = { Page = keys, Section = #sections }
    end
    if mod.Problem then Tools.Log(mod.Folder .. ": " .. mod.Problem) end
    if mod.Skipped then Tools.Log(mod.Folder .. ": " .. mod.Skipped) end
    return { Name = mod.TabName or mod.Name, Icon = FindIcon(mod, mod.Icon, owner), Sections = sections }
end

local function MarkMods(page)
    for place, mod in ipairs(page.Mods) do
        for _, setting in ipairs(mod.Settings) do
            if setting.IsLoadSwitch then ColourTab(page.Screen, place, setting) end
        end
    end
    ShowNotice(page.Screen, page.Mods)
end

function NewPage.IsWanted()
    if not IS_MATRIX_ON then return false end
    return MatrixSetting("Enabled") ~= false and MatrixSetting("Features.MainMenu.Enabled") ~= false
end

-- Start is the tab and subtab to begin on, if it isn't the first.
function NewPage.Show(window, controller, isSeparate, start)
    Close()
    local page, tabs, path = { Mods = ModList.Read(), Keys = {} }, {}, Tools.PathOf(window)
    local isLeft = IsLeft()
    local worked = Tools.Attempt("Gemcow's look", function()
        for place in ipairs(page.Mods) do tabs[place] = MakeTab(page, place, controller) end
        page.Screen = SettingsScreen.New(controller, { Layer = LAYER, Tabs = tabs, OnReturn = Return,
            ReturnWords = Say("Menu.Return"), Window = path, Place = start and start.Place,
            Section = start and start.Section, OnLanguage = Reopen, IsLeft = isLeft }, Tools.Attempt)
    end)
    if not worked then return false end
    open = { Screen = page.Screen, Path = path, IsSeparate = isSeparate, Player = controller,
        IsLeft = isLeft }
    Tools.Follow(PAGE_CLASS, "Esc_Handle", OnLeaves)
    Tools.Follow(PAGE_CLASS, "CustomDestroy", OnLeaves)
    WhenGone(window, function() -- in case it goes without closing first
        if open and open.Path == path then Close() end
    end)
    ShowWindow(window, isSeparate, false)
    Tools.Attempt("Marking the mods that are off", function() MarkMods(page) end)
    Tools.Log("Listed " .. #tabs .. " mods.")
    return true
end

return NewPage

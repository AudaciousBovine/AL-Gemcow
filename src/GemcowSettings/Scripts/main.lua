--[[
    Gemcow Settings - Mod Configuration Menu
    Adds a "Mod Configuration Menu" button to the main menu and the pause menu. It opens a page with a tab
    for every installed mod, and that mod's settings as rows. ModList.lua finds the mods.
    Flipping a switch changes that setting in the mod's own config.lua (Config.lua does that).
    Picking a key does too (KeyRow.lua makes those).
    Mods see it when they next read their config. "Load Mod" turns a whole mod on or off (Loading.lua).

    The page is the game's own Settings page with our tabs and rows showing instead of the game's.
    The game's are hidden, not removed, so its code still finds everything it expects.
      Pause menu: it already has the Settings page inside it, so ours shares it.
      Main menu:  it has no Settings page of its own, so ours is a separate copy.
]]

local KeyRow = require("KeyRow")
local Localization = require("Localization")
local ModList = require("ModList")

local Say = Localization.Text
local ICON_FILE = "/Game/AGCMC/UIMisc/Texture/T_Icon_JewelryDesign_GearGem" -- a gear with a cut gem in it
local OWN_ICON = "/Assets/Icons/UI_Icon_MCM.png" -- ours, as big as the game's cog. It needs Gemcow Matrix to load it.
local MOD_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]")
local hasPictures, Picture = pcall(require, "Framework.Picture") -- KeyRow has added Matrix's folder by now

-- Each menu, its Settings button, and what the class is called.
local MENUS = {
    { Name = "pause menu", Class = "WBP_PauseMenu_C", Settings = "Button_Setting",
      Path = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C" },
    { Name = "main menu", Class = "WBP_Menu_C", Settings = "WBP_MenuButton_Setting",
      Path = "/Game/AGCMC/MenuAndSetting/WBP_Menu.WBP_Menu_C" },
}
local MENU_BUTTON_PATH = "/Game/AGCMC/MenuAndSetting/WBP_MenuButton.WBP_MenuButton_C"
local CLICK_FUNCTION = "BndEvt__WBP_MenuButton_WBP_GCMCButton_" -- ends in a number that updates can change

local HEADER_PATH = "/Game/AGCMC/MenuAndSetting/WBP_SettingSubTitle.WBP_SettingSubTitle_C" -- the game's own headings
local TEXT_STYLES = "/Game/AGCMC/UIMisc/TextStyles/"
local TITLE_STYLE, SUBTITLE_STYLE = TEXT_STYLES .. "TS_Text_XL", TEXT_STYLES .. "TS_Text_M"
local TEXT_INDENT = 30 -- lines up with the game's headings

local PAGE_PATH = MENUS[1].Path -- the Settings page is part of the pause menu
local HIDDEN = 1 -- hidden, and takes up no room
local VISIBLE = 0
local CLICK_THROUGH = 3 -- visible, but clicks go to whatever is behind it
local GREEN = { R = 0.27, G = 0.46, B = 0.17, A = 1.0 } -- a soft green, to go with the game's own warning red
local OPEN_SETTINGS = "BndEvt__WBP_PauseMenu_Button_Setting_K2Node_" -- what pressing Settings runs

local hooked = {}
local openingPage = false -- true while our page is being built, so it doesn't get a button too
local pages = {}          -- what we added to each Settings page, by the page's address
local ourButtons = {}     -- each one with its menu, by the menu's address

local function Log(message)
    print("[GemcowSettings] " .. message .. "\n")
end

local function Attempt(what, fn)
    local worked, problem = pcall(fn)
    if not worked then Log(what .. " didn't work: " .. tostring(problem)) end
end

local function IsReal(object)
    return object ~= nil and object:IsValid()
end

-- The game may not have loaded this yet, so load it if it's missing.
local function Load(file)
    local path = file .. "." .. file:match("[^/]+$")
    local object = StaticFindObject(path)
    if not IsReal(object) then
        LoadAsset(file)
        object = StaticFindObject(path)
    end
    return IsReal(object) and object or nil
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

local function FindFunction(class, partOfName)
    local found, exact
    class:ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if name == partOfName then exact = fn end
        if name:find(partOfName, 1, true) then found = fn end
    end)
    return exact or found
end

-- Runs the callback after the function on that class with partOfName in its name.
local function Follow(classPath, partOfName, callback)
    local id = classPath .. partOfName
    if hooked[id] then return end
    local class = StaticFindObject(classPath)
    if not IsReal(class) then return end
    local fn = FindFunction(class, partOfName)
    if not fn then return end
    hooked[id] = true
    RegisterHook(fn:GetFullName():match("^%S+%s+(.+)$"), function(self)
        Attempt("Hearing a click", function() callback(self:get()) end)
    end)
end

-- The bar along the bottom. The game puts its own tip there whenever the mouse leaves a row.
local function SetInfo(menu, text)
    menu.Text_SettingExplain.Text = FText(text)
    menu.Text_SettingExplain:Refresh()
end

local function Describe(mod)
    local name = mod.Subtitle and Say("About.Name", { name = mod.Name, subtitle = mod.Subtitle }) or mod.Name
    local tag = mod.Version and mod.Author and "About.Both" or mod.Version and "About.Version"
        or mod.Author and "About.Author"
    if not tag then return name end
    return Say(tag, { name = name, version = mod.Version, author = mod.Author })
end

local function OnRowLeft(row)
    local address = row:GetAddress()
    for _, ours in pairs(pages) do
        if ours.Showing and ours.RowAddresses[address] and IsReal(ours.Menu) then
            SetInfo(ours.Menu, Describe(ours.Picked.Mod))
            return
        end
    end
end

-- The game's texts have their own warning red, so that's used for off.
local function SetWarning(text, isWarning)
    text:SetColorAsWarning(isWarning)
end

-- A mod that's off has a red tab. Its Load Mod row is red or green.
local function ColourMod(entry, setting)
    SetWarning(entry.Tab.WBP_GCMCText, not setting.Value)
    local name, value = entry.LoadRow.Text_Name, entry.LoadControl.TextBlock_0
    name.SlateColorOverride = { SpecifiedColor = GREEN, ColorUseRule = 0 }
    name.OverrideColor = setting.Value
    SetWarning(name, not setting.Value)
    name:Refresh()
    value:SetColorAndOpacity(name.TextBlock.ColorAndOpacity)
end

local function NeedsRestart(ours)
    for _, entry in ipairs(ours.Entries) do
        for _, setting in ipairs(entry.Mod.Settings) do
            if setting.IsLoadSwitch and setting.Value ~= setting.AtStart then return true end
        end
    end
    return false
end

-- Shows each mod's tab, and the rows of the one that's picked.
local function Refresh(ours)
    ours.TabList:SetVisibility(ours.Showing and VISIBLE or HIDDEN)
    if ours.Notice then
        ours.Notice:SetVisibility(ours.Showing and NeedsRestart(ours) and CLICK_THROUGH or HIDDEN)
    end
    for _, entry in ipairs(ours.Entries) do
        entry.Tab:SetVisibility(ours.Showing and VISIBLE or HIDDEN)
        for _, row in ipairs(entry.Rows) do
            row:SetVisibility(ours.Showing and entry == ours.Picked and VISIBLE or HIDDEN)
        end
    end
end

local function ButtonName()
    return FText(Say(ModList.OwnSetting("ShortName") and "Menu.Button.Short" or "Menu.Button"))
end

-- Renames the buttons that are already on a menu, so a change to Short Name shows right away.
local function RenameButtons()
    for _, ours in pairs(ourButtons) do
        if IsReal(ours.Button) then
            ours.Button.ButtonText = ButtonName()
            ours.Button.WBP_GCMCText.Text = ButtonName()
            ours.Button.WBP_GCMCText:Refresh()
        end
    end
end

-- Where a setting's value is in its control's list, counting from 0. On/off ones are off, then on.
local function PlaceOf(setting)
    for i, choice in ipairs(setting.Choices or {}) do
        if choice.Value == setting.Value then return i - 1 end
    end
    return setting.Value == true and 1 or 0
end

local function OnControlChanged(changed)
    local address = changed:GetAddress()
    for _, ours in pairs(pages) do
        local found = ours.Controls[address]
        if found and IsReal(found.Control) then
            local mod, setting = found.Mod, found.Setting
            local place = changed:GetCurrentIndex()
            local value = place == 1
            if setting.Choices then
                local choice = setting.Choices[place + 1]
                if not choice then return end
                value = choice.Value
            end
            if setting.Value == value then return end -- already at the end of the list
            local saved, problem = setting.Save(value)
            if not saved then
                Log(mod.Name .. ": " .. problem)
                changed:SelectIndex(PlaceOf(setting)) -- put the switch back
                SetInfo(ours.Menu, problem)
                return
            end
            setting.Value = value
            local shown = setting.Choices and setting.Choices[place + 1].Name or value and "on" or "off"
            Log(mod.Name .. ": " .. setting.Name .. " is now " .. shown .. ".")
            if mod.IsManager then Attempt("Renaming the button", RenameButtons) end
            if setting.IsLoadSwitch then
                SetInfo(ours.Menu, Say(value == setting.AtStart and "Menu.RestartNotNeeded" or "Menu.RestartNeeded"))
                Attempt("Colouring a mod", function() ColourMod(found.Entry, setting) end)
            end
            Refresh(ours)
            return
        end
    end
end

-- A row with a name, and a description that shows along the bottom.
local function MakeRow(ours, controller, name, description, control)
    local menu = ours.Menu
    local row = MakeAnother(menu.Gameplay_QuickMove_0:GetClass(), controller)
    local path = row:GetClass():GetFullName():match("^%S+%s+(.+)$")
    Follow(path, "BndEvt__WBP_SettingBar_Button_Background_", OnRowLeft)
    Follow(path, "OnMouseLeave", OnRowLeft)
    row.Text = FText(name)
    row.DetailText = FText(description)
    row.CanResetToDefault = false
    if control then row.NamedSlot:SetContent(control) end
    row:SetVisibility(HIDDEN)
    menu.VerticalBox_Others:AddChild(row)
    ours.RowAddresses[row:GetAddress()] = true
    return row
end

-- The game takes a row's name from its own list of keys if there's a key box in it, so ours came out blank.
local function KeepName(ours, row, name, description)
    ours.KeyNames[row:GetAddress()] = function()
        row.Text, row.DetailText = FText(name), FText(description)
        row.Text_Name.Text = FText(name)
        row.Text_Name:Refresh()
    end
    ours.KeyNames[row:GetAddress()]()
end

local function OnRowDrawn(row)
    local address = row:GetAddress()
    for _, ours in pairs(pages) do
        if IsReal(ours.Menu) and ours.KeyNames[address] then return ours.KeyNames[address]() end
    end
end

-- This control is only the arrows and the text. Unlike the ones in Settings, it isn't tied to a game setting.
local function MakeSwitch(menu, controller, choices)
    local control = MakeAnother(menu.DefaultSpinner_QualityPreset:GetClass(), controller)
    local path = control:GetClass():GetFullName():match("^%S+%s+(.+)$")
    Follow(path, "BndEvt__LeftButton_", OnControlChanged)
    Follow(path, "BndEvt__RightButton_", OnControlChanged)
    if choices then
        local options = {}
        for i, choice in ipairs(choices) do options[i] = { Label = FText(choice.Name), Value = choice.Value } end
        control.Options = options
    else
        control.Options = menu.Gameplay_QuickMove_Content.Options -- the game's own Disabled and Enabled
    end
    return control
end

-- For picking a key.
local function MakeKeyBox(ours, controller, mod, setting)
    local box = MakeAnother(KeyRow.Class(ours.Menu), controller)
    KeyRow.Connect(box, setting.Value, Follow, function(key)
        local saved, problem = setting.Save(key)
        if saved then
            setting.Value = key
        else
            SetInfo(ours.Menu, problem)
        end
        Log(mod.Name .. ": " .. (saved and setting.Name .. " is now " .. key .. "." or problem))
        return saved
    end, function(name) SetInfo(ours.Menu, Say("Problem.CantUseKey", { key = name })) end, setting.IsAnyKey)
    return box, KeyRow.Dress(box, controller, ours.Menu)
end

local function OnPressed(button)
    local address = button:GetAddress()
    for _, ours in pairs(pages) do
        local press = ours.Showing and ours.Presses[address]
        if press then
            press()
            return
        end
    end
end

-- The same kind of button as Reset and Return, sized to fit where a switch would go.
local function MakePressButton(ours, controller, text, press)
    local menu = ours.Menu
    local button = MakeAnother(menu.Button_Apply:GetClass(), controller)
    Follow(button:GetClass():GetFullName():match("^%S+%s+(.+)$"), "OnButtonClickedEvent", OnPressed)
    button.Text = FText(text)
    button.EnableIcon, button.TextWithButton = false, false
    button.OverrideTextStyle, button.TextStyle = true, menu.Button_Apply.TextStyle
    local box = StaticConstructObject(StaticFindObject("/Script/UMG.SizeBox"), menu.WidgetTree)
    if not IsReal(box) then error("the engine didn't make a box for the button") end
    box:SetWidthOverride(220.0)
    box:SetHeightOverride(40.0)
    box:SetContent(button)
    ours.Presses[button:GetAddress()] = press
    return box
end

-- Names too long for their tab scroll sideways, in the same box the game uses for jewellery names in lists.
local function LetNameScroll(tab)
    local name = tab.WBP_GCMCText
    local line = name:GetParent()
    local box = StaticConstructObject(StaticFindObject("/Script/GCMC.MarqueeScrollBox"), tab.WidgetTree)
    if not IsReal(box) then error("the game didn't make a scrolling name box") end
    box.ScrollSpeed, box.StartWaitTime, box.EndWaitTime = 25.0, 1.2, 1.2 -- the same as the game's lists
    box.bEnableEdgeFade = false
    box:SetVisibility(CLICK_THROUGH)
    line:AddChild(box)
    box.Slot:SetSize({ Value = 1.0, SizeRule = 1 })
    box.Slot:SetVerticalAlignment(2) -- centred
    line.Slot:SetPadding({ Left = 12.0, Top = 0.0, Right = 12.0, Bottom = 0.0 })
    box:SetContent(name)
end

-- One of the game's own headings, with a line under it.
local function AddHeader(ours, entry, controller, name)
    local header = MakeAnother(StaticFindObject(HEADER_PATH), controller)
    header.Text = FText(name) -- set before adding it, because it reads this as it's drawn
    header:SetVisibility(HIDDEN)
    ours.Menu.VerticalBox_Others:AddChild(header)
    table.insert(entry.Rows, header)
end

-- The mod's name at the top of its page, with its subtitle smaller underneath.
local function AddTitle(ours, entry, controller)
    local mod = entry.Mod
    local function AddLine(words, style, above, opacity)
        local line = MakeAnother(ours.Menu.Text_SettingExplain:GetClass(), controller)
        line.TextStyle = Load(style) or line.TextStyle
        line.Text = FText(words)
        line:SetRenderOpacity(opacity)
        line:SetVisibility(HIDDEN)
        ours.Menu.VerticalBox_Others:AddChild(line)
        line.Slot:SetPadding({ Left = TEXT_INDENT, Top = above, Right = 0, Bottom = 0 })
        table.insert(entry.Rows, line)
    end
    AddLine(mod.Name, TITLE_STYLE, 10, 1.0)
    if mod.Subtitle then AddLine(mod.Subtitle, SUBTITLE_STYLE, 2, 0.7) end
end

local function AddMod(ours, controller, mod)
    local menu = ours.Menu
    local entry = { Mod = mod, Rows = {} }

    entry.Tab = MakeAnother(menu.Button_Setting_GamePlay:GetClass(), controller)
    entry.Tab.ButtonText = FText(mod.TabName or mod.Name)
    entry.Tab:SetVisibility(HIDDEN)
    Attempt("Letting a long name scroll", function() LetNameScroll(entry.Tab) end)
    ours.TabList:AddChild(entry.Tab)

    Attempt("Adding a title", function() AddTitle(ours, entry, controller) end)
    if mod.Skipped then Log(mod.Folder .. ": " .. mod.Skipped) end
    for _, setting in ipairs(mod.Settings) do
        if setting.Header then
            Attempt("Adding a heading", function() AddHeader(ours, entry, controller, setting.Header) end)
        elseif setting.Problem then -- show the setting, and say why it can't be changed
            Log(mod.Folder .. ": " .. setting.Problem)
            table.insert(entry.Rows, MakeRow(ours, controller, setting.Name, setting.Problem))
        elseif setting.Press then
            local button = MakePressButton(ours, controller, setting.ButtonText, setting.Press)
            table.insert(entry.Rows, MakeRow(ours, controller, setting.Name, setting.Description, button))
        elseif setting.IsKey then
            Attempt("Adding a key", function()
                local box, content = MakeKeyBox(ours, controller, mod, setting)
                local description = ((setting.Description or "") .. " " .. Say("Key.Unbind")):gsub("^ ", "")
                local row = MakeRow(ours, controller, setting.Name, description, content)
                table.insert(entry.Rows, row)
                Follow(row:GetClass():GetFullName():match("^%S+%s+(.+)$"), "Construct", OnRowDrawn)
                KeepName(ours, row, setting.Name, description)
                KeyRow.Show(box)
            end)
        else
            local control = MakeSwitch(menu, controller, setting.Choices)
            local row = MakeRow(ours, controller, setting.Name, setting.Description, control)
            table.insert(entry.Rows, row)
            control:SelectIndex(PlaceOf(setting))
            ours.Controls[control:GetAddress()] = { Control = control, Mod = mod, Setting = setting, Entry = entry }
            if setting.IsLoadSwitch then
                entry.LoadRow, entry.LoadControl = row, control
                Attempt("Colouring a mod", function() ColourMod(entry, setting) end)
            end
        end
    end
    if mod.Problem then
        Log(mod.Folder .. ": " .. mod.Problem)
        table.insert(entry.Rows, MakeRow(ours, controller, Say("Menu.CantRead"), mod.Problem))
    end
    if not (mod.IsManager or mod.HasSettings or mod.Problem) then
        table.insert(entry.Rows, MakeRow(ours, controller, Say("Menu.NoSettings"), Say("Menu.NoSettings.Info")))
    end
    table.insert(ours.Entries, entry)
end

-- The game's tab list can't scroll, because it only ever has eight. Ours goes under it, in a box that can.
local function MakeTabList(menu)
    local list = StaticConstructObject(StaticFindObject("/Script/UMG.ScrollBox"), menu.WidgetTree)
    if not IsReal(list) then error("the engine didn't make a scrolling box") end
    list:SetVisibility(HIDDEN)
    menu.Button_Setting_GamePlay:GetParent():GetParent():AddChild(list)
    list.Slot:SetSize({ Value = 1.0, SizeRule = 1 }) -- fill the height it's given, so the rest scrolls
    return list
end

-- "Requires Restart", above the right end of the panel. Shows on every tab until nothing needs one.
local function MakeNotice(menu, controller)
    local notice = MakeAnother(menu.Text_SettingExplain:GetClass(), controller)
    notice.TextStyle = menu.Button_Setting_GamePlay.WBP_GCMCText.TextStyle
    notice.Text = FText(Say("Menu.RequiresRestart"))
    notice:SetVisibility(HIDDEN)
    SetWarning(notice, true)
    menu.CanvasPanel_Settings:AddChild(notice)
    local corner = { X = 0.85, Y = 0.1 } -- the panel's top right corner
    notice.Slot:SetAnchors({ Minimum = corner, Maximum = corner })
    notice.Slot:SetAlignment({ X = 1.0, Y = 1.0 })
    notice.Slot:SetPosition({ X = 0.0, Y = -46.0 }) -- level with Return
    notice.Slot:SetAutoSize(true)
    return notice
end

-- Adds our tabs and rows to a Settings page. They start hidden.
local function AddOurs(menu, controller)
    local tabs = menu.Button_Setting_GamePlay:GetParent()
    local ours = { Menu = menu, Entries = {}, Controls = {}, Presses = {}, RowAddresses = {}, KeyNames = {},
        Games = {}, Showing = false }
    for _, list in ipairs({ tabs, menu.VerticalBox_Others }) do
        for i = 0, list:GetChildrenCount() - 1 do table.insert(ours.Games, { Piece = list:GetChildAt(i) }) end
    end
    table.insert(ours.Games, { Piece = menu.Button_Apply })
    ours.TabList = MakeTabList(menu)
    Attempt("Making the restart notice", function() ours.Notice = MakeNotice(menu, controller) end)

    for _, mod in ipairs(ModList.Read()) do
        AddMod(ours, controller, mod)
    end
    if #ours.Entries == 0 then error("no mods were found, not even this one") end
    ours.Picked = ours.Entries[1]

    -- The game un-highlights the tabs on this list when another is picked, so ours need to be on it.
    local buttons = {}
    menu.SettingsFieldButtons:ForEach(function(_, button) table.insert(buttons, button:get()) end)
    for _, entry in ipairs(ours.Entries) do table.insert(buttons, entry.Tab) end
    menu.SettingsFieldButtons = buttons

    pages[menu:GetAddress()] = ours
    Log("Listed " .. #ours.Entries .. " mods.")
    return ours
end

local function Pick(ours, entry)
    ours.Picked = entry
    Refresh(ours)
    ours.Menu:SelectSettingField(entry.Tab, ours.Menu.VerticalBox_Others)
    SetInfo(ours.Menu, Describe(entry.Mod))
end

local function ShowOurs(ours)
    if not ours.Showing then
        for _, game in ipairs(ours.Games) do
            game.Was = game.Piece:GetVisibility() -- so it goes back exactly how it was
            game.Piece:SetVisibility(HIDDEN)
        end
        ours.GamesInfo = ours.Menu.Text_SettingExplain.Text:ToString()
        ours.Showing = true
    end
    Pick(ours, ours.Picked)
end

local function ShowGames(ours)
    if not ours.Showing then return end
    ours.Showing = false
    Refresh(ours)
    for _, game in ipairs(ours.Games) do game.Piece:SetVisibility(game.Was) end
    ours.Menu:SelectSettingField(ours.Menu.Button_Setting_GamePlay, ours.Menu.VerticalBox_Gameplay)
    SetInfo(ours.Menu, ours.GamesInfo)
end

-- The pause menu: open its own Settings page, then swap ours in.
local function OpenInPauseMenu(menu, controller)
    local ours = pages[menu:GetAddress()]
    local tab = ours and ours.Entries[1].Tab
    if not (IsReal(tab) and IsReal(tab:GetParent())) then ours = AddOurs(menu, controller) end
    local press = FindFunction(menu:GetClass(), OPEN_SETTINGS)
    if not press then error("the game's Settings button has changed") end
    menu[press:GetFName():ToString()](menu)
    ShowOurs(ours)
end

-- The main menu: open a separate copy of the Settings page, then swap ours in.
local function OpenOverMainMenu(controller)
    for _, ours in pairs(pages) do
        if ours.Separate and IsReal(ours.Menu) and ours.Menu:IsInViewport() then return end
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
    button.ButtonText = ButtonName() -- set before adding it, because the button reads these as it's drawn
    local icon = hasPictures and Picture.From(controller, MOD_FOLDER .. OWN_ICON) or Load(ICON_FILE)
    if icon then button.TextureIcon = icon else Log("The icon wasn't found, so the button has none.") end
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
        if not IsReal(ours.Menu) then
            pages[menuAddress] = nil
        elseif ours.Menu.Button_Setting:GetAddress() == address then
            ShowGames(ours) -- the game's own Settings button, so give it its page back
            return
        else
            for _, entry in ipairs(ours.Entries) do
                if IsReal(entry.Tab) and entry.Tab:GetAddress() == address then
                    Pick(ours, entry)
                    return
                end
            end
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

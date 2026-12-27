--[[
    Old Rows
    The rows on the Mod Configuration Menu when it has the game's look (see OldPage). They're the game's own pieces.

    - OldRows.Pages is what we added to each of the game's Settings pages, by the page's address.
    - OldRows.Add(ours, entry, controller) adds a row for each of a mod's settings.
    - OldRows.Refresh(ours) shows each mod's tab, and the rows of the one that's picked.
    - OldRows.SetInfo(menu, text) changes the bar along the bottom.
]]

local Changing = require("Changing")
local Config = require("Config")
local KeyRow = require("KeyRow")
local Localization = require("Localization")
local Tools = require("Tools")

local OldRows = { Pages = {} }

local Say = Localization.Text
local Log, Attempt, IsReal = Tools.Log, Tools.Attempt, Tools.IsReal
local MakeAnother, Follow = Tools.MakeAnother, Tools.Follow
local pages = OldRows.Pages

local HEADER_PATH = "/Game/AGCMC/MenuAndSetting/WBP_SettingSubTitle.WBP_SettingSubTitle_C" -- the game's own headings
local HIDDEN = 1 -- hidden, and takes up no room
local VISIBLE = 0
local CLICK_THROUGH = 3 -- visible, but clicks go to whatever is behind it
local MOST_STEPS = 1000 -- a number with more than this goes up by more at a time, so the page opens quickly
local GREEN = { R = 0.27, G = 0.46, B = 0.17, A = 1.0 } -- a soft green, to go with the game's own warning red

-- The bar along the bottom. The game puts its own tip there whenever the mouse leaves a row.
function OldRows.SetInfo(menu, text)
    menu.Text_SettingExplain.Text = FText(text)
    menu.Text_SettingExplain:Refresh()
end

local function OnRowLeft(row)
    local address = row:GetAddress()
    for _, ours in pairs(pages) do
        if ours.Showing and ours.RowAddresses[address] and IsReal(ours.Menu) then
            OldRows.SetInfo(ours.Menu, Changing.About(ours.Picked.Mod))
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

-- Shows each mod's tab, and the rows of the one that's picked.
function OldRows.Refresh(ours)
    ours.TabList:SetVisibility(ours.Showing and VISIBLE or HIDDEN)
    if ours.Notice then
        ours.Notice:SetVisibility(ours.Showing and Changing.NeedsRestart(ours.Mods) and CLICK_THROUGH or HIDDEN)
    end
    for _, entry in ipairs(ours.Entries) do
        entry.Tab:SetVisibility(ours.Showing and VISIBLE or HIDDEN)
        for _, row in ipairs(entry.Rows) do
            row:SetVisibility(ours.Showing and entry == ours.Picked and VISIBLE or HIDDEN)
        end
    end
end

-- The game's arrows need a list, so this is every step of a number. What it's set to now is always in there too.
local function StepsOf(setting)
    local steps, hasNow = {}, false
    local range = setting.Most - setting.Least
    local size = setting.Step * math.max(1, math.ceil(range / setting.Step / MOST_STEPS))
    local function Add(value)
        table.insert(steps, { Value = value, Name = Config.Written(value) .. (setting.Unit or "") })
    end
    local function AddStep(value)
        value = tonumber(Config.Written(value))
        if not hasNow and setting.Value <= value then
            hasNow = true
            if setting.Value < value then Add(setting.Value) end
        end
        Add(value)
    end
    local last = math.floor(range / size + 0.000001)
    for i = 0, last do AddStep(setting.Least + i * size) end
    if steps[#steps].Value < setting.Most then AddStep(setting.Most) end
    if not hasNow then Add(setting.Value) end
    return steps
end

-- Where a setting's value is in its control's list, counting from 0. On/off ones are off, then on.
local function PlaceOf(setting, choices)
    for i, choice in ipairs(choices or {}) do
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
            if found.Choices then
                local choice = found.Choices[place + 1]
                if not choice then return end
                value = choice.Value
            end
            if setting.Value == value then return end -- already at the end of the list
            local saved, words = Changing.Set(mod, setting, value)
            if words then OldRows.SetInfo(ours.Menu, words) end
            if not saved then return changed:SelectIndex(PlaceOf(setting, found.Choices)) end -- put the switch back
            if setting.IsLoadSwitch then
                Attempt("Colouring a mod", function() ColourMod(found.Entry, setting) end)
            end
            OldRows.Refresh(ours)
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
        for i, choice in ipairs(choices) do -- the game only takes text for these, even for a number
            options[i] = { Label = FText(choice.Name), Value = tostring(choice.Value) }
        end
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
        local saved, problem = Changing.Set(mod, setting, key)
        if not saved then OldRows.SetInfo(ours.Menu, problem) end
        return saved
    end, function(name) OldRows.SetInfo(ours.Menu, Say("Problem.CantUseKey", { key = name })) end, setting.IsAnyKey)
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

-- One of the game's own headings, with a line under it.
local function AddHeader(ours, entry, controller, name)
    local header = MakeAnother(StaticFindObject(HEADER_PATH), controller)
    header.Text = FText(name) -- set before adding it, because it reads this as it's drawn
    header:SetVisibility(HIDDEN)
    ours.Menu.VerticalBox_Others:AddChild(header)
    table.insert(entry.Rows, header)
end

local function AddKeyRow(ours, entry, controller, setting)
    local box, content = MakeKeyBox(ours, controller, entry.Mod, setting)
    local description = ((setting.Description or "") .. " " .. Say("Key.Unbind")):gsub("^ ", "")
    local row = MakeRow(ours, controller, setting.Name, description, content)
    table.insert(entry.Rows, row)
    Follow(row:GetClass():GetFullName():match("^%S+%s+(.+)$"), "Construct", OnRowDrawn)
    KeepName(ours, row, setting.Name, description)
    KeyRow.Show(box)
end

-- On/off, choices and numbers.
local function AddSwitchRow(ours, entry, controller, setting)
    local choices = setting.IsNumber and StepsOf(setting) or setting.Choices
    local control = MakeSwitch(ours.Menu, controller, choices)
    local row = MakeRow(ours, controller, setting.Name, setting.Description, control)
    table.insert(entry.Rows, row)
    control:SelectIndex(PlaceOf(setting, choices))
    ours.Controls[control:GetAddress()] = { Control = control, Choices = choices, Mod = entry.Mod,
        Setting = setting, Entry = entry }
    if setting.IsLoadSwitch then
        entry.LoadRow, entry.LoadControl = row, control
        Attempt("Colouring a mod", function() ColourMod(entry, setting) end)
    end
end

local function AddSetting(ours, entry, controller, setting)
    if setting.Header then return AddHeader(ours, entry, controller, setting.Header) end
    if setting.Problem then -- show the setting, and say why it can't be changed
        Log(entry.Mod.Folder .. ": " .. setting.Problem)
        table.insert(entry.Rows, MakeRow(ours, controller, setting.Name, setting.Problem))
    elseif setting.Press then
        local button = MakePressButton(ours, controller, setting.ButtonText, setting.Press)
        table.insert(entry.Rows, MakeRow(ours, controller, setting.Name, setting.Description, button))
    elseif setting.IsKey then
        AddKeyRow(ours, entry, controller, setting)
    else
        AddSwitchRow(ours, entry, controller, setting)
    end
end

-- One setting that goes wrong doesn't take the others with it.
function OldRows.Add(ours, entry, controller)
    local mod = entry.Mod
    if mod.Skipped then Log(mod.Folder .. ": " .. mod.Skipped) end
    for _, setting in ipairs(mod.Settings) do
        Attempt("Adding " .. (setting.Header or setting.Name), function()
            AddSetting(ours, entry, controller, setting)
        end)
    end
    if mod.Problem then
        Log(mod.Folder .. ": " .. mod.Problem)
        table.insert(entry.Rows, MakeRow(ours, controller, Say("Menu.CantRead"), mod.Problem))
    end
    if not (mod.IsManager or mod.HasSettings or mod.Problem) then
        table.insert(entry.Rows, MakeRow(ours, controller, Say("Menu.NoSettings"), Say("Menu.NoSettings.Info")))
    end
end

return OldRows

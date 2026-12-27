--[[
    Game Rows
    Reads one tab of the game's own Settings page, and makes our rows for what's on it. The names, explanations and
    choices all come from there, so they're already in the right language, and anything new in an update shows up too.

    - GameRows.New(log) is for one time the settings are open.
    - rows:Fill(list, add, owner, look) adds a row for each setting on the game's list, which is the "VerticalBox" of
      one of its tabs. Some settings wait until a button under them is pressed. Look has that button's Name and its
      Words, and IsOnTop to have another one at the top. It can have Specials, for anything that needs its own
      function, by the name of the game's class. Those get the rows, the game's piece, add, owner and the tab's group.
    - A group is what waits for the same button. It has the Items on the tab, and what's Waiting, by name.
    - rows:Now(item) is what a setting shows now, rows:Pick(item, value) changes it, and rows:Refresh() looks at them
      all again, since changing one can change another. rows:Watch(row, now) adds a row of your own to that.
    - rows.OnSaved runs each time something has been changed and saved.
]]

local GameSettings = require("Framework.GameSettings")
local Localization = require("Framework.Localization")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")

local GameRows = {}
GameRows.__index = GameRows

local ROW, HEADING, WORDS = "WBP_SettingBar_C", "WBP_SettingSubTitle_C", "WBP_GCMCText_C"
local STEPS = { { UpTo = 1, Step = 0.01 }, { UpTo = 10, Step = 0.1 }, { UpTo = math.huge, Step = 1 } } -- by its length
local TRUE_WORDS = { ["true"] = true, ["1"] = true }

function GameRows.New(log)
    local worked, defaults = pcall(GameSettings.Defaults)
    if not worked then log("What the settings start as couldn't be read: " .. tostring(defaults)) end
    return setmetatable({ Watched = {}, Log = log, Defaults = worked and defaults or {} }, GameRows)
end

local function KindOf(piece) return piece:GetClass():GetFName():ToString() end

local function IsHidden(piece) return piece:GetVisibility() == Pieces.HIDDEN end

-- The engine's numbers aren't exact.
local function Rounded(number) return tonumber(string.format("%.2f", number)) end

local function AsText(value) return type(value) == "string" and value or value:ToString() end

function GameRows.Options(control)
    local options = {}
    control.Options:ForEach(function(_, option)
        option = option:get()
        options[#options + 1] = { Name = option.Label:ToString(), Value = option.Value:ToString() }
    end)
    return options
end

-- Some settings don't show what they're really set to. The mouse sensitivity is 1 to 1000 on the page, and the screen's
-- size and mode are one setting with two rows. A mask is the part of the game that turns one into the other.
local function MaskOf(control)
    local mask = control.ValueMask
    return Pieces.IsReal(mask) and mask:GetCDO() or nil
end

-- What the game has now, or what's been picked if it's still waiting for the button.
local function Raw(item)
    local raw = item.Group.Waiting[item.Name] or GameSettings.Read(item.Name)
    if raw ~= "" then return raw end
    return item.Last or item.Start -- it's only in the game's file
end

local function AsShown(item, raw)
    if item.Mask then raw = AsText(item.Mask:MaskValue(raw)) end
    if item.Step then
        local steps = ((tonumber(raw) or item.Least) - item.Least) / item.Step
        local value = item.Least + math.floor(steps + 0.5) * item.Step
        return Rounded(math.max(item.Least, math.min(item.Most, value)))
    end
    if item.IsSwitch then return TRUE_WORDS[raw] == true end
    for _, option in ipairs(item.Options) do
        local number = tonumber(raw)
        if option.Value == raw or number and tonumber(option.Value) == number then return option.Value end
    end
    return raw
end

local function AsRaw(item, value)
    if item.IsSwitch then value = value and item.On or item.Off end
    if type(value) == "number" then value = string.format("%.6g", value) end
    return item.Mask and AsText(item.Mask:RecombineValues(value, Raw(item))) or value
end

local function IsSame(one, other)
    return one == other or tonumber(one) ~= nil and tonumber(one) == tonumber(other)
end

function GameRows:Now(item) return AsShown(item, Raw(item)) end

function GameRows:Watch(row, now) self.Watched[#self.Watched + 1] = { Row = row, Now = now } end

function GameRows:Refresh()
    for _, watched in ipairs(self.Watched) do
        local value = watched.Now()
        if value ~= watched.Row.Value then watched.Row:Show(value) end
    end
end

local function EnableButtons(group, isOn)
    for _, button in ipairs(group.Buttons) do button:Enable(isOn) end
end

-- Picking what it already was means there's nothing to wait for.
local function Wait(item, raw)
    local group = item.Group
    group.Waiting[item.Name] = not IsSame(raw, GameSettings.Read(item.Name)) and raw or nil
    EnableButtons(group, next(group.Waiting) ~= nil)
end

function GameRows:Pick(item, value)
    local raw = AsRaw(item, value)
    self.Log("Settings: " .. item.Name .. " is now " .. raw .. (item.Waits and ", once it's applied." or "."))
    if item.Waits then return Wait(item, raw) end
    if value == item.Default then
        GameSettings.Reset(item.Name)
    else
        GameSettings.Set(item.Name, raw)
        item.Last = raw
    end
    if self.OnSaved then self.OnSaved() end
end

function GameRows:Apply(group)
    for name, raw in pairs(group.Waiting) do GameSettings.Set(name, raw) end
    group.Waiting = {}
    EnableButtons(group, false)
    self.Log("Settings: applied.")
    if self.OnSaved then self.OnSaved() end
    self:Refresh()
end

-- Everything about a setting, from its row on the game's page. Nothing if it isn't one we know how to show.
function GameRows:Read(bar, control, group)
    local kind = KindOf(control)
    if not (kind:find("Slider") or kind:find("Spinner")) then return nil end
    local item = { Name = control.CVarName:ToString(), Mask = MaskOf(control), Start = AsText(control.CurrentValue),
        Group = group, Waits = control.bAutoSave == false }
    if kind:find("Slider") then
        item.Least, item.Most = Rounded(control.LeftValue), Rounded(control.RightValue)
        for _, size in ipairs(STEPS) do
            if not item.Step and item.Most - item.Least <= size.UpTo then item.Step = size.Step end
        end
    else
        item.Options = GameRows.Options(control)
        local first, second = item.Options[1], item.Options[2]
        item.IsSwitch = #item.Options == 2 and TRUE_WORDS[first.Value] ~= TRUE_WORDS[second.Value]
        if item.IsSwitch then
            local isFirst = TRUE_WORDS[first.Value]
            item.On, item.Off = (isFirst and first or second).Value, (isFirst and second or first).Value
        end
    end
    local default = bar.CanResetToDefault and self.Defaults[item.Name]
    if default then item.Default = AsShown(item, default) end
    return item
end

function GameRows:AddSetting(bar, item, add, owner)
    local function Now() return self:Now(item) end
    local look = { Name = bar.Text:ToString(), Explain = bar.DetailText:ToString(), Value = Now(),
        Default = item.Default, Options = item.Options, Least = item.Least, Most = item.Most, Step = item.Step,
        OnChange = function(value)
            self:Pick(item, value)
            self:Refresh()
        end }
    local make = item.Step and SettingRow.Number or item.IsSwitch and SettingRow.Toggle or SettingRow.Choice
    local row = make(owner, look)
    add(row)
    self:Watch(row, Now)
end

function GameRows:AddApply(group, add, owner, look)
    local button = SettingRow.Action(owner, { Name = look.Name, Words = look.Words,
        Explain = Localization.Text("Settings.Apply.Info"), OnClick = function() self:Apply(group) end })
    add(button)
    button:Enable(false)
    group.Buttons[#group.Buttons + 1] = button
end

-- A few words between the rows, such as which DirectX is running.
function GameRows:AddWords(piece, add, owner)
    local words = piece.Text:ToString()
    if words == "" then return end
    local row = SettingRow.Text(owner, words)
    add(row)
    self:Watch(row, function() return piece.Text:ToString() end)
end

-- What's on the list, apart from what the game hides. The settings are all read first, so the button can go under the
-- last one that waits for it.
function GameRows:ReadList(list, group, specials)
    local found = {}
    for i = 0, list:GetChildrenCount() - 1 do
        local piece = list:GetChildAt(i)
        if not IsHidden(piece) then
            local kind = KindOf(piece)
            local control = kind == ROW and piece.NamedSlot:GetChildAt(0)
            local entry = { Piece = piece, Kind = kind, Special = specials[control and KindOf(control) or kind] }
            entry.Item = control and not entry.Special and self:Read(piece, control, group)
            found[#found + 1] = entry
            if entry.Item then group.Items[#group.Items + 1] = entry.Item end
            if entry.Item and entry.Item.Waits then found.LastToWait = entry end
        end
    end
    return found
end

function GameRows:Fill(list, add, owner, look)
    local group = { Items = {}, Waiting = {}, Buttons = {} }
    local found = self:ReadList(list, group, look.Specials or {})
    for i, entry in ipairs(found) do
        local piece = entry.Piece
        if look.IsOnTop and #group.Buttons == 0 and entry.Kind ~= HEADING then
            self:AddApply(group, add, owner, look) -- right under the first heading
        end
        if entry.Special then
            entry.Special(self, piece, add, owner, group)
        elseif entry.Item then
            self:AddSetting(piece, entry.Item, add, owner)
        elseif entry.Kind == HEADING then
            add(SettingRow.Heading(owner, piece.Text:ToString(), i > 1))
        elseif entry.Kind == WORDS then
            self:AddWords(piece, add, owner)
        else
            self.Log("Settings: something isn't a kind we can show, a " .. entry.Kind .. ".")
        end
        if entry == found.LastToWait then self:AddApply(group, add, owner, look) end
    end
    self.Log("Settings: listed " .. #group.Items .. ".")
end

return GameRows

--[[
    Game Rows
    Makes our rows for the settings on the game's own Settings page. The names, explanations and choices all come from
    there, so they're already in the right language.

    - GameRows.New(log, attempt) is for one time the settings are open.
    - rows:Find(list, specials) looks through one of the game's tabs, which is a "VerticalBox", for what's on it.
      Specials is for anything that needs its own function, by the name of the game's class. Those get the rows, the
      game's piece, add, owner and the group.
    - rows:Fill(names, add, owner, look) adds a row for each name, as SettingsTabs has them. Some settings wait until a
      button under them is pressed. Look has that button's Name and its Words, and IsOnTop to have another at the top.
    - rows:Has(names) is whether there's anything to show for them, and rows:Rest(used) is the names of what was found
      that isn't in used, which goes by GameRows.KeyOf(name).
    - A group is what waits for the same button. It has the Items on the page, and what's Waiting, by name.
    - rows:Now(item) is what a setting shows now, rows:Pick(item, value) changes it, and rows:Refresh() looks at them
      all again, since changing one can change another. rows:Watch(row, now) adds a row of your own to that.
    - rows.OnSaved runs each time something has been changed and saved, and rows.OnOurs(setting, problem) for our own.
]]

local GameSettings = require("Framework.GameSettings")
local Localization = require("Framework.Localization")
local OurRows = require("Features.Settings.OurRows")
local OurSettings = require("Framework.OurSettings")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")

local GameRows = {}
GameRows.__index = GameRows

local ROW, WORDS = "WBP_SettingBar_C", "WBP_GCMCText_C"
local OURS = "^Features%." -- how the names of our own start
local STEPS = { { UpTo = 1, Step = 0.01 }, { UpTo = 10, Step = 0.1 }, { UpTo = math.huge, Step = 1 } } -- by its length
local TRUE_WORDS = { ["true"] = true, ["1"] = true }

function GameRows.New(log, attempt)
    local worked, defaults = pcall(GameSettings.Defaults)
    if not worked then log("What the settings start as couldn't be read: " .. tostring(defaults)) end
    return setmetatable({ Watched = {}, Found = {}, Order = {}, Log = log, Attempt = attempt,
        Defaults = worked and defaults or {} }, GameRows)
end

-- The game doesn't always write a name with the same capitals, such as r.VSync.
function GameRows.KeyOf(name) return type(name) == "string" and name:lower() or name end

local function KindOf(piece) return piece:GetClass():GetFName():ToString() end

local function IsSetting(kind) return kind:find("Slider") ~= nil or kind:find("Spinner") ~= nil end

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
    if not IsSetting(kind) then return nil end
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

-- What to call one of the game's pieces, and its own function if it has one.
local function NameOf(piece, kind, specials)
    if kind ~= ROW then return piece:GetFName():ToString() end
    local control = piece.NamedSlot:GetChildAt(0)
    local inside = KindOf(control)
    if specials[inside] then return inside, specials[inside] end
    return IsSetting(inside) and control.CVarName:ToString() or inside
end

-- The game has some settings on two of its tabs. The first one is enough, but one tab can have two rows for the same
-- setting. What the game hides is left out.
function GameRows:Find(list, specials)
    local here = {}
    for i = 0, list:GetChildrenCount() - 1 do
        local piece = list:GetChildAt(i)
        local kind = KindOf(piece)
        if (kind == ROW or kind == WORDS) and not IsHidden(piece) then
            local name, special = NameOf(piece, kind, specials)
            local key = GameRows.KeyOf(name)
            if not self.Found[key] then
                here[key], self.Found[key] = true, {}
                self.Order[#self.Order + 1] = name
            end
            if here[key] then table.insert(self.Found[key], { Piece = piece, Kind = kind, Special = special }) end
        end
    end
end

local function IsOurs(name) return type(name) == "string" and name:find(OURS) ~= nil end

function GameRows:Has(names)
    for _, name in ipairs(names) do
        if self.Found[GameRows.KeyOf(name)] or IsOurs(name) and OurSettings.IsReady() then return true end
    end
    return false
end

function GameRows:Rest(used)
    local rest = {}
    for _, name in ipairs(self.Order) do
        if not used[GameRows.KeyOf(name)] then rest[#rest + 1] = name end
    end
    return rest
end

-- The settings are all read first, so the button can go under the last one that waits for it.
function GameRows:ReadAll(names, group)
    local entries = {}
    for _, name in ipairs(names) do
        if type(name) == "table" or IsOurs(name) then
            entries[#entries + 1] = { Heading = name.Heading, Ours = IsOurs(name) and name }
        end
        for _, found in ipairs(self.Found[GameRows.KeyOf(name)] or {}) do
            local entry = { Piece = found.Piece, Kind = found.Kind, Special = found.Special, Name = name }
            if found.Kind == ROW and not found.Special then
                entry.Item = self:Read(found.Piece, found.Piece.NamedSlot:GetChildAt(0), group)
            end
            entries[#entries + 1] = entry
            if entry.Item then group.Items[#group.Items + 1] = entry.Item end
            if entry.Item and entry.Item.Waits then entries.LastToWait = entry end
        end
    end
    return entries
end

function GameRows:AddOurs(setting, add, owner)
    if not OurSettings.IsReady() then return end
    self.Attempt("Adding " .. setting, function()
        add(OurRows.Make(setting, owner, function(problem) self.OnOurs(setting, problem) end))
    end)
end

function GameRows:Fill(names, add, owner, look)
    local group = { Items = {}, Waiting = {}, Buttons = {} }
    local entries = self:ReadAll(names, group)
    if look.IsOnTop and entries.LastToWait then self:AddApply(group, add, owner, look) end
    for i, entry in ipairs(entries) do
        if entry.Heading then
            add(SettingRow.Heading(owner, Localization.Text(entry.Heading), i > 1))
        elseif entry.Ours then
            self:AddOurs(entry.Ours, add, owner)
        elseif entry.Special then
            entry.Special(self, entry.Piece, add, owner, group)
        elseif entry.Item then
            self:AddSetting(entry.Piece, entry.Item, add, owner)
        elseif entry.Kind == WORDS then
            self:AddWords(entry.Piece, add, owner)
        else
            self.Log("Settings: something isn't a kind we can show, a " .. entry.Name .. ".")
        end
        if entry == entries.LastToWait then self:AddApply(group, add, owner, look) end
    end
    self.Log("Settings: listed " .. #group.Items .. ".")
end

return GameRows

--[[
    Game Rows
    Reads one tab of the game's own Settings page, and makes our rows for what's on it. The names, explanations and
    choices all come from there, so they're already in the right language, and anything new in an update shows up too.

    - GameRows.New(log) is for one time the settings are open.
    - rows:Fill(list, add, owner, words) adds a row for each setting on the game's list, which is the "VerticalBox" of
      one of its tabs. Words are for the button for the ones that wait until it's pressed.
    - Changing one can change another, so they're all looked at again after each change.
]]

local GameSettings = require("Framework.GameSettings")
local Localization = require("Framework.Localization")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")

local GameRows = {}
GameRows.__index = GameRows

local ROW, HEADING = "WBP_SettingBar_C", "WBP_SettingSubTitle_C"
local FINE, WHOLE = 0.01, 1 -- a slider's step, for one that's up to 1 long, and for a longer one
local TRUE_WORDS = { ["true"] = true, ["1"] = true }

function GameRows.New(log)
    local worked, defaults = pcall(GameSettings.Defaults)
    if not worked then log("What the settings start as couldn't be read: " .. tostring(defaults)) end
    return setmetatable({ Made = {}, Waiting = {}, Log = log, Defaults = worked and defaults or {} }, GameRows)
end

local function KindOf(piece) return piece:GetClass():GetFName():ToString() end

local function IsHidden(piece) return piece:GetVisibility() == Pieces.HIDDEN end

-- The engine's numbers aren't exact.
local function Rounded(number) return tonumber(string.format("%.2f", number)) end

local function AsText(value) return type(value) == "string" and value or value:ToString() end

local function ReadOptions(control)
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
function GameRows:Raw(item)
    local raw = self.Waiting[item.Name] or GameSettings.Read(item.Name)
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

local function AsRaw(self, item, value)
    if item.IsSwitch then value = value and item.On or item.Off end
    if type(value) == "number" then value = string.format("%.6g", value) end
    return item.Mask and AsText(item.Mask:RecombineValues(value, self:Raw(item))) or value
end

function GameRows:Refresh()
    for _, made in ipairs(self.Made) do
        local value = AsShown(made.Item, self:Raw(made.Item))
        if value ~= made.Row.Value then made.Row:Show(value) end
    end
end

function GameRows:Change(item, value)
    local raw = AsRaw(self, item, value)
    if item.Waits then
        self.Waiting[item.Name] = raw
        self.Button:Enable(true)
    elseif value == item.Default then
        GameSettings.Reset(item.Name)
    else
        GameSettings.Set(item.Name, raw)
        item.Last = raw
    end
    self.Log("Settings: " .. item.Name .. " is now " .. raw .. (item.Waits and ", once it's applied." or "."))
    self:Refresh()
end

function GameRows:Apply()
    for name, raw in pairs(self.Waiting) do GameSettings.Set(name, raw) end
    self.Waiting = {}
    self.Button:Enable(false)
    self.Log("Settings: applied.")
    self:Refresh()
end

-- Everything about a setting, from its row on the game's page. Nothing if it isn't one we know how to show.
function GameRows:Read(bar)
    local control = bar.NamedSlot:GetChildAt(0)
    if not Pieces.IsReal(control) then return nil end
    local kind = KindOf(control)
    local item = { Name = control.CVarName:ToString(), Mask = MaskOf(control), Start = AsText(control.CurrentValue) }
    if kind:find("Slider") then
        item.Least, item.Most = Rounded(control.LeftValue), Rounded(control.RightValue)
        item.Step = item.Most - item.Least <= 1 and FINE or WHOLE
    elseif kind:find("Spinner") then
        item.Options = ReadOptions(control)
        local first, second = item.Options[1], item.Options[2]
        item.IsSwitch = #item.Options == 2 and TRUE_WORDS[first.Value] ~= TRUE_WORDS[second.Value]
        if item.IsSwitch then
            local isFirst = TRUE_WORDS[first.Value]
            item.On, item.Off = (isFirst and first or second).Value, (isFirst and second or first).Value
        end
    else
        return nil
    end
    item.Waits = bar.NeedManualApply and item.Mask ~= nil -- only the screen's size and mode, which are masked
    local default = bar.CanResetToDefault and self.Defaults[item.Name]
    if default then item.Default = AsShown(item, default) end
    return item
end

function GameRows:AddSetting(bar, item, add, owner)
    local look = { Name = bar.Text:ToString(), Explain = bar.DetailText:ToString(), Value = AsShown(item, self:Raw(item)),
        Default = item.Default, Options = item.Options, Least = item.Least, Most = item.Most, Step = item.Step,
        OnChange = function(value) self:Change(item, value) end }
    local make = item.Step and SettingRow.Number or item.IsSwitch and SettingRow.Toggle or SettingRow.Choice
    local row = make(owner, look)
    add(row)
    self.Made[#self.Made + 1] = { Item = item, Row = row }
end

function GameRows:AddApply(add, owner, words)
    self.Button = SettingRow.Action(owner, { Name = Localization.Text("Settings.Apply"), Words = words,
        Explain = Localization.Text("Settings.Apply.Info"), OnClick = function() self:Apply() end })
    add(self.Button)
    self.Button:Enable(false)
end

function GameRows:Fill(list, add, owner, words)
    local wasWaiting, count = false, 0
    for i = 0, list:GetChildrenCount() - 1 do
        local piece = list:GetChildAt(i)
        local kind = not IsHidden(piece) and KindOf(piece)
        local item = kind == ROW and self:Read(piece)
        if wasWaiting and not (item and item.Waits) then self:AddApply(add, owner, words) end -- right under them
        wasWaiting = item and item.Waits
        if item then
            self:AddSetting(piece, item, add, owner)
            count = count + 1
        elseif kind == HEADING then
            add(SettingRow.Heading(owner, piece.Text:ToString(), i > 0))
        elseif kind == ROW then
            self.Log("Settings: " .. piece.Text:ToString() .. " isn't a kind we can show.")
        end
    end
    self.Log("Settings: listed " .. count .. ".")
end

return GameRows

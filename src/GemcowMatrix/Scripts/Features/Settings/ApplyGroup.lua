--[[
    Apply Group
    The settings on a page that wait for the same button.

    - ApplyGroup.New(onApplied) is one for a page. It has the Items on it, and what's Waiting, by name.
    - group:Wait(name, raw) is for a setting that's been picked, and group:Apply() changes them all in the game.
    - group:AddButton(look, add, owner, addBeside) adds the button, with its Words. It goes beside the subtab's name, so
      it's always there. A page without one has no addBeside, and gets a row called Name instead.
]]

local GameSettings = require("Framework.GameSettings")
local SettingRow = require("Framework.SettingRow")
local Text = require("Framework.Localization").Text

local ApplyGroup = {}
ApplyGroup.__index = ApplyGroup

function ApplyGroup.New(onApplied)
    return setmetatable({ Items = {}, Waiting = {}, OnApplied = onApplied }, ApplyGroup)
end

local function IsSame(one, other)
    return one == other or tonumber(one) ~= nil and tonumber(one) == tonumber(other)
end

-- Picking what it already was means there's nothing to wait for.
function ApplyGroup:Wait(name, raw)
    self.Waiting[name] = not IsSame(raw, GameSettings.Read(name)) and raw or nil
    self.Button:Enable(next(self.Waiting) ~= nil)
end

function ApplyGroup:Apply()
    for name, raw in pairs(self.Waiting) do GameSettings.Set(name, raw) end
    self.Waiting = {}
    self.Button:Enable(false)
    self.OnApplied()
end

function ApplyGroup:AddButton(look, add, owner, addBeside)
    local make = addBeside and SettingRow.Button or SettingRow.Action
    self.Button = make(owner, { Name = look.Name, Words = look.Words, Explain = Text("Settings.Apply.Info"),
        OnClick = function() self:Apply() end })
    local put = addBeside or add
    put(self.Button)
    self.Button:Enable(false)
end

return ApplyGroup

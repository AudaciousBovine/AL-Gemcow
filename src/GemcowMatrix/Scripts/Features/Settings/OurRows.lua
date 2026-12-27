--[[
    Our Rows
    Rows for this mod's own settings, on our settings screen. They're in Mod Configuration too, and both change the same
    file. Their names and choices come from mod.json.

    OurRows.Make(setting, owner, onChanged) is one, by where it is in config.lua. onChanged(problem) runs once it's been
    changed, with what went wrong if it couldn't be saved.
]]

local OurSettings = require("Framework.OurSettings")
local SettingRow = require("Framework.SettingRow")
local Text = require("Framework.Localization").Text

local OurRows = {}

function OurRows.Make(setting, owner, onChanged)
    local about = OurSettings.About(setting)
    local look = { Name = Text(about.name), Explain = Text(about.description), Value = OurSettings.Read(setting),
        Default = about.default, OnChange = function(value)
            local isSaved, problem = OurSettings.Save(setting, value)
            onChanged(not isSaved and problem or nil)
            return isSaved
        end }
    if about.type == "toggle" then return SettingRow.Toggle(owner, look) end
    look.Options = {}
    for i, choice in ipairs(about.choices) do look.Options[i] = { Name = Text(choice.name), Value = choice.value } end
    return SettingRow.Choice(owner, look)
end

return OurRows

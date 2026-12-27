--[[
    Changing
    What both looks of the menu do with a mod's settings (see ModList).

    - Changing.Set(mod, setting, value) changes one, and saves it in the mod's config. Gives back whether it was saved,
      and what to tell the player if there's something to say.
    - Changing.NeedsRestart(mods) is whether any mod was turned on or off since the game started.
    - Changing.About(mod) is its name, version and author.
]]

local Localization = require("Localization")
local MenuButton = require("MenuButton")
local Tools = require("Tools")

local Changing = {}

local Say, Log = Localization.Text, Tools.Log

-- What a value is called in the log.
local function Shown(setting, value)
    for _, choice in ipairs(setting.Choices or {}) do
        if choice.Value == value then return choice.Name end
    end
    return value == true and "on" or value == false and "off" or tostring(value)
end

function Changing.Set(mod, setting, value)
    local saved, problem = setting.Save(value)
    if not saved then
        Log(mod.Name .. ": " .. problem)
        return false, problem
    end
    setting.Value = value
    Log(mod.Name .. ": " .. setting.Name .. " is now " .. Shown(setting, value) .. ".")
    if mod.IsManager then Tools.Attempt("Renaming the button", MenuButton.Rename) end
    if not setting.IsLoadSwitch then return true end
    return true, Say(value == setting.AtStart and "Menu.RestartNotNeeded" or "Menu.RestartNeeded")
end

function Changing.NeedsRestart(mods)
    for _, mod in ipairs(mods) do
        for _, setting in ipairs(mod.Settings) do
            if setting.IsLoadSwitch and setting.Value ~= setting.AtStart then return true end
        end
    end
    return false
end

function Changing.About(mod)
    local name = mod.Subtitle and Say("About.Name", { name = mod.Name, subtitle = mod.Subtitle }) or mod.Name
    local tag = mod.Version and mod.Author and "About.Both" or mod.Version and "About.Version"
        or mod.Author and "About.Author"
    if not tag then return name end
    return Say(tag, { name = name, version = mod.Version, author = mod.Author })
end

return Changing

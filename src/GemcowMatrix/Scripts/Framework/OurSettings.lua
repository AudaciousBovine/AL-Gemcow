--[[
    Our Settings
    Reads and changes this mod's own settings in config.lua, for our settings screen. Changing them is Gemcow Setting's
    own part, so without that mod they can't be.

    A setting is named by where it is in the config, such as "Features.MainMenu.Align".
    - OurSettings.IsReady() is whether they can be changed.
    - OurSettings.About(setting) is what mod.json says about one: its type, name, description, default and choices.
    - OurSettings.Read(setting) is what it's set to now.
    - OurSettings.Save(setting, value) changes it. Gives back whether that worked, and what went wrong.
    - OurSettings.OnSaved is for main.lua, and runs when one has been saved.
]]

local Files = require("Framework.Files")
local Json = require("Framework.Json")
local ModsFolder = require("Framework.ModsFolder")

local OurSettings = {}

local configPath = ModsFolder.HOME .. "/config.lua"

-- Looked for once, the first time it's needed.
local hasLooked, Config = false, nil
function OurSettings.IsReady()
    if not hasLooked then
        hasLooked = true
        package.path = package.path .. ";" .. ModsFolder.PATH .. "/GemcowSetting/Scripts/?.lua"
        local worked, config = pcall(require, "Config")
        if worked then Config = config end
    end
    return Config ~= nil
end

local about
function OurSettings.About(setting)
    if not about then
        about = {}
        local text = Files.Read(ModsFolder.HOME .. "/mod.json")
        local mod = text and Json.Read(text)
        for _, entry in ipairs(mod and mod.settings or {}) do
            if entry.setting then about[entry.setting] = entry end
        end
    end
    return about[setting] or {}
end

function OurSettings.Read(setting)
    local kind = OurSettings.About(setting).type ~= "toggle" and "string" or nil
    local value, problem = Config.Read(configPath, setting, kind)
    if value == nil then error(setting .. " wasn't found in config.lua: " .. tostring(problem), 0) end
    return value
end

function OurSettings.Save(setting, value)
    local isSaved, problem = Config.Write(configPath, setting, value)
    if isSaved then OurSettings.OnSaved() end
    return isSaved, problem
end

function OurSettings.OnSaved() end -- until main.lua sets it

return OurSettings

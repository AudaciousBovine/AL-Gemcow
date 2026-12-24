--[[
    Gemcow Bezel
    Photo mode for Abyssal Lapidary. Settings are in config.lua, one folder up.

    main.lua loads the settings and connects the keys.
    Frames.lua makes the frame, Look.lua remembers how it looks, and SettingsWindow.lua changes it.
    Pieces.lua makes the game's windows, buttons and text for both, and Dragging.lua moves them.
]]

local TAG = "[GemcowBezel] "
local CONTROLLER_CLASS = "BP_GCMCPlayerController_C"

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowBezel"
local configPath = modFolder .. "/config.lua"

local Frames = require("Frames")
local Look = require("Look")
local SettingsWindow = require("SettingsWindow")

local function Log(text) print(TAG .. text .. "\n") end

local config = { Enabled = false }

-- If the file has a mistake in it, the last good settings stay in use.
local function LoadConfig()
    local ok, result = pcall(dofile, configPath)
    if ok and type(result) == "table" then
        config = result
    else
        Log("config.lua has a problem, keeping the last settings: " .. tostring(result))
    end
end

local function ActiveSettings()
    local settings = config.Features and config.Features.Frames
    return config.Enabled and settings and settings.Enabled and settings or nil
end

local function Player()
    local controller = FindFirstOf(CONTROLLER_CLASS)
    if not (controller and controller:IsValid()) then error("load a save first", 0) end
    return controller
end

local function OnShowFrames()
    if Frames.AreShown() then
        if SettingsWindow.IsOpen() then SettingsWindow.Close() end
        Frames.Hide()
        return "Frame hidden."
    end
    if not ActiveSettings() then return "Frames are off in config.lua." end
    Frames.Show(Player())
    return "Frame shown."
end

local function OnSettings()
    if SettingsWindow.IsOpen() then
        SettingsWindow.Close()
        return "Settings closed."
    end
    if not ActiveSettings() then return "Frames are off in config.lua." end
    SettingsWindow.Open(Player(), ActiveSettings())
    return "Settings opened."
end

local function Connect(name, default, action)
    local keyName = config.Keys and config.Keys[name] or default
    if not Key[keyName] then
        Log(tostring(keyName) .. " isn't a key, using " .. default .. " instead.")
        keyName = default
    end
    RegisterKeyBind(Key[keyName], function()
        ExecuteInGameThread(function()
            LoadConfig()
            local ok, result = pcall(action)
            Log(ok and result or (name .. " didn't work: " .. tostring(result)))
        end)
    end)
    return keyName
end

LoadConfig()
Look.Load()
Frames.Start(Log)
SettingsWindow.Start(Log)
local settingsKey = Connect("Settings", "F6", OnSettings)
local framesKey = Connect("ShowFrames", "F7", OnShowFrames)
Log(("Ready. %s opens the settings, %s shows the frame."):format(settingsKey, framesKey))

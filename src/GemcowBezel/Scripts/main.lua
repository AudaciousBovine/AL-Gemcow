--[[
    Gemcow Bezel
    Photo mode for Abyssal Lapidary. Settings are in config.lua, one folder up.

    main.lua loads the settings and connects the keys, once Gemcow Matrix has started.
    Look.lua remembers how the pieces look, Frames.lua has them on the screen, and SettingsWindow.lua changes
    them. IconPicker.lua is the grid of icons, and History.lua is for Undo.
    Presets.lua saves layers to use again, and PresetPicker.lua shows them.
    HideUI.lua hides the game's own windows, and ClickSheet.lua stops clicks from reaching them.

    Everything that draws, drags or pauses is in Gemcow Matrix, in its Framework folder, so Bezel needs that
    mod too.
]]

local TAG = "[GemcowBezel] "
local CONTROLLER_CLASS = "BP_GCMCPlayerController_C"
local LONGEST_HOLD = 300 -- frames to wait for Escape to be let go of

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowBezel"
local configPath = modFolder .. "/config.lua"

local function Log(text) print(TAG .. text .. "\n") end

-- Look in Gemcow Matrix too, after our own files. It's in the folder beside this one.
package.path = package.path .. ";" .. modFolder:match("^(.*)[/\\]") .. "/GemcowMatrix/Scripts/?.lua"
local hasMatrix, problem = pcall(require, "Framework.Pieces")
if not hasMatrix then
    Log("Bezel needs Gemcow Matrix, and couldn't use it: " .. tostring(problem))
    return
end
require("Framework.Localization").UseFolder(modFolder)
Log("Using the pieces from Gemcow Matrix.")

local ClickSheet = require("ClickSheet")
local Frames = require("Frames")
local Freeze = require("Framework.Freeze")
local HideUI = require("HideUI")
local Look = require("Look")
local SettingsWindow = require("SettingsWindow")
local Startup = require("Framework.Startup")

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

local function IsInUse() return Frames.AreShown() or HideUI.IsHidden() end

local function UpdateSheet()
    local isInUse = IsInUse()
    ClickSheet.Set(isInUse, isInUse and Player() or nil)
end

-- Paused while anything of ours is up or the game's UI is hidden, if that's on in the config.
local function UpdateFreeze()
    local settings = config.Features and config.Features.Freeze
    if settings and settings.Enabled and IsInUse() then
        Freeze.On(Player(), IsInUse)
    else
        Freeze.Off(Player())
    end
end

-- For whenever something of ours goes up or away.
local function OnChange()
    UpdateSheet()
    UpdateFreeze()
end

-- The frames go first, so closing the settings doesn't pause the game for them again.
local function PutAway()
    Frames.Hide()
    if SettingsWindow.IsOpen() then SettingsWindow.Close() end
end

local function OnShowFrames()
    if Frames.AreShown() then
        PutAway()
        OnChange()
        return "Frames hidden."
    end
    if not ActiveSettings() then return "Frames are off in config.lua." end
    Frames.Show(Player())
    OnChange()
    return "Frames shown."
end

local function OnSettings()
    if SettingsWindow.IsOpen() then
        SettingsWindow.Close()
        return "Settings closed."
    end
    if not ActiveSettings() then return "Frames are off in config.lua." end
    SettingsWindow.Open(Player(), ActiveSettings())
    OnChange()
    return "Settings opened."
end

-- The game ignores Escape while it's paused, but if it started again with the key still down, it would
-- open the pause menu. So wait until it's let go.
local function UnfreezeAfter(keyName, framesLeft)
    ExecuteInGameThreadAfterFrames(2, function()
        local ok, isDown = pcall(function() return Player():IsInputKeyDown({ KeyName = FName(keyName) }) end)
        if ok and isDown and framesLeft > 0 then return UnfreezeAfter(keyName, framesLeft - 2) end
        local worked, problem = pcall(UpdateFreeze)
        if not worked then Log("Unpausing didn't work: " .. tostring(problem)) end
    end)
end

-- Escape puts everything away. The rest of the time it's left to the game.
local function OnEscape()
    if not IsInUse() then return end
    PutAway()
    HideUI.Show()
    UpdateSheet()
    UnfreezeAfter("Escape", LONGEST_HOLD)
    Log("Put away with Escape.")
end

local function OnHideUI()
    if HideUI.IsHidden() then
        HideUI.Show()
        OnChange()
        return "The game's UI is back."
    end
    local settings = config.Features and config.Features.HideUI
    if not (config.Enabled and settings and settings.Enabled) then return "Hiding the UI is off in config.lua." end
    Player() -- there's nothing to hide before a save is loaded
    HideUI.Hide(function(address)
        return Frames.IsOurs(address) or SettingsWindow.IsOurs(address) or ClickSheet.IsOurs(address)
    end)
    OnChange()
    return "The game's UI is hidden."
end

local function OnUndo() return SettingsWindow.Undo() and "Undid the last change." end
local function OnDeleteLayer() return SettingsWindow.DeleteLayer() and "Deleted a layer." end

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
            if not ok then
                Log(name .. " didn't work: " .. tostring(result))
            elseif result then
                Log(result)
            end
        end)
    end)
    return keyName
end

-- Once Matrix has started, since everything here is drawn with its pieces.
local function Start()
    LoadConfig()
    Look.Load()
    Frames.Start(Log)
    Freeze.Start(Log)
    SettingsWindow.Start(Log, function() if Frames.AreShown() then UpdateFreeze() end end)
    local settingsKey = Connect("Settings", "F6", OnSettings)
    local framesKey = Connect("ShowFrames", "F7", OnShowFrames)
    local hideKey = Connect("HideUI", "F8", OnHideUI)
    SettingsWindow.SetKeys({
        Settings = settingsKey,
        ShowFrames = framesKey,
        HideUI = hideKey,
        Undo = Connect("Undo", "Z", OnUndo),
        DeleteLayer = Connect("DeleteLayer", "DEL", OnDeleteLayer),
    })
    RegisterKeyBind(Key.ESCAPE, function()
        ExecuteInGameThread(function()
            local ok, problem = pcall(OnEscape)
            if not ok then Log("Escape didn't work: " .. tostring(problem)) end
        end)
    end)
    Log(("%s opens the settings, %s shows the frames, %s hides the game's UI."):format(
        settingsKey, framesKey, hideKey))
end

Startup.Begin("GemcowBezel", Log, Start, "GemcowMatrix")

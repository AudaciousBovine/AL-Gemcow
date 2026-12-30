--[[
    GemcowDebug
    A private testing tool. It only writes to UE4SS.log and changes nothing in the game.
    Settings are in config.lua, one folder up.
]]

local TAG = "[GemcowDebug] "
local DEFAULT_KEY = "PAUSE"
-- The first ones only look, so they can start before the other mods have. The rest listen for keys or follow the game's
-- functions, so they wait for Matrix.
local FIRST = { "SceneLogger", "CursorLogger" }
local AFTER_MATRIX = { "Mark", "HatchLogger", "KeyLogger", "StateLogger", "GameLogger", "MenuLogger", "TalkLogger",
    "QuestionLogger", "PatchNoteLogger", "HoverLogger" }

local Shared = require("Shared")
local Startup = require("Startup")

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowDebug"
local configPath = modFolder .. "/config.lua"

local function Log(text) print(TAG .. text .. "\n") end

local config = { Enabled = false, Features = {} }

-- If the file has a mistake in it, the last good settings stay in use.
local function LoadConfig()
    local ok, result = pcall(dofile, configPath)
    if ok and type(result) == "table" then
        result.Features = result.Features or {}
        config = result
    else
        Log("config.lua has a problem, keeping the last settings: " .. tostring(result))
    end
end

local function IsOn(name)
    local settings = config.Features[name]
    return config.Enabled and settings ~= nil and settings.Enabled == true
end

local running = {}

-- The other loggers use this when something changed, so the screen gets checked for new windows.
local function LookSoon()
    if IsOn("MenuLogger") and running.MenuLogger then running.MenuLogger.LookSoon() end
end

local function StartThese(names, keyName)
    for _, name in ipairs(names) do
        local ok, problem = pcall(function()
            local feature = require(name)
            feature.Start({
                Log = Log,
                IsOn = function() return IsOn(name) end,
                LookSoon = LookSoon,
                MarkKey = keyName,
            })
            running[name] = feature
        end)
        Log(name .. (ok and " ready." or " could not start: " .. tostring(problem)))
    end
end

local function MarkKey()
    local keyName = config.MarkKey or DEFAULT_KEY
    if Key[keyName] then return keyName end
    Log(tostring(keyName) .. " isn't a key, using " .. DEFAULT_KEY .. " instead.")
    return DEFAULT_KEY
end

local function OnMark()
    LoadConfig()
    if IsOn("HoverLogger") and running.HoverLogger then
        local worked, problem = pcall(running.HoverLogger.Watch)
        if not worked then Log("Following the button didn't work: " .. tostring(problem)) end
    end
    if not (IsOn("Mark") and running.Mark) then return end
    local ok, problem = pcall(running.Mark.Write)
    if not ok then Log("The mark didn't work: " .. tostring(problem)) end
    if IsOn("MenuLogger") and running.MenuLogger then pcall(running.MenuLogger.Summary) end
    if IsOn("TalkLogger") and running.TalkLogger then pcall(running.TalkLogger.Look) end
end

local function First()
    LoadConfig()
    Shared.OnController(LoadConfig) -- when a save loads. This also finds the player for the loggers.
    StartThese(FIRST)
end

local function Start()
    local keyName = MarkKey()
    StartThese(AFTER_MATRIX, keyName)
    RegisterKeyBind(Key[keyName], function() ExecuteInGameThread(OnMark) end)
    Log("Ready. Press " .. keyName .. " to mark something in the log.")
end

Startup.Begin(Log, First, Start)

--[[
    GemcowDebug
    A private testing tool. It only writes to UE4SS.log and changes nothing in the game.
    Settings are in config.lua, one folder up.
]]

local TAG = "[GemcowDebug] "
local DEFAULT_KEY = "F9"
local FEATURES = { "Mark", "HatchLogger" }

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

LoadConfig()

local running = {}
for _, name in ipairs(FEATURES) do
    local ok, problem = pcall(function()
        local feature = require(name)
        feature.Start({ Log = Log, IsOn = function() return IsOn(name) end })
        running[name] = feature
    end)
    Log(name .. (ok and " ready." or " could not start: " .. tostring(problem)))
end

local keyName = config.MarkKey or DEFAULT_KEY
if not Key[keyName] then
    Log(tostring(keyName) .. " isn't a key, using " .. DEFAULT_KEY .. " instead.")
    keyName = DEFAULT_KEY
end
RegisterKeyBind(Key[keyName], function()
    ExecuteInGameThread(function()
        LoadConfig()
        if not (IsOn("Mark") and running.Mark) then return end
        local ok, problem = pcall(running.Mark.Write)
        if not ok then Log("The mark didn't work: " .. tostring(problem)) end
    end)
end)

-- When a save loads. Don't hook the engine's functions for this: they don't wait their turn, so a key pressed at
-- the same moment could crash the game.
NotifyOnNewObject("/Script/Engine.PlayerController", LoadConfig)
Log("Ready. Press " .. keyName .. " to mark something in the log.")

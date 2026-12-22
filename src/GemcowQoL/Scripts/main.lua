--[[
    Gemcow QoL
    Quality of life for Abyssal Lapidary. Settings are in config.lua, one folder up.

    main.lua loads the settings and starts each feature.
    Each feature is its own file and is listed in FEATURES below.
]]

local TAG = "[GemcowQoL] "
local FEATURES = { "GetUpExitsMore", "VendorsShowOwned" }

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowQoL"
local configPath = modFolder .. "/config.lua"

local function Log(text) print(TAG .. text .. "\n") end

local running = {}
local config = { Enabled = false, Features = {} }

-- If the file has a mistake in it, the last good settings stay in use.
local function LoadConfig()
    local ok, result = pcall(dofile, configPath)
    if not ok or type(result) ~= "table" then
        Log("config.lua has a problem, keeping the last settings: " .. tostring(result))
        return false
    end
    result.Features = result.Features or {}
    config = result
    for _, feature in ipairs(running) do
        if feature.OnSettingsChanged then pcall(feature.OnSettingsChanged) end
    end
    Log("Settings loaded. Mod is " .. (config.Enabled and "on" or "off") .. ".")
    return true
end

-- Returns a feature's settings, or nil if the feature or the whole mod is off.
local function ActiveSettings(name)
    local settings = config.Features[name]
    if config.Enabled and settings and settings.Enabled then return settings end
    return nil
end

LoadConfig()

for _, name in ipairs(FEATURES) do
    local ok, err = pcall(function()
        local feature = require(name)
        feature.Start({
            Log = Log,
            Active = function() return ActiveSettings(name) end,
        })
        running[#running + 1] = feature
    end)
    Log(ok and (name .. " ready.") or (name .. " could not start: " .. tostring(err)))
end

local reloadKey = Key[config.ReloadKey or "F5"]
if reloadKey then
    RegisterKeyBind(reloadKey, function() ExecuteInGameThread(LoadConfig) end)
end

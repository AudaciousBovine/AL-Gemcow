--[[
    Gemcow Matrix
    Quality of life for Abyssal Lapidary. Settings are in config.lua, one folder up.

    main.lua loads the settings and starts each feature.
    Each feature is its own file and is listed in FEATURES below, with a dot after each folder's name.

    Framework: shared code the features use.
    QualityOfLife: things that should already be in the game.
    Features: new things.
]]

local TAG = "[GemcowMatrix] "
local FEATURES = {
    "QualityOfLife.GetUpExitsMore",
    "QualityOfLife.VendorsShowOwned",
    "QualityOfLife.DontAutoTrackQuests",
    "QualityOfLife.SkipTutorials",
    "QualityOfLife.SwitchStations",
    "QualityOfLife.PutToolDown",
    "QualityOfLife.StoreOre",
    "QualityOfLife.SpaceInMenus",
    "QualityOfLife.Keycaps",
    "Features.CommissionsBar.CommissionsBar",
}

-- Features that share one group of settings in config.lua. The rest have their own, with the same name.
local SETTINGS = { StoreOre = "ActionHotkeys", SpaceInMenus = "ActionHotkeys", Keycaps = "ActionHotkeys" }

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\]") or "Mods/GemcowMatrix"
local configPath = modFolder .. "/config.lua"

local function Log(text) print(TAG .. text .. "\n") end

local running = {}
local config = { Enabled = false, Features = {} }

local PAUSE_MENU = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C"
local lastText -- the config file as it was last read

-- Does nothing if the file hasn't changed, so it's fine to call often.
-- If the file has a mistake in it, the last good settings stay in use.
local function LoadConfig()
    local file = io.open(configPath, "rb")
    local text = file and file:read("a")
    if file then file:close() end
    if text ~= nil and text == lastText then return false end
    lastText = text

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
    if #running > 0 then pcall(function() require("Framework.Actions").ReadKeys() end) end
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

-- Keeps track of what's happening, for the features to ask. Each change is written to the log.
local watching, problem = pcall(function()
    local State = require("Framework.State.State")
    State.Follow(function()
        if config.Enabled then Log("STATE " .. State.Describe()) end
    end)
    require("Framework.State.Watch").Start(Log)
end)
if not watching then Log("State could not start: " .. tostring(problem)) end

for _, path in ipairs(FEATURES) do
    local name = path:match("[^.]+$")
    name = SETTINGS[name] or name
    local ok, err = pcall(function()
        local feature = require(path)
        feature.Start({
            Log = Log,
            Active = function() return ActiveSettings(name) end,
        })
        running[#running + 1] = feature
    end)
    Log(ok and (path .. " ready.") or (path .. " could not start: " .. tostring(err)))
end

-- Read the config again when a save loads and when the pause menu closes. The game is paused while
-- settings are being changed, so they're in place by the time the player is back.
local following = false
local function FollowPauseMenu()
    LoadConfig()
    if following then return end
    local menu = StaticFindObject(PAUSE_MENU)
    if not (menu and menu:IsValid()) then return end
    following = true
    RegisterHook(PAUSE_MENU .. ":CustomDestroy", function() pcall(LoadConfig) end)
end

require("Framework.State.State").OnArrive(FollowPauseMenu)
ExecuteInGameThread(function() pcall(FollowPauseMenu) end)

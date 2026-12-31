--[[
    Gemcow Matrix
    Quality of life for Abyssal Lapidary. Settings are in config.lua, one folder up.

    main.lua loads the settings and starts each feature. It does that all on the game's thread, once Gemcow Setting is
    ready (see Startup).
    Each feature is its own file and is listed in FEATURES below, with a dot after each folder's name.

    Framework: shared code the features use.
    QualityOfLife: things that should already be in the game.
    Features: new things.
]]

local Files = require("Framework.Files")
local ModsFolder = require("Framework.ModsFolder")
local Startup = require("Framework.Startup")

local TAG = "[GemcowMatrix] "
local FEATURES = {
    "QualityOfLife.CharacterMenu", -- first, so Tab is free before the game reads its keys
    "QualityOfLife.GetUpExitsMore",
    "QualityOfLife.VendorsShowOwned",
    "QualityOfLife.UnboundKeys",
    "QualityOfLife.DontAutoTrackQuests",
    "QualityOfLife.SkipTutorials",
    "QualityOfLife.NoFreeJewelleryKit",
    "QualityOfLife.SwitchStations",
    "QualityOfLife.PutToolDown",
    "QualityOfLife.ToolSliders",
    "QualityOfLife.CycleBack",
    "QualityOfLife.Crouch",
    "QualityOfLife.StoreOre",
    "QualityOfLife.OreDetails",
    "QualityOfLife.SpaceInMenus",
    "QualityOfLife.DiscardOre",
    "QualityOfLife.OreBoxBar",
    "QualityOfLife.SelectedOres",
    "QualityOfLife.Keycaps",
    "QualityOfLife.KeyHints",
    "Features.MainMenu.MainMenu",
    "Features.MainMenu.MenuKeys",
    "Features.MainMenu.PatchNotes",
    "Features.Settings.GameSettingsPage",
    "Features.PauseMenu.PauseMenu",
    "Features.Questions.GameQuestion",
    "Features.SaveSystem.SaveBackup", -- before SaveKeeper, which waits for it
    "Features.SaveSystem.SaveKeeper",
    "Features.SaveSystem.QuickSave",
    "Features.SaveSystem.QuickLoad",
    "Features.SaveSystem.SaveMenu",
}

-- Features that share one group of settings in config.lua. The rest have their own, with the same name.
local SETTINGS = { StoreOre = "ActionHotkeys", SpaceInMenus = "ActionHotkeys", Keycaps = "ActionHotkeys",
    OreDetails = "ActionHotkeys",
    MenuKeys = "MainMenu", PatchNotes = "MainMenu", GameSettingsPage = "MainMenu", PauseMenu = "MainMenu",
    GameQuestion = "MainMenu", SaveMenu = "MainMenu", SaveBackup = "SaveSystem", SaveKeeper = "SaveSystem",
    QuickSave = "SaveSystem", QuickLoad = "SaveSystem" }

local CONTROLLER = "BP_GCMCPlayerController_C"

local configPath = ModsFolder.HOME .. "/config.lua"

local function Log(text) print(TAG .. text .. "\n") end

-- Every feature gets this. What is for the log, if it doesn't work. Gives back whether it did.
local function Attempt(what, fn)
    local worked, problem = pcall(fn)
    if not worked then Log(what .. " didn't work: " .. tostring(problem)) end
    return worked
end

local running = {}
local config = { Enabled = false, Features = {} }

local lastText -- the config file as it was last read

-- Does nothing if the file hasn't changed, so it's fine to call often.
-- If the file has a mistake in it, the last good settings stay in use.
local function LoadConfig()
    local text = Files.Read(configPath)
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

-- For one of our settings that was just changed on the game's Settings, so the page can show it. LoadConfig still sees
-- the change when the menu closes, and tells the features then.
local function LoadKeys()
    local ok, result = pcall(dofile, configPath)
    if not ok or type(result) ~= "table" then return end
    result.Features = result.Features or {}
    config = result
    require("Framework.Actions").ReadKeys()
end

-- Everything starts in one go. If a feature drew something while others were still loading, the game could crash.
local function Start()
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
                Attempt = Attempt,
                Active = function() return ActiveSettings(name) end,
                Reload = LoadConfig,
            })
            running[#running + 1] = feature
        end)
        Log(ok and (path .. " ready.") or (path .. " could not start: " .. tostring(err)))
    end

    Attempt("Starting the keys", function()
        require("Framework.Actions").Start()
        require("Framework.OurSettings").OnSaved = LoadKeys
    end)

    -- Read the config again when a save loads and when the pause menu closes. PauseMenu also does it as soon as
    -- Settings or Mod Configuration closes on it.
    -- State counts both menus as System. The pause menu doesn't always run its own function for closing. The settings
    -- can also be opened from the main menu, so closing them there counts too.
    local State = require("Framework.State.State")
    local wasInMenu, wasInSettings = false, false
    State.Follow(function()
        local isInMenu, isInSettings = State.Is("System"), State.IsIn("Pause Menu")
        if wasInMenu and not isInMenu or wasInSettings and not isInSettings then LoadConfig() end
        wasInMenu, wasInSettings = isInMenu, isInSettings
    end)
end

-- The main menu can already be open, with its scene still blurry. So hide that before waiting for Gemcow Setting.
local function HideScene()
    LoadConfig()
    local player = ActiveSettings("MainMenu") and FindFirstOf(CONTROLLER)
    if player and player:IsValid() then require("Framework.Curtain").Down(player, Log) end
end

Startup.Begin("GemcowMatrix", Log, Start, "GemcowSetting", HideScene)

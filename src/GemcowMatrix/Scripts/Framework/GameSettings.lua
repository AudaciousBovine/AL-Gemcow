--[[
    Game Settings
    Reads and changes the game's own settings, by their names in its files, such as "gcmc.language". The game notices a
    change by itself, the same as when it's made on its own Settings page.

    - GameSettings.Read(name) is what it's set to, as text. It's empty for the few the game only keeps in its file.
    - GameSettings.Set(name, value) changes it, and saves it. The value is text too, such as "true".
    - GameSettings.Reset(name) puts it back the way the game's own Reset does, and saves it.
    - GameSettings.Defaults() is what each one starts as, as text, by name. Only the ones that the game can reset.
]]

local Pieces = require("Framework.Pieces")

local GameSettings = {}

local CONSOLE, MANAGER = "/Script/AutoSettings.Default__ConsoleUtils", "/Script/AutoSettings.Default__SettingsManager"
local KEEPER = "BP_SettingsSubsystem_C" -- the part of the game that knows what they all start as
local LISTS = { "CVar_Bool", "CVar_Float", "CVar_Int", "CVar_String" }

local function AsText(value)
    if type(value) == "number" then return string.format("%.6g", value) end
    if type(value) == "string" or type(value) == "boolean" then return tostring(value) end
    return value:ToString()
end

function GameSettings.Read(name) return AsText(StaticFindObject(CONSOLE):GetStringCVar(FName(name))) end

function GameSettings.Set(name, value)
    local manager, data = StaticFindObject(MANAGER), { Key = FName(name), Value = value }
    manager:ApplySettingStatic(data)
    manager:SaveSettingStatic(data)
end

function GameSettings.Reset(name)
    FindFirstOf(KEEPER):FindAndSetDefaultCVar(FName(name))
    GameSettings.Set(name, GameSettings.Read(name)) -- its own doesn't save every kind
end

function GameSettings.Defaults()
    local keeper, defaults = FindFirstOf(KEEPER), {}
    if not Pieces.IsReal(keeper) then return defaults end
    for _, list in ipairs(LISTS) do
        keeper[list]:ForEach(function(key, value) defaults[key:get():ToString()] = AsText(value:get()) end)
    end
    return defaults
end

return GameSettings

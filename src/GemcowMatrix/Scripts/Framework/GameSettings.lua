--[[
    Game Settings
    Reads and changes the game's own settings, by their names in its files, such as "gcmc.language". The game notices a
    change by itself, the same as when it's made on its own Settings page.

    - GameSettings.Read(name) is what it's set to, as text.
    - GameSettings.Set(name, value) changes it, and saves it. The value is text too, such as "true".
]]

local GameSettings = {}

local CONSOLE, MANAGER = "/Script/AutoSettings.Default__ConsoleUtils", "/Script/AutoSettings.Default__SettingsManager"

function GameSettings.Read(name)
    local value = StaticFindObject(CONSOLE):GetStringCVar(FName(name))
    return type(value) == "string" and value or value:ToString()
end

function GameSettings.Set(name, value)
    local manager, data = StaticFindObject(MANAGER), { Key = FName(name), Value = value }
    manager:ApplySettingStatic(data)
    manager:SaveSettingStatic(data)
end

return GameSettings

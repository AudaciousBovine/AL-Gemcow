--[[
    Keys
    Reads a key from a mod's config, such as "R" or "SPACE".

    Keys.Read(name, isAny) gives back its name in UE4SS, or nil if it isn't a key. Shift, Ctrl and Alt only count if
    isAny is true.
]]

local GameKeys = require("Framework.GameKeys")

local Keys = {}

function Keys.Read(name, isAny)
    local key = tostring(name):upper():gsub("%s", "")
    return (Key[key] or isAny and GameKeys.Modifier(key)) and key or nil
end

return Keys

--[[
    Keys
    Reads a key from a mod's config, such as "R" or "SPACE".

    Keys.Read(name, isAny) gives back its name in UE4SS, or nil if it isn't a key. Shift, Ctrl and Alt only count if
    isAny is true. One that's been unbound is GameKeys.UNBOUND.
]]

local GameKeys = require("Framework.GameKeys")

local Keys = {}

function Keys.Read(name, isAny)
    local key = tostring(name):upper():gsub("%s", "")
    if key == GameKeys.UNBOUND then return key end
    return (Key[key] or isAny and GameKeys.Modifier(key)) and key or nil
end

return Keys

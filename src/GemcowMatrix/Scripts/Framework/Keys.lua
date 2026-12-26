--[[
    Keys
    Reads a key from a mod's config, such as "R" or "SPACE".

    Keys.Read(name) gives back its name in UE4SS, or nil if it isn't a key.
]]

local Keys = {}

function Keys.Read(name)
    local key = tostring(name):upper():gsub("%s", "")
    return Key[key] and key or nil
end

return Keys

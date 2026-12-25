--[[
    Keys
    Reads a key from a mod's config, such as "R", or "SHIFT+R" for one that needs Shift held.

    Keys.Read(name) gives back its name in UE4SS and if it needs Shift, or nil if it isn't a key.
]]

local Keys = {}

function Keys.Read(name)
    local withShift, key = tostring(name):upper():gsub("%s", ""):match("^(SHIFT%+)(.+)$")
    key = key or tostring(name):upper()
    return Key[key] and key or nil, withShift ~= nil
end

return Keys

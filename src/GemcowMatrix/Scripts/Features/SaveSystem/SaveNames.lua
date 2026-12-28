--[[
    Save Names
    The game doesn't allow spaces in a save's name, so its folder has underscores instead, and we show those as spaces.

    - SaveNames.ToFolder(words) is what the game gets for a name you typed.
    - SaveNames.ToShown(name) is how to show one of its names.
]]

local SaveNames = {}

local WIDE_SPACE = "\u{3000}" -- what the space bar types in Chinese and Japanese

function SaveNames.ToFolder(words)
    return (words:gsub(WIDE_SPACE, " "):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s", "_"))
end

function SaveNames.ToShown(name) return (name:gsub("_", " ")) end

return SaveNames

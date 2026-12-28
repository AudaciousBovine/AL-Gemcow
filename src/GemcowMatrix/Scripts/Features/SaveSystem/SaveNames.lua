--[[
    Save Names
    The game doesn't allow spaces in a save's name, so its folder has underscores instead, and we show those as spaces.

    - SaveNames.ToFolder(words) is what the game gets for a name you typed.
    - SaveNames.ToShown(name) is how to show one of its names.
    - SaveNames.ToSafe(words) takes out what Windows doesn't allow in a folder's name.
    - SaveNames.Split(slot) is which playthrough one of the game's saves is from, and its kind: Manual, Daily or Auto.
]]

local SaveNames = {}

-- What the game adds to the name of the ones it makes by itself, with a number after it.
local ENDINGS = { DAILYSAVE = "Daily", AUTOSAVE = "Auto" }
local WIDE_SPACE = "\u{3000}" -- what the space bar types in Chinese and Japanese

function SaveNames.ToFolder(words)
    return (words:gsub(WIDE_SPACE, " "):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s", "_"))
end

function SaveNames.ToShown(name) return (name:gsub("_", " ")) end

function SaveNames.ToSafe(words) return (words:gsub('[\\/:*?"<>|%c]', ""):gsub("[%s%.]+$", "")) end

function SaveNames.Split(slot)
    for ending, kind in pairs(ENDINGS) do
        local playthrough = slot:match("^(.+)" .. ending .. "%d*$")
        if playthrough then return playthrough, kind end
    end
    return slot, "Manual"
end

return SaveNames

--[[
    License Look
    The name and colour of each license, by its level, starting at 1.

    - LicenseLook.Name(level) is only the rank, such as Copper.
    - LicenseLook.Colour(level, log) is the game's own colour for it, or nothing if that can't be read. Then the log
      says why, once.
]]

local Pieces = require("Framework.Pieces")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local Text = require("Framework.Localization").Text

local LicenseLook = {}

local RANKS = { "Copper", "Silver", "Gold", "Crystal", "Emerald", "Sapphire", "Ruby", "Diamond", "Master" }
local TABLES = "/Script/Engine.Default__DataTableFunctionLibrary"
local LOOKS, COLUMN = "/Game/AGCMC/CharacterAndItem/CampAndReputation/DT_ReputationDisplay", "Color"

local colours -- the game's, read once

function LicenseLook.Name(level)
    local rank = RANKS[level]
    if not rank then error("there's no license for level " .. tostring(level), 0) end
    return Text("License." .. rank)
end

-- The engine draws with brightness that's even to a computer, and the game's list has what's even to your eyes.
local function ToEngine(number)
    local part = number / 255
    return part <= 0.04045 and part / 12.92 or ((part + 0.055) / 1.055) ^ 2.4
end

-- The engine gives each one as words, such as "(B=125,G=170,R=255,A=255)", in the list's order. A is
-- 0 for some of them, which would hide the words, so that's left out.
local function ReadColours()
    local found = {}
    local lines = StaticFindObject(TABLES):GetDataTableColumnAsString(Pieces.Load(LOOKS), FName(COLUMN))
    for _, line in ipairs(SaveFiles.Names(lines)) do
        local red, green, blue = line:match("R=(%d+)"), line:match("G=(%d+)"), line:match("B=(%d+)")
        if red and green and blue then
            found[#found + 1] = { R = ToEngine(red), G = ToEngine(green), B = ToEngine(blue), A = 1.0 }
        end
    end
    if #found ~= #RANKS then error(("%d colours were found for %d licenses"):format(#found, #RANKS), 0) end
    return found
end

function LicenseLook.Colour(level, log)
    if not colours then
        local worked, found = pcall(ReadColours)
        colours = worked and found or {}
        if not worked then log("The license colours couldn't be read: " .. tostring(found)) end
    end
    return colours[level]
end

return LicenseLook

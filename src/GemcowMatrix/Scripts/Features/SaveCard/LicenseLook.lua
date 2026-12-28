--[[
    License Look
    The name and colour of each license, by its level, starting at 1.

    - LicenseLook.Name(level) is only the rank, such as Copper.
    - LicenseLook.Colour(level) is the game's own colour for it, or nothing for a level we don't know.
]]

local Text = require("Framework.Localization").Text

local LicenseLook = {}

-- From the game's list, DT_ReputationDisplay, in version 1.0.7. If an update changes it, change these too.
local RANKS = {
    { Name = "Copper", R = 255, G = 170, B = 125 },
    { Name = "Silver", R = 248, G = 248, B = 248 },
    { Name = "Gold", R = 255, G = 218, B = 0 },
    { Name = "Crystal", R = 215, G = 175, B = 255 },
    { Name = "Emerald", R = 93, G = 255, B = 92 },
    { Name = "Sapphire", R = 40, G = 65, B = 255 },
    { Name = "Ruby", R = 255, G = 70, B = 82 },
    { Name = "Diamond", R = 255, G = 255, B = 255 },
    { Name = "Master", R = 240, G = 190, B = 90 },
}

function LicenseLook.Name(level)
    local rank = RANKS[level]
    if not rank then error("there's no license for level " .. tostring(level), 0) end
    return Text("License." .. rank.Name)
end

-- The engine draws with brightness that's even to a computer, and the game's list has what's even to your eyes.
local function ToEngine(number)
    local part = number / 255
    return part <= 0.04045 and part / 12.92 or ((part + 0.055) / 1.055) ^ 2.4
end

function LicenseLook.Colour(level)
    local rank = RANKS[level]
    return rank and { R = ToEngine(rank.R), G = ToEngine(rank.G), B = ToEngine(rank.B), A = 1.0 } or nil
end

return LicenseLook

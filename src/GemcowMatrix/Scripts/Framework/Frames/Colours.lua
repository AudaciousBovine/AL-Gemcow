--[[
    Colours
    The colours a piece can use, by the names in Looks.lua. Part of Frames.
]]

local Pieces = require("Framework.Pieces")

local Colours = {}

-- Mostly the game's own colours, with where they're from. "Game" isn't here, since that one leaves the
-- text's own colour alone.
local COLOURS = {
    Black = { R = 0.0, G = 0.0, B = 0.0, A = 1.0 }, -- only for behind the words
    White = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 },
    Cream = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 }, -- commission icons
    Parchment = { R = 0.749, G = 0.681, B = 0.584, A = 1.0 }, -- commission descriptions
    Gold = { R = 1.0, G = 0.62, B = 0.2, A = 1.0 }, -- the Commissions Bar's reserved gems
    Ochre = { R = 0.44, G = 0.29, B = 0.042, A = 1.0 }, -- ore commissions, measured from a screenshot
    Bronze = { R = 0.439, G = 0.31, B = 0.2, A = 1.0 }, -- button icons
    Copper = { R = 0.72, G = 0.3, B = 0.13, A = 1.0 },
    Muted = { R = 0.294, G = 0.237, B = 0.16, A = 1.0 }, -- small headings
    Silver = { R = 0.6, G = 0.65, B = 0.7, A = 1.0 },
    Red = { R = 1.0, G = 0.18, B = 0.12, A = 1.0 }, -- the severe awareness flash
    Crimson = { R = 0.78, G = 0.0, B = 0.055, A = 1.0 }, -- the last awareness level
    Orange = { R = 1.0, G = 0.115, B = 0.0, A = 1.0 }, -- awareness going up
    BrightGreen = { R = 0.25, G = 0.9, B = 0.32, A = 1.0 }, -- ticks
    Green = { R = 0.036, G = 0.26, B = 0.108, A = 1.0 }, -- commission cards
    Jade = { R = 0.0, G = 0.707, B = 0.308, A = 1.0 }, -- ability and license upgrades
    Aqua = { R = 0.0, G = 1.0, B = 0.846, A = 1.0 }, -- what a buyer wants
    Blue = { R = 0.0, G = 0.35, B = 0.718, A = 1.0 }, -- the corruption detector
    Periwinkle = { R = 0.225, G = 0.338, B = 1.0, A = 1.0 }, -- auctions
    Violet = { R = 0.199, G = 0.167, B = 0.594, A = 1.0 }, -- the head loupe
}

-- The game's numbers for gem quality. It works these colours out itself, so they're asked for once.
local GAME_LIBRARY = "/Game/AGCMC/Misc/FunctionLibraryGCMC.Default__FunctionLibraryGCMC_C"
local QUALITIES = { Coarse = 1, Common = 2, Fine = 3, Superior = 4, Perfect = 5, Peerless = 6 }

Colours.BLACK, Colours.WHITE = COLOURS.Black, COLOURS.White

local log = function() end

function Colours.Start(writeLog) log = writeLog end

-- Nil means the text's own colour.
function Colours.Of(name, controller)
    if QUALITIES[name] and COLOURS[name] == nil then
        COLOURS[name] = false -- so one that can't be read is only tried once
        local ok, problem = pcall(function()
            local colour = Pieces.Class(GAME_LIBRARY):GetMineralQualityColor(QUALITIES[name], controller)
            COLOURS[name] = { R = colour.R, G = colour.G, B = colour.B, A = 1.0 }
            log(("%s quality is R %.3f, G %.3f, B %.3f."):format(name, colour.R, colour.G, colour.B))
        end)
        if not ok then
            COLOURS[name] = false
            log("Reading the " .. name .. " quality colour didn't work: " .. tostring(problem))
        end
    end
    return COLOURS[name] or nil
end

return Colours

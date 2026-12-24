--[[
    Look
    How each piece on the screen looks right now. It's kept in frame_look.lua, in the mod's folder, so
    it's the same after a restart. Delete that file to start fresh.

    Look.Pieces is all of them, from the back to the front. Look.Now is the picked one, which is the one
    the settings window changes. Look.Window is where the settings window is, and if its layers are open.
]]

local Localization = require("Localization")

local Look = {}

Look.STYLES = { "Dark", "Copper", "Panel", "Upgrade", "Button", "Speech", "None" }
local HAS_ORNAMENT = { Dark = true, Copper = true } -- the ones that have it in the game

-- The game's own text sizes, smallest first. Style is the ending of its name in the game.
Look.SIZES = {
    { Style = "SS", Font = 11 }, { Style = "S", Font = 13 }, { Style = "M", Font = 15 }, { Style = "L", Font = 20 },
    { Style = "XL", Font = 25 }, { Style = "XXL", Font = 32 }, { Style = "XXXL", Font = 50 },
}
Look.COLOURS = {
    "Game", "White", "Cream", "Parchment", "Gold", "Ochre", "Bronze", "Copper", "Muted", "Silver",
    "Red", "Crimson", "Orange", "BrightGreen", "Green", "Jade", "Aqua", "Blue", "Periwinkle", "Violet",
    "Coarse", "Common", "Fine", "Superior", "Perfect", "Peerless", -- gem quality
}

-- What can go behind the words: any of the text colours, with black in place of the text's own.
Look.BACK_COLOURS = { "Black" }
for i = 2, #Look.COLOURS do Look.BACK_COLOURS[i] = Look.COLOURS[i] end
Look.GLOWS = { "Flat", "Soft", "Bright" }

-- Smallest and biggest.
Look.LIMITS = {
    FontSize = { 8, 120 },
    Width = { 40, 1800 },
    Height = { 30, 1000 },
    Padding = { 0, 200 },
    Backing = { 0, 100 },
    Opacity = { 10, 100 }, -- never fully gone, so nobody loses the frame
    X = { 0, 100 },
    Y = { 0, 100 },
}

local SAVED = { "Text", "FontSize", "TextColour", "Style", "Ornament", "TitleLines", "FlipAcross", "FlipDown",
    "AutoSize", "Padding", "Width", "Height", "BackColour", "Glow", "Backing", "Opacity", "X", "Y" }

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowBezel"
local SAVE_FILE = modFolder .. "/frame_look.lua"
local NUDGE = 3 -- how far a new piece moves over so it isn't right on top of another, in percent

local function Defaults()
    return {
        Text = Localization.Text("Frame.Text"),
        FontSize = 15,
        TextColour = "Game",
        Style = "Dark",
        Ornament = true, -- the diamond at the top
        TitleLines = false, -- a line with two diamonds on each side of the words
        FlipAcross = false, -- left and right swapped. The words never flip.
        FlipDown = false, -- top and bottom swapped
        AutoSize = true, -- the frame fits itself around the words
        Padding = 30, -- the space around the words, with Auto-Size on
        Width = 400,
        Height = 200,
        BackColour = "Black", -- what's behind the words
        Glow = "Soft", -- whether it fades toward the edges, like the game's
        Backing = 0, -- how solid that is, in percent
        Opacity = 100, -- the whole frame, in percent
        X = 50, Y = 50, -- where the middle of the frame is, in percent of the screen
    }
end

local function Has(list, value)
    for _, item in ipairs(list) do if item == value then return true end end
    return false
end

-- Anything missing or wrong in the file goes back to the default.
local function IsFine(name, value, default)
    if type(value) ~= type(default) then return false end
    local limit = Look.LIMITS[name]
    if limit then return value >= limit[1] and value <= limit[2] end
    if name == "Style" then return Has(Look.STYLES, value) end
    if name == "BackColour" then return Has(Look.BACK_COLOURS, value) end
    if name == "Glow" then return Has(Look.GLOWS, value) end
    if name == "TextColour" then return Has(Look.COLOURS, value) end
    return true
end

-- Which piece is picked, counting from the back.
function Look.Number()
    for i, piece in ipairs(Look.Pieces) do if piece == Look.Now then return i end end
end

function Look.Pick(piece) Look.Now = piece end

local function IsTaken(x, y)
    for _, piece in ipairs(Look.Pieces) do
        if math.abs(piece.X - x) < 1 and math.abs(piece.Y - y) < 1 then return true end
    end
    return false
end

-- Puts a new piece in front and picks it.
local function AddPiece(piece)
    while IsTaken(piece.X, piece.Y) and piece.X + NUDGE <= 100 and piece.Y + NUDGE <= 100 do
        piece.X, piece.Y = piece.X + NUDGE, piece.Y + NUDGE
    end
    table.insert(Look.Pieces, piece)
    Look.Now = piece
end

function Look.Add() AddPiece(Defaults()) end

function Look.Copy()
    local copy = {}
    for name, value in pairs(Look.Now) do copy[name] = value end
    AddPiece(copy)
end

-- There's always at least one, so removing the last one leaves a fresh one.
function Look.Remove()
    local number = Look.Number()
    table.remove(Look.Pieces, number)
    if #Look.Pieces == 0 then Look.Pieces[1] = Defaults() end
    Look.Now = Look.Pieces[math.min(number, #Look.Pieces)]
end

-- Moves the picked piece in front of or behind the one next to it. Gives back whether it could.
function Look.Move(direction)
    local number = Look.Number()
    local other = Look.Pieces[number + direction]
    if not other then return false end
    Look.Pieces[number], Look.Pieces[number + direction] = other, Look.Now
    return true
end

-- Only the picked piece goes back to how a new one looks.
function Look.Reset()
    local number = Look.Number()
    Look.Now = Defaults()
    Look.Pieces[number] = Look.Now
end

local function ReadPiece(saved)
    local piece = Defaults()
    if type(saved) ~= "table" then return piece end
    for name, default in pairs(piece) do
        if IsFine(name, saved[name], default) then piece[name] = saved[name] end
    end
    return piece
end

local function ReadSpot(value, default)
    return type(value) == "number" and value >= 0 and value <= 100 and value or default
end

function Look.Load()
    local ok, saved = pcall(dofile, SAVE_FILE)
    if not ok or type(saved) ~= "table" then saved = {} end
    -- Before there could be several pieces, the whole file was one.
    local list = type(saved.Pieces) == "table" and #saved.Pieces > 0 and saved.Pieces or { saved }
    Look.Window = { X = ReadSpot(saved.WindowLeft, 75), Y = ReadSpot(saved.WindowY, 50) } -- its left side
    Look.Window.Layers = saved.LayersOpen == true
    Look.Pieces = {}
    for i, piece in ipairs(list) do Look.Pieces[i] = ReadPiece(piece) end
    Look.Now = Look.Pieces[saved.Picked] or Look.Pieces[#Look.Pieces]
end

local function Written(value)
    return math.type(value) == "float" and ("%.2f"):format(value) or ("%q"):format(value)
end

function Look.Save()
    local file, problem = io.open(SAVE_FILE, "w")
    if not file then error(problem) end
    file:write("-- How the pieces were left, from the back to the front. Delete this file to start fresh.\nreturn {\n")
    file:write(("    WindowLeft = %s,\n    WindowY = %s,\n"):format(Written(Look.Window.X), Written(Look.Window.Y)))
    file:write(("    LayersOpen = %s,\n"):format(tostring(Look.Window.Layers)))
    file:write(("    Picked = %d,\n    Pieces = {\n"):format(Look.Number()))
    for _, piece in ipairs(Look.Pieces) do
        file:write("        {\n")
        for _, name in ipairs(SAVED) do
            file:write(("            %s = %s,\n"):format(name, Written(piece[name])))
        end
        file:write("        },\n")
    end
    file:write("    },\n}\n")
    file:close()
end

-- Moves a number up or down, and stops at its limits.
function Look.Step(name, amount)
    local limit = Look.LIMITS[name]
    Look.Now[name] = math.max(limit[1], math.min(Look.Now[name] + amount, limit[2]))
end

-- For a number that was typed in. It's rounded, and kept inside its limits.
function Look.Set(name, number)
    Look.Now[name] = math.floor(number + 0.5)
    Look.Step(name, 0)
end

-- Which of the game's text styles is this piece's size, or nil if it's a custom one.
function Look.TextStyle(piece)
    for _, size in ipairs(Look.SIZES) do
        if size.Font == piece.FontSize then return size.Style end
    end
    return nil
end

function Look.TurnStyle(direction)
    Look.Turn("Style", Look.STYLES, direction)
    Look.Now.Ornament = HAS_ORNAMENT[Look.Now.Style] == true
end

-- Moves to the next of the game's sizes up or down. From a custom one, that's the closest that way.
function Look.TurnTextSize(direction)
    local first, last = 1, #Look.SIZES
    if direction < 0 then first, last = last, first end
    for i = first, last, direction do
        local font = Look.SIZES[i].Font
        if (font - Look.Now.FontSize) * direction > 0 then
            Look.Now.FontSize = font
            return
        end
    end
    Look.Now.FontSize = Look.SIZES[first].Font -- past the end, so go around
end

-- Moves to the next or last choice in a list, and goes around at the ends.
function Look.Turn(name, list, direction)
    for i, item in ipairs(list) do
        if item == Look.Now[name] then
            Look.Now[name] = list[(i - 1 + direction) % #list + 1]
            return
        end
    end
end

return Look

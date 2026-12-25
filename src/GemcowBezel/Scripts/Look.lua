--[[
    Look
    How each piece on the screen looks right now. It's kept in frame_look.lua, in the mod's folder, so
    it's the same after a restart. Delete that file to start fresh.

    Look.Pieces is all of them, from the back to the front. A piece can be inside another one (its Inside),
    and always comes right after it, along with anything else in there. Look.Now is the picked one, which is the one
    the settings window changes. Look.Window is about the settings window: where it is, which tab it's
    on, and if its layers are open.
]]

local Icons = require("Icons")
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
Look.ACROSS = { "None", "Left", "Centre", "Right" } -- what a piece can stay lined up with
Look.DOWN = { "None", "Top", "Middle", "Bottom" }
Look.ALIGNS = { "Left", "Centre", "Right" }
Look.TABS = { "Text", "Frame", "Position", "Additions" }

-- Smallest and biggest.
Look.LIMITS = {
    FontSize = { 8, 120 },
    WrapWidth = { 0, 1800 },
    Width = { 40, 1800 },
    Height = { 30, 1000 },
    Padding = { 0, 200 },
    Backing = { 0, 100 },
    IconSize = { 8, 400 },
    IconGap = { 0, 200 },
    Opacity = { 10, 100 }, -- never fully gone, so nobody loses the frame
    Gap = { 0, 200 },
    X = { -100, 200 }, -- a piece inside another can go past the edge along with it
    Y = { -100, 200 },
}

local SAVED = { "Text", "FontSize", "TextColour", "TextAlign", "WrapWidth",
     "Style", "Ornament", "TitleLines", "FlipAcross", "FlipDown",
    "AutoSize", "Padding", "Width", "Height", "BackColour", "Glow", "Backing", "Opacity",
    "IconLeft", "IconRight", "IconSize", "IconColour", "IconGap", "Across", "Down", "Gap", "X", "Y" }

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowBezel"
Look.FOLDER = modFolder
local SAVE_FILE = modFolder .. "/frame_look.lua"
local NUDGE = 3 -- how far a new piece moves over so it isn't right on top of another, in percent

local function Defaults()
    return {
        Text = Localization.Text("Frame.Text"),
        FontSize = 15,
        TextColour = "Game",
        TextAlign = "Centre", -- the lines, and which side of the frame they're at
        WrapWidth = 0, -- how wide a line can be before it carries on below. 0 is as wide as it likes.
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
        IconLeft = "", -- beside the words: the end of its texture's name, or nothing for no icon
        IconRight = "",
        IconSize = 32,
        IconColour = "Cream",
        IconGap = 8, -- between it and the words
        Opacity = 100, -- the whole frame, in percent
        Across = "None", -- the side it stays at, of whatever it's in
        Down = "None",
        Gap = 10, -- how far from that side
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
    if name == "TextAlign" then return Has(Look.ALIGNS, value) end
    if name == "Across" then return Has(Look.ACROSS, value) end
    if name == "Down" then return Has(Look.DOWN, value) end
    if name == "IconLeft" or name == "IconRight" then return value == "" or Icons.IsKnown(value) end
    if name == "IconColour" then return Has(Look.BACK_COLOURS, value) end
    if name == "Glow" then return Has(Look.GLOWS, value) end
    if name == "TextColour" then return Has(Look.COLOURS, value) end
    return true
end

local function NumberOf(piece)
    for i, other in ipairs(Look.Pieces) do if other == piece then return i end end
end

-- Which piece is picked, counting from the back.
function Look.Number() return NumberOf(Look.Now) end

function Look.Pick(piece) Look.Now = piece end

-- Nesting ----------------------------------------------------------------------

local function IsInside(piece, outer)
    while piece do
        piece = piece.Inside
        if piece == outer then return true end
    end
    return false
end

-- The numbers of a piece and the last thing inside it.
local function GroupOf(piece)
    local first = NumberOf(piece)
    local last = first
    while Look.Pieces[last + 1] and IsInside(Look.Pieces[last + 1], piece) do last = last + 1 end
    return first, last
end

-- Everything inside a piece, however deep.
function Look.InsideOf(piece)
    local first, last = GroupOf(piece)
    return { table.unpack(Look.Pieces, first + 1, last) }
end

-- For the list of layers: the front ones first, each followed by what's inside it.
function Look.Listed()
    local listed = {}
    local function List(outer, depth)
        for i = #Look.Pieces, 1, -1 do
            local piece = Look.Pieces[i]
            if piece.Inside == outer then
                listed[#listed + 1] = { Piece = piece, Depth = depth }
                List(piece, depth + 1)
            end
        end
    end
    List(nil, 0)
    return listed
end

local function TakeOut(first, last)
    local group = {}
    for _ = first, last do group[#group + 1] = table.remove(Look.Pieces, first) end
    return group
end

local function PutIn(group, position)
    for i, piece in ipairs(group) do table.insert(Look.Pieces, position + i - 1, piece) end
end

-- So a piece doesn't jump to the side of something new.
local function StayPut(piece) piece.Across, piece.Down = "None", "None" end

-- Moves a piece, with everything inside it. Place is Above, Inside or Below, for where it goes in the list
-- next to the other one. With no other, it goes to the very bottom, outside of everything.
function Look.Drop(piece, other, place)
    local was, outer, position = piece.Inside, nil, 1
    local group = TakeOut(GroupOf(piece))
    if other then
        local first, last = GroupOf(other)
        -- Right below a layer is where what's inside it is listed.
        local goesInside = place == "Inside" or place == "Below" and last > first
        outer = goesInside and other or other.Inside
        position = (goesInside or place == "Above") and last + 1 or first
    end
    PutIn(group, position)
    if outer ~= was then
        piece.Inside = outer
        StayPut(piece)
    end
end

-- Adding and removing ----------------------------------------------------------

local function IsTaken(x, y)
    for _, piece in ipairs(Look.Pieces) do
        if math.abs(piece.X - x) < 1 and math.abs(piece.Y - y) < 1 then return true end
    end
    return false
end

-- How far to move something so it isn't right on top of another piece.
local function Nudge(x, y)
    local by = 0
    while IsTaken(x + by, y + by) and x + by + NUDGE <= 100 and y + by + NUDGE <= 100 do by = by + NUDGE end
    return by
end

local function Shift(pieces, x, y)
    for _, piece in ipairs(pieces) do piece.X, piece.Y = piece.X + x, piece.Y + y end
end

-- The new piece goes inside the same thing as the picked one, in front of the rest in there.
function Look.Add()
    local piece = Defaults()
    local outer = Look.Now.Inside
    local position = #Look.Pieces + 1
    if outer then
        local _, last = GroupOf(outer)
        position = last + 1
        piece.Inside, piece.X, piece.Y = outer, outer.X, outer.Y
    end
    local by = Nudge(piece.X, piece.Y)
    Shift({ piece }, by, by)
    table.insert(Look.Pieces, position, piece)
    Look.Now = piece
end

local function CopyGroup(pieces)
    local group, copyOf = {}, {}
    for i, piece in ipairs(pieces) do
        local copy = {}
        for name, value in pairs(piece) do copy[name] = value end
        copy.Inside = copyOf[copy.Inside] or copy.Inside
        copyOf[piece] = copy
        group[i] = copy
    end
    return group
end

-- Copies everything inside it too.
function Look.Copy()
    local first, last = GroupOf(Look.Now)
    local by = Nudge(Look.Now.X, Look.Now.Y)
    local group = CopyGroup({ table.unpack(Look.Pieces, first, last) })
    Shift(group, by, by)
    PutIn(group, last + 1)
    Look.Now = group[1]
    StayPut(Look.Now) -- or it would be right on top of the first one
end

-- A copy of the picked piece and everything inside it, on its own.
function Look.Group()
    local group = CopyGroup({ table.unpack(Look.Pieces, GroupOf(Look.Now)) })
    if group[1].Inside then StayPut(group[1]) end -- the side it was at was of what it was in
    group[1].Inside = nil
    return group
end

-- Puts pieces like those in front of everything else, where they were saved, and picks them.
function Look.AddGroup(pieces)
    local group = CopyGroup(pieces)
    local by = Nudge(group[1].X, group[1].Y)
    if by > 0 then StayPut(group[1]) end
    Shift(group, by, by)
    PutIn(group, #Look.Pieces + 1)
    Look.Now = group[1]
end

-- Removes everything inside it too. There's always at least one piece, so removing the last one leaves
-- a fresh one.
function Look.Remove()
    local first, last = GroupOf(Look.Now)
    TakeOut(first, last)
    if #Look.Pieces == 0 then Look.Pieces[1] = Defaults() end
    Look.Now = Look.Pieces[math.max(first - 1, 1)]
end

-- The picked piece goes back to how a new one looks, and to the middle of whatever it's in. What's
-- inside it moves along but keeps its look.
function Look.Reset()
    local piece, fresh = Look.Now, Defaults()
    if piece.Inside then fresh.X, fresh.Y = piece.Inside.X, piece.Inside.Y end
    Shift(Look.InsideOf(piece), fresh.X - piece.X, fresh.Y - piece.Y)
    for name, value in pairs(fresh) do piece[name] = value end
end

local function ReadPiece(saved)
    local piece = Defaults()
    if type(saved) ~= "table" then return piece end
    for name, default in pairs(piece) do
        if IsFine(name, saved[name], default) then piece[name] = saved[name] end
    end
    -- There used to be one icon, with a side.
    local old = saved.IconSide == "Right" and "IconRight" or "IconLeft"
    if IsFine(old, saved.Icon, "") then piece[old] = saved.Icon end
    return piece
end

local function ReadSpot(value, default)
    return type(value) == "number" and value >= 0 and value <= 100 and value or default
end

-- Makes pieces out of a saved list of them. Anything wrong goes back to the default.
function Look.ReadPieces(list)
    local pieces = {}
    for i, saved in ipairs(list) do
        pieces[i] = ReadPiece(saved)
        -- It has to come right after what it's in, or after something else in there.
        local outer = type(saved) == "table" and pieces[saved.Inside]
        local before = pieces[i - 1]
        if outer and outer ~= pieces[i] and (outer == before or IsInside(before, outer)) then
            pieces[i].Inside = outer
        end
    end
    return pieces
end

function Look.Load()
    local ok, saved = pcall(dofile, SAVE_FILE)
    if not ok or type(saved) ~= "table" then saved = {} end
    -- Before there could be several pieces, the whole file was one.
    local list = type(saved.Pieces) == "table" and #saved.Pieces > 0 and saved.Pieces or { saved }
    Look.Window = { X = ReadSpot(saved.WindowLeft, 75), Y = ReadSpot(saved.WindowY, 50) } -- its left side
    Look.Window.Layers = saved.LayersOpen ~= false
    Look.Window.Tab = Has(Look.TABS, saved.Tab) and saved.Tab or "Frame"
    Look.Pieces = Look.ReadPieces(list)
    Look.Now = Look.Pieces[saved.Picked] or Look.Pieces[#Look.Pieces]
end

-- For Undo -------------------------------------------------------------------------

local function CopyOf(piece, inside)
    local copy = { Inside = inside }
    for _, name in ipairs(SAVED) do copy[name] = piece[name] end
    return copy
end

-- How the pieces are right now. Two with the same Key look the same.
function Look.Take()
    local taken, key = { Picked = Look.Number(), Pieces = {} }, {}
    for i, piece in ipairs(Look.Pieces) do
        local inside = piece.Inside and NumberOf(piece.Inside)
        taken.Pieces[i] = CopyOf(piece, inside)
        key[#key + 1] = tostring(inside)
        for _, name in ipairs(SAVED) do
            local value = piece[name]
            key[#key + 1] = type(value) == "number" and ("%.2f"):format(value) or tostring(value)
        end
    end
    taken.Key = table.concat(key, "\n")
    return taken
end

function Look.PutBack(taken)
    Look.Pieces = {}
    for i, piece in ipairs(taken.Pieces) do
        Look.Pieces[i] = CopyOf(piece, piece.Inside and Look.Pieces[piece.Inside])
    end
    Look.Now = Look.Pieces[taken.Picked]
end

local function Written(value)
    return math.type(value) == "float" and ("%.4f"):format(value) or ("%q"):format(value)
end

-- For the inside of a file's table. What a piece is in is written as its number in the list.
function Look.WritePieces(file, pieces)
    local numbers = {}
    file:write("    Pieces = {\n")
    for i, piece in ipairs(pieces) do
        numbers[piece] = i
        file:write("        {\n")
        for _, name in ipairs(SAVED) do
            file:write(("            %s = %s,\n"):format(name, Written(piece[name])))
        end
        if numbers[piece.Inside] then file:write(("            Inside = %d,\n"):format(numbers[piece.Inside])) end
        file:write("        },\n")
    end
    file:write("    },\n")
end

function Look.Save()
    local file, problem = io.open(SAVE_FILE, "w")
    if not file then error(problem) end
    file:write("-- How the pieces were left, from the back to the front. Delete this file to start fresh.\nreturn {\n")
    file:write(("    WindowLeft = %s,\n    WindowY = %s,\n"):format(Written(Look.Window.X), Written(Look.Window.Y)))
    file:write(("    LayersOpen = %s,\n    Tab = %q,\n"):format(tostring(Look.Window.Layers), Look.Window.Tab))
    file:write(("    Picked = %d,\n"):format(Look.Number()))
    Look.WritePieces(file, Look.Pieces)
    file:write("}\n")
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

function Look.HasIcon(piece) return piece.IconLeft ~= "" or piece.IconRight ~= "" end

function Look.HasWords(piece) return piece.Text:find("%S") ~= nil end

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

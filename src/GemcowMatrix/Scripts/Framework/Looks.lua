--[[
    Looks
    What a piece of a window or menu can look like, and reading and writing lists of them. Bezel makes
    these lists, and Frames.lua puts them on the screen.

    A list goes from the back to the front. A piece can be inside another one (its Inside), and always
    comes right after it, along with anything else in there.
]]

local Icons = require("Framework.Icons")
local Images = require("Framework.Images")

local Looks = {}

Looks.STYLES = { "Dark", "Copper", "Faded", "Panel", "Upgrade", "Button", "Speech", "None" }
Looks.HAS_ORNAMENT = { Dark = true, Copper = true, Faded = true } -- the ones that start with it

-- The game's own text sizes, smallest first. Style is the ending of its name in the game.
Looks.SIZES = {
    { Style = "SS", Font = 11 }, { Style = "S", Font = 13 }, { Style = "M", Font = 15 }, { Style = "L", Font = 20 },
    { Style = "XL", Font = 25 }, { Style = "XXL", Font = 32 }, { Style = "XXXL", Font = 50 },
}
Looks.COLOURS = {
    "Game", "White", "Cream", "Parchment", "Gold", "Ochre", "Bronze", "Copper", "Muted", "Silver",
    "Red", "Crimson", "Orange", "BrightGreen", "Green", "Jade", "Aqua", "Blue", "Periwinkle", "Violet",
    "Coarse", "Common", "Fine", "Superior", "Perfect", "Peerless", -- gem quality
}

-- What the back and the glow can be: any of the text colours, with black in place of the text's own.
Looks.BACK_COLOURS = { "Black" }
for i = 2, #Looks.COLOURS do Looks.BACK_COLOURS[i] = Looks.COLOURS[i] end
Looks.ACROSS = { "None", "Left", "Centre", "Right" } -- what a piece can stay lined up with
Looks.DOWN = { "None", "Top", "Middle", "Bottom" }
Looks.ALIGNS = { "Left", "Centre", "Right" }
Looks.IMAGES = Images.NAMES
-- Their pictures are in Styles.lua.
Looks.GLOW_STYLES = { "Soft", "Bright" }

-- Smallest and biggest.
Looks.LIMITS = {
    FontSize = { 8, 120 },
    WrapWidth = { 0, 1800 },
    Width = { 40, 1800 },
    Height = { 30, 1000 },
    Padding = { 0, 200 },
    Backing = { 0, 100 },
    GlowStrength = { 0, 100 },
    IconSize = { 8, 400 },
    IconGap = { 0, 200 },
    ImageSize = { 40, 1800 },
    Opacity = { 10, 100 }, -- never fully gone, so nobody loses the frame
    Gap = { 0, 200 },
    X = { -100, 200 }, -- a piece inside another can go past the edge along with it
    Y = { -100, 200 },
    AtAcross = { -1000, 1000 },
    AtDown = { -1000, 1000 },
}

-- Everything a piece has, apart from what it's inside.
Looks.SETTINGS = { "Text", "FontSize", "TextColour", "TextAlign", "WrapWidth",
    "Style", "Ornament", "TitleLines", "FlipAcross", "FlipDown",
    "AutoSize", "Padding", "Width", "Height", "BackColour", "Backing",
    "GlowStyle", "GlowColour", "GlowStrength", "Opacity",
    "IconLeft", "IconRight", "IconSize", "IconColour", "IconGap",
    "Image", "ImageSize", "Across", "Down", "Gap", "X", "Y",
    "PercentAcross", "PercentDown", "AtAcross", "AtDown" }

-- How a new piece looks. Words is what it says.
function Looks.New(words)
    return {
        Text = words or "",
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
        Backing = 0, -- how solid that is, in percent
        GlowStyle = "Soft", -- a light over that, brightest in the middle
        GlowColour = "Gold",
        GlowStrength = 0, -- in percent
        IconLeft = "", -- beside the words: the end of its texture's name, or nothing for no icon
        IconRight = "",
        IconSize = 32,
        IconColour = "Cream",
        IconGap = 8, -- between it and the words
        Image = Images.NONE, -- a bigger picture, above the words
        ImageSize = 640, -- how wide it is
        Opacity = 100, -- the whole frame, in percent
        Across = "None", -- the side it stays at, of whatever it's in
        Down = "None",
        Gap = 10, -- how far from that side
        X = 50, Y = 50, -- where the middle of the frame is, in percent of the screen
        PercentAcross = false, -- whether it keeps its place in percent of whatever it's in, instead of staying put
        PercentDown = false,
        -- With those on, AtAcross and AtDown are where its middle is in there: 0 is the left or top, and 100 the right
        -- or bottom. They're nil until LiningUp has worked them out from X and Y.
    }
end

-- Where a piece is. The rest is how it looks.
local PLACE = { X = true, Y = true, Across = true, Down = true, Gap = true, PercentAcross = true, PercentDown = true }

-- On a piece nobody has changed yet, an image is all there is, so this takes off its frame and the words it came with.
function Looks.ClearIfNew(piece, words)
    for name, value in pairs(Looks.New(words)) do
        if not PLACE[name] and piece[name] ~= value then return end
    end
    piece.Text, piece.Style, piece.Ornament, piece.Padding = "", "None", false, 0
end

-- For when a piece is moved some other way, so they're worked out again.
function Looks.ForgetPercent(piece) piece.AtAcross, piece.AtDown = nil, nil end

local function Has(list, value)
    for _, item in ipairs(list) do if item == value then return true end end
    return false
end

-- Anything missing or wrong in the file goes back to the default.
local function IsFine(name, value, default)
    if type(value) ~= type(default) then return false end
    local limit = Looks.LIMITS[name]
    if limit then return value >= limit[1] and value <= limit[2] end
    if name == "Style" then return Has(Looks.STYLES, value) end
    if name == "BackColour" or name == "GlowColour" then return Has(Looks.BACK_COLOURS, value) end
    if name == "TextAlign" then return Has(Looks.ALIGNS, value) end
    if name == "Across" then return Has(Looks.ACROSS, value) end
    if name == "Down" then return Has(Looks.DOWN, value) end
    if name == "IconLeft" or name == "IconRight" then return value == "" or Icons.IsKnown(value) end
    if name == "IconColour" then return Has(Looks.BACK_COLOURS, value) end
    if name == "GlowStyle" then return Has(Looks.GLOW_STYLES, value) end
    if name == "Image" then return Has(Looks.IMAGES, value) end
    if name == "TextColour" then return Has(Looks.COLOURS, value) end
    return true
end

-- Which one it is in the list, counting from the back.
function Looks.NumberOf(list, piece)
    for i, other in ipairs(list) do if other == piece then return i end end
end

local function IsInside(piece, outer)
    while piece do
        piece = piece.Inside
        if piece == outer then return true end
    end
    return false
end

-- The numbers of a piece and the last thing inside it.
function Looks.GroupOf(list, piece)
    local first = Looks.NumberOf(list, piece)
    local last = first
    while list[last + 1] and IsInside(list[last + 1], piece) do last = last + 1 end
    return first, last
end

-- Everything inside a piece, however deep.
function Looks.InsideOf(list, piece)
    local first, last = Looks.GroupOf(list, piece)
    return { table.unpack(list, first + 1, last) }
end

-- The glow used to be a picture for the back, with the back's own colour and strength.
local function ReadOldGlow(saved, piece)
    if saved.Glow ~= "Soft" and saved.Glow ~= "Bright" then return end
    if piece.Backing == 0 or piece.BackColour == "Black" then return end -- it didn't show
    piece.GlowStyle, piece.GlowColour, piece.GlowStrength = saved.Glow, piece.BackColour, piece.Backing
    piece.Backing = 0
end

local function ReadPiece(saved, words)
    local piece = Looks.New(words)
    if type(saved) ~= "table" then return piece end
    for name, default in pairs(piece) do
        if IsFine(name, saved[name], default) then piece[name] = saved[name] end
    end
    for _, name in ipairs({ "AtAcross", "AtDown" }) do
        if IsFine(name, saved[name], 0) then piece[name] = saved[name] end
    end
    -- There used to be one icon, with a side.
    local old = saved.IconSide == "Right" and "IconRight" or "IconLeft"
    if IsFine(old, saved.Icon, "") then piece[old] = saved.Icon end
    ReadOldGlow(saved, piece)
    return piece
end

-- Makes pieces out of a saved list of them. Anything wrong goes back to the default. Words is what one says
-- if its own are missing.
function Looks.Read(list, words)
    local pieces = {}
    for i, saved in ipairs(list) do
        pieces[i] = ReadPiece(saved, words)
        -- It has to come right after what it's in, or after something else in there.
        local outer = type(saved) == "table" and pieces[saved.Inside]
        local before = pieces[i - 1]
        if outer and outer ~= pieces[i] and (outer == before or IsInside(before, outer)) then
            pieces[i].Inside = outer
        end
    end
    return pieces
end

-- A value as it's written in a file.
function Looks.Written(value)
    return math.type(value) == "float" and ("%.4f"):format(value) or ("%q"):format(value)
end

-- For the inside of a file's table. What a piece is in is written as its number in the list.
function Looks.Write(file, pieces)
    local numbers = {}
    file:write("    Pieces = {\n")
    for i, piece in ipairs(pieces) do
        numbers[piece] = i
        file:write("        {\n")
        for _, name in ipairs(Looks.SETTINGS) do
            if piece[name] ~= nil then
                file:write(("            %s = %s,\n"):format(name, Looks.Written(piece[name])))
            end
        end
        if numbers[piece.Inside] then file:write(("            Inside = %d,\n"):format(numbers[piece.Inside])) end
        file:write("        },\n")
    end
    file:write("    },\n")
end

function Looks.HasIcon(piece) return piece.IconLeft ~= "" or piece.IconRight ~= "" end

function Looks.HasImage(piece) return piece.Image ~= Images.NONE end

function Looks.HasWords(piece) return piece.Text:find("%S") ~= nil end

-- Which of the game's text styles is this piece's size, or nil if it's a custom one.
function Looks.TextStyle(piece)
    for _, size in ipairs(Looks.SIZES) do
        if size.Font == piece.FontSize then return size.Style end
    end
    return nil
end

return Looks

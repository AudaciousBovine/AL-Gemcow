--[[
    Look
    How the frame looks right now. It's kept in frame_look.lua, in the mod's folder, so it's the same
    after a restart. Delete that file to start fresh.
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
    WindowX = { 0, 100 },
    WindowY = { 0, 100 },
}

local SAVED = { "Text", "FontSize", "TextColour", "Style", "Ornament", "TitleLines", "AutoSize", "Padding",
    "Width", "Height", "BackColour", "Glow", "Backing", "Opacity", "X", "Y", "WindowX", "WindowY" }

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowBezel"
local SAVE_FILE = modFolder .. "/frame_look.lua"

local function Defaults()
    return {
        Text = Localization.Text("Frame.Text"),
        FontSize = 15,
        TextColour = "Game",
        Style = "Dark",
        Ornament = true, -- the diamond at the top
        TitleLines = false, -- a line with two diamonds on each side of the words
        AutoSize = true, -- the frame fits itself around the words
        Padding = 30, -- the space around the words, with Auto-Size on
        Width = 400,
        Height = 200,
        BackColour = "Black", -- what's behind the words
        Glow = "Soft", -- whether it fades toward the edges, like the game's
        Backing = 0, -- how solid that is, in percent
        Opacity = 100, -- the whole frame, in percent
        X = 50, Y = 50, -- where the middle of the frame is, in percent of the screen
        WindowX = 98, WindowY = 50, -- where the settings window's right side is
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

-- Everything goes back except where the settings window is, so it doesn't jump away from the mouse.
function Look.Reset()
    local before = Look.Now
    Look.Now = Defaults()
    if before then Look.Now.WindowX, Look.Now.WindowY = before.WindowX, before.WindowY end
end

function Look.Load()
    Look.Reset()
    local ok, saved = pcall(dofile, SAVE_FILE)
    if not ok or type(saved) ~= "table" then return end
    for name, default in pairs(Look.Now) do
        if IsFine(name, saved[name], default) then Look.Now[name] = saved[name] end
    end
    -- Saved when text sizes were only names.
    for _, size in ipairs(Look.SIZES) do
        if saved.TextSize == size.Style then Look.Now.FontSize = size.Font end
    end
    -- Saved before Auto-Size was added, so keep the size it had.
    if saved.AutoSize == nil and saved.Width then Look.Now.AutoSize = false end
end

function Look.Save()
    local file, problem = io.open(SAVE_FILE, "w")
    if not file then error(problem) end
    file:write("-- How the frame was left. Delete this file to start fresh.\nreturn {\n")
    for _, name in ipairs(SAVED) do
        local value = Look.Now[name]
        local written = math.type(value) == "float" and ("%.2f"):format(value) or ("%q"):format(value)
        file:write(("    %s = %s,\n"):format(name, written))
    end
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

-- Which of the game's text styles is this size, or nil if it's a custom one.
function Look.TextStyle()
    for _, size in ipairs(Look.SIZES) do
        if size.Font == Look.Now.FontSize then return size.Style end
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

--[[
    Selected Line
    The row on the ore box's bar that says how many ores are selected, and the keys for what you can do with them. It
    takes the place of the usual buttons. The number is drawn with the game's number icons. The game has a line for
    this that's all words, so that one gets hidden.

    - SelectedLine.Show(screen, count, parts) shows it on the ore box's screen, or changes what it says. Each part has
      its Keys, by their names in UE4SS, and either an Icon or the tag for its Words. Colour is for the icon.
    - SelectedLine.Take() takes it off.
]]

local Icons = require("Framework.Icons")
local Keycap = require("Framework.Keycap")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text
local TopBar = require("Framework.TopBar")

local SelectedLine = {}

local ROW, RANK = "Selected", 2 -- over the usual buttons
local SCALE, KEY_GAP, PART_GAP, END_GAP = 1.25, 6, 22, 16 -- after a key, between the parts, and at both ends
local ICON = 28

-- The icons are square with empty space on both sides, so they're moved closer together.
local DIGIT, FIRST_GAP, DIGIT_GAP = 36, -6, -12

local drawn -- what's on it, and where the number goes

function SelectedLine.Take()
    drawn = nil
    TopBar.Take(ROW)
end

local function DrawNumber(count)
    if drawn.Count == count then return end
    drawn.Count = count
    drawn.Number:ClearChildren()
    for digit in tostring(count):gmatch("%d") do
        local picture = Pieces.Picture(drawn.Bar, Icons.Path("Digit_" .. digit), TopBar.TEXT_COLOUR)
        local gap = drawn.Number:GetChildrenCount() == 0 and FIRST_GAP or DIGIT_GAP
        Pieces.NextInLine(drawn.Number, Pieces.InBox(drawn.Bar, picture, DIGIT, DIGIT), gap)
    end
end

local function Describe(parts)
    local words = {}
    for _, part in ipairs(parts) do
        words[#words + 1] = (part.Icon or part.Words) .. " " .. table.concat(part.Keys, "+")
    end
    return table.concat(words, ", ")
end

local function MakePart(bar, part)
    if not part.Icon then return Pieces.Text(State.Player(), Text(part.Words)) end
    local picture = Pieces.Picture(bar, Icons.Path(part.Icon), part.Colour or TopBar.TEXT_COLOUR)
    return Pieces.InBox(bar, picture, ICON, ICON)
end

local function Make(bar, parts)
    local line, number = Pieces.Plain("HorizontalBox", bar), Pieces.Plain("HorizontalBox", bar)
    Pieces.NextInLine(line, number, END_GAP)
    Pieces.NextInLine(line, Pieces.Text(State.Player(), Text("SelectedOres.Selected")), 0)
    for _, part in ipairs(parts) do
        Pieces.NextInLine(line, (Keycap.Line(bar, part.Keys, SCALE)), PART_GAP)
        Pieces.NextInLine(line, MakePart(bar, part), KEY_GAP)
    end
    Pieces.NextInLine(line, Pieces.Plain("Spacer", bar), END_GAP)
    line:SetVisibility(Pieces.CLICK_THROUGH)
    drawn = { Bar = bar, Number = number, Says = Describe(parts) }
    return line
end

function SelectedLine.Show(screen, count, parts)
    screen.Text_SelectionCount_0:SetVisibility(Pieces.HIDDEN) -- the game shows it again each time the number changes
    if not (drawn and drawn.Says == Describe(parts) and TopBar.Has(screen, ROW)) then
        TopBar.Put(screen, ROW, RANK, function(bar) return Make(bar, parts) end)
    end
    DrawNumber(count)
end

return SelectedLine

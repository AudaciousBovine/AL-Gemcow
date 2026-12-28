--[[
    Icon Row
    An icon with its value beside it, for the cards that show a save.

    IconRow(owner, row, look) is one. Row has an Icon, maybe a Value, and maybe a Colour for both. It can have More
    after that on the same line, such as different kinds of money, or the time after the day. Each of those has its own
    Icon and Value. Look has the Text, from Style.Text, and the Icon's size.

    A row can have an icon with no value, for what the ones after it have in common.
]]

local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local SPACE, NORMAL = Style.Space, Style.Colour.Icon

return function(owner, row, look)
    local line = Pieces.Plain("HorizontalBox", owner)
    local function Add(piece, gap) Pieces.NextInLine(line, piece, gap) end
    local function AddIcon(icon, gap)
        Add(Pieces.InBox(owner, Pieces.Picture(owner, icon, row.Colour or NORMAL), look.Icon, look.Icon), gap)
    end
    local function AddWords(words) Add(Pieces.Words(owner, words, look.Text, row.Colour or NORMAL), SPACE.Small) end
    AddIcon(row.Icon, 0)
    if row.Value then AddWords(row.Value) end
    for _, one in ipairs(row.More or {}) do
        AddIcon(one.Icon, SPACE.Medium)
        AddWords(one.Value)
    end
    return line
end

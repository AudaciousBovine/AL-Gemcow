--[[
    Keycap
    Puts keys at the left end of one of the game's buttons. Cap draws them.

    - Keycap.Put(button, keys, name, icon) shows the keys to press, by their names in UE4SS. Name is for a
      button whose own words are too long, and icon is one from Icons for a button that doesn't have any. Leave them out
      to keep the button's own. Gives back what Keycap.Take needs.
    - Keycap.Take(put) takes it all off again, and puts the button's own words back in the middle.
    - Keycap.AddIcon(button, icon, colour) only adds an icon, for a button without a key that's beside ones with icons.

    The words stay in the middle of the button. Ones that don't fit there use all the room beside the keys instead.
]]

local Cap = require("Framework.Cap")
local Icons = require("Framework.Icons")
local Pieces = require("Framework.Pieces")

local Keycap = {}

local GAP, PLUS_WIDTH = 3, 10
local BUTTON_EDGE, WORDS_EDGE = 8, 6 -- the space before the keys, and between them and the words
local WORDS_PADDING = { Left = 10, Top = 1, Right = 10, Bottom = 1 } -- what the game gives a button's words
local ICON_SIZE = 25 -- the same as the game's icons on an ore's buttons
local CANT_PRESS = 0.4 -- how solid it is on a greyed out button

-- The game keeps a button's words in a box that shrinks them to fit. Nil if an update has moved them.
local function WordsSlot(button)
    local box = button.WBP_GCMCText_1:GetParent():GetParent()
    return Pieces.IsReal(box) and Pieces.IsReal(box.Slot) and box.Slot or nil
end

-- How wide the button is, if the box it's in says so.
local function WidthOf(button)
    local box = button:GetParent()
    if not Pieces.IsReal(box) or box:GetClass():GetFName():ToString() ~= "SizeBox" then return nil end
    return box.bOverride_WidthOverride and box.WidthOverride or nil
end

-- Whether the words are small enough to go in the middle, with that much room kept free on both sides.
local function FitsInMiddle(button, side)
    local width = WidthOf(button)
    if not width then return true end
    local words = button.WBP_GCMCText_1:GetParent() -- with the button's icon, if it has one
    words:ForceLayoutPrepass()
    return words:GetDesiredSize().X <= width - side * 2
end

-- The game's button has a place for an icon after its words, hidden when it isn't used.
function Keycap.AddIcon(button, icon, colour)
    local place = button.NamedSlot
    local picture = Pieces.Picture(button, Icons.Path(icon), colour or Pieces.BRIGHT)
    place:SetContent(Pieces.InBox(button, picture, ICON_SIZE, ICON_SIZE))
    place:SetVisibility(Pieces.CLICK_THROUGH)
    return place
end

function Keycap.Put(button, keys, name, icon)
    local controller = button:GetOwningPlayer()
    local line, width = Pieces.Plain("HorizontalBox", button), 0
    local function Add(piece, pieceWidth)
        local gap = width > 0 and GAP or 0
        Pieces.NextInLine(line, piece, gap)
        width = width + gap + pieceWidth
    end
    for i, key in ipairs(keys) do
        if i > 1 then Add(Pieces.InBox(button, Cap.Word(controller, "+"), PLUS_WIDTH), PLUS_WIDTH) end
        Add(Cap.Make(controller, button, key))
    end
    line:SetVisibility(Pieces.CLICK_THROUGH)
    line:SetRenderOpacity(button.Button:GetIsEnabled() and 1 or CANT_PRESS)
    Pieces.Layer(button.Overlay_1, line, Pieces.LEFT, Pieces.MIDDLE, { Left = BUTTON_EDGE })

    local ownWords = name and button.Text:ToString()
    if name then Pieces.ChangeText(button.WBP_GCMCText_1, name) end
    local iconPlace = icon and Keycap.AddIcon(button, icon)
    local words = WordsSlot(button)
    if words then
        local side = BUTTON_EDGE + width + WORDS_EDGE
        words:SetPadding({ Left = side, Top = WORDS_PADDING.Top,
            Right = FitsInMiddle(button, side) and side or WORDS_PADDING.Right, Bottom = WORDS_PADDING.Bottom })
    end
    return { Line = line, Words = words, Button = button, OwnWords = ownWords, IconPlace = iconPlace }
end

function Keycap.Take(put)
    if Pieces.IsReal(put.Line) then put.Line:RemoveFromParent() end
    if Pieces.IsReal(put.Words) then put.Words:SetPadding(WORDS_PADDING) end
    if put.OwnWords and Pieces.IsReal(put.Button) then
        Pieces.ChangeText(put.Button.WBP_GCMCText_1, put.OwnWords)
    end
    if put.IconPlace and Pieces.IsReal(put.IconPlace) then put.IconPlace:SetVisibility(Pieces.HIDDEN) end
end

return Keycap

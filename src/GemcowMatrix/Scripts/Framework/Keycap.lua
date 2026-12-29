--[[
    Keycap
    Puts keys on the game's buttons and beside its words. Cap draws them.

    - Keycap.Put(button, keys, name, icon, scale) shows the keys to press, by their names in UE4SS. Name is for a
      button whose own words are too long, and icon is one from Icons for a button that doesn't have any. Leave them out
      to keep the button's own. Scale is for a big button, which needs bigger keys. Gives back what Keycap.Take needs.
    - Keycap.PutBefore(owner, words, keys) puts them right before some words that aren't on a button. Owner is the piece
      they're in, and words is a list of its texts, for one that swaps between them.
    - Keycap.PutAfter(owner, picture, keys) puts them right after a picture that's in a box of its own.
    - Keycap.Take(put) takes off what Put or PutBefore did, and puts the words back where they were.
    - Keycap.ShowInBox(box) puts one over the key in a box for changing a key, on the game's Keybinds page. Run it again
      when the box changes. While it's waiting for a key, or doesn't have one, the game's own words show instead.
    - Keycap.ForgetBoxes() is for when that page has closed.
    - Keycap.Line(owner, keys, scale) is only the keys, with a plus between them, and how wide that is.
    - Keycap.Words(owner, words, scale) is words in the same colour, to use instead of keys.
    - Keycap.NameOf(key) is a key's name, for in a sentence.
    - Keycap.AddIcon(button, icon, colour) only adds an icon, for a button without a key that's beside ones with icons.

    The words stay in the middle of the button. Ones that don't fit there use all the room beside the keys instead.
]]

local ByName = require("Framework.ByName")
local Cap = require("Framework.Cap")
local GameKeys = require("Framework.GameKeys")
local Icons = require("Framework.Icons")
local Pieces = require("Framework.Pieces")

local Keycap = {}

local GAP, PLUS_WIDTH = 3, 10
local BUTTON_EDGE, WORDS_EDGE = 8, 6 -- the space before the keys, and between them and the words
local WORDS_PADDING = { Left = 10, Top = 1, Right = 10, Bottom = 1 } -- what the game gives a button's words
local BESIDE_SCALE, BESIDE_GAP = 1.25, 8 -- for ones that aren't on a button, where the words are bigger
local NO_EDGES = { Left = 0, Top = 0, Right = 0, Bottom = 0 }
local ICON_SIZE = 25 -- the same as the game's icons on an ore's buttons
local BOX_SCALE = 1.5 -- for a key box, the same as on Gemcow Setting's page
local SEE_THROUGH = 2 -- hidden, but keeps its room, so there's still something to click
local CANT_PRESS = 0.4 -- how solid it is on a greyed out button

-- The game keeps a button's words in a box that shrinks them to fit. Nil if an update has moved them.
local function WordsSlot(button)
    local box = button.WBP_GCMCText_1:GetParent():GetParent()
    return Pieces.IsReal(box) and Pieces.IsReal(box.Slot) and box.Slot or nil
end

-- How wide the button is, if the box it's in says so. One that isn't in anything itself, like around the buttons for an
-- item, is stretched to fill wherever the game puts it, so what it says isn't true.
local function WidthOf(button)
    local box = button:GetParent()
    if not Pieces.IsReal(box) or ByName.ClassOf(box) ~= "SizeBox" then return nil end
    if not Pieces.IsReal(box.Slot) then return nil end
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

-- All the keys in a row, and how wide that is.
function Keycap.Line(owner, keys, scale)
    local controller = owner:GetOwningPlayer()
    local line, width = Pieces.Plain("HorizontalBox", owner), 0
    local function Add(piece, pieceWidth)
        local gap = width > 0 and GAP * scale or 0
        Pieces.NextInLine(line, piece, gap)
        width = width + gap + pieceWidth
    end
    for i, key in ipairs(keys) do
        if i > 1 then
            local plusWidth = PLUS_WIDTH * scale
            Add(Pieces.InBox(owner, Cap.Word(controller, "+", scale), plusWidth), plusWidth)
        end
        Add(Cap.Make(controller, owner, key, scale))
    end
    line:SetVisibility(Pieces.CLICK_THROUGH)
    return line, width
end

function Keycap.Words(owner, words, scale) return Cap.Word(owner:GetOwningPlayer(), words, scale) end

Keycap.NameOf = Cap.NameOf

-- The space on both sides of the words. In the middle of the button if they fit there, or else in the middle of what's
-- left beside the keys. The game moves something centred by the whole difference between its sides, not half of it, so
-- the difference is half as big here. Together they still leave just the room there is, so long words shrink to fit.
local function SidesOf(button, side)
    if FitsInMiddle(button, side) then return side, side end
    local both, difference = side + WORDS_PADDING.Right, (side - WORDS_PADDING.Right) / 2
    return (both + difference) / 2, (both - difference) / 2
end

function Keycap.Put(button, keys, name, icon, scale)
    local line, width = Keycap.Line(button, keys, scale or 1)
    line:SetRenderOpacity(button.Button:GetIsEnabled() and 1 or CANT_PRESS)
    Pieces.Layer(button.Overlay_1, line, Pieces.LEFT, Pieces.MIDDLE, { Left = BUTTON_EDGE })

    local ownWords = name and button.Text:ToString()
    if name then Pieces.ChangeText(button.WBP_GCMCText_1, name) end
    local iconPlace = icon and Keycap.AddIcon(button, icon)
    local words = WordsSlot(button)
    if words then
        local left, right = SidesOf(button, BUTTON_EDGE + width + WORDS_EDGE)
        words:SetPadding({ Left = left, Top = WORDS_PADDING.Top, Right = right, Bottom = WORDS_PADDING.Bottom })
    end
    return { Line = line, Words = words, Button = button, OwnWords = ownWords, IconPlace = iconPlace }
end

-- What the words are in, if there's room for more than one thing there. If not, they go in something that has room,
-- where they were.
local function OverlayAround(owner, text)
    local box = text:GetParent()
    if ByName.ClassOf(box) == "Overlay" then return box end
    local overlay = Pieces.Plain("Overlay", owner)
    Pieces.Layer(overlay, text, Pieces.FILL, Pieces.MIDDLE)
    box:SetContent(overlay)
    overlay.Slot:SetHorizontalAlignment(Pieces.FILL)
    overlay.Slot:SetVerticalAlignment(Pieces.FILL)
    return overlay
end

function Keycap.PutBefore(owner, words, keys)
    local line, width = Keycap.Line(owner, keys, BESIDE_SCALE)
    Pieces.Layer(OverlayAround(owner, words[1]), line, Pieces.LEFT, Pieces.MIDDLE)
    for _, text in ipairs(words) do
        text.Slot:SetPadding({ Left = width + BESIDE_GAP, Top = 0, Right = 0, Bottom = 0 })
    end
    return { Line = line, Beside = words }
end

local after = {} -- by the picture's address, the line it was put in

function Keycap.PutAfter(owner, picture, keys)
    local box = picture:GetParent()
    local known = after[picture:GetAddress()]
    if known and Pieces.IsReal(known) and box:GetParent():GetAddress() == known:GetAddress() then return end
    for address, line in pairs(after) do -- windows that have closed
        if not Pieces.IsReal(line) then after[address] = nil end
    end
    local both = Pieces.Plain("HorizontalBox", owner)
    local width, height = box.WidthOverride, box.HeightOverride
    Pieces.NextInLine(both, Pieces.InBox(owner, picture, width, height), 0)
    Pieces.NextInLine(both, Keycap.Line(owner, keys, BESIDE_SCALE), BESIDE_GAP)
    box:ClearWidthOverride()
    box:SetContent(both)
    after[picture:GetAddress()] = both
end

local inBoxes = {} -- by the box's full name: what holds its keycap, the keycap, and which key it is

-- The game only makes the part you can click as wide as the key's name, so this makes it as big as the whole box. Words
-- that are longer still shrink to fit. Gemcow Setting does the same in KeyRow, since it works without Matrix.
local function FillBox(box)
    local selector = box.InputKeySelector
    local fit = selector:GetParent()
    local whole = fit:GetParent()
    local room = Pieces.Plain("SizeBox", box)
    room:SetMinDesiredWidth(whole.WidthOverride)
    room:SetMinDesiredHeight(whole.HeightOverride)
    room:SetContent(selector)
    fit:SetContent(room)
    return fit, whole
end

-- The box keeps its place in the row, since the game finds its row and its reset button by that. Only what's inside
-- it moves.
local function HolderIn(box)
    local known = inBoxes[box:GetFullName()]
    local outer = box.InputKeySelector:GetParent():GetParent():GetParent()
    local isDone = known and Pieces.IsReal(known.Holder) and Pieces.IsReal(outer)
    if isDone and outer:GetAddress() == known.Holder:GetAddress() then return known end
    local fit, outside = FillBox(box)
    local holder = Pieces.Plain("Overlay", box)
    Pieces.Layer(holder, fit, Pieces.FILL, Pieces.FILL)
    outside:SetContent(holder)
    known = { Holder = holder }
    inBoxes[box:GetFullName()] = known
    return known
end

function Keycap.ShowInBox(box)
    local known, selector = HolderIn(box), box.InputKeySelector
    local key = selector.SelectedKey.Key.KeyName:ToString()
    if known.Key ~= key then
        if known.Cap then known.Cap:RemoveFromParent() end
        known.Cap, known.Key = nil, key
        if key ~= "None" then
            known.Cap = Cap.Make(box:GetOwningPlayer(), box, GameKeys.NameOf(key), BOX_SCALE)
            Pieces.Layer(known.Holder, known.Cap, Pieces.MIDDLE, Pieces.MIDDLE)
        end
    end
    local isShown = known.Cap ~= nil and selector:GetIsSelectingKey() ~= true
    if known.Cap then known.Cap:SetVisibility(isShown and Pieces.CLICK_THROUGH or Pieces.HIDDEN) end
    selector:SetTextBlockVisibility(isShown and SEE_THROUGH or Pieces.VISIBLE)
end

function Keycap.ForgetBoxes() inBoxes = {} end

function Keycap.Take(put)
    if Pieces.IsReal(put.Line) then put.Line:RemoveFromParent() end
    for _, text in ipairs(put.Beside or {}) do
        if Pieces.IsReal(text) then text.Slot:SetPadding(NO_EDGES) end
    end
    if Pieces.IsReal(put.Words) then put.Words:SetPadding(WORDS_PADDING) end
    if put.OwnWords and Pieces.IsReal(put.Button) then
        Pieces.ChangeText(put.Button.WBP_GCMCText_1, put.OwnWords)
    end
    if put.IconPlace and Pieces.IsReal(put.IconPlace) then put.IconPlace:SetVisibility(Pieces.HIDDEN) end
end

return Keycap

--[[
    Keycap
    Draws keys the way they look on a keyboard, and puts them at the left end of one of the game's buttons.

    - Keycap.Put(button, key) shows a key from a mod's config, such as "SPACE" or "SHIFT+R". Gives back what
      Keycap.Take needs.
    - Keycap.Take(put) takes it off again, and puts the button's words back in the middle.
]]

local Keys = require("Framework.Keys")
local Pieces = require("Framework.Pieces")
local Text = require("Framework.Localization").Text

local Keycap = {}

local HEIGHT, SPACE_WIDTH, SHIFT_WIDTH, LETTER_WIDTH = 20, 44, 44, 8
local LINE_WIDTH, LINE_HEIGHT, LINE_DROP = 20, 2, 4 -- the underscore on Space
local TOP_EDGE, BOTTOM_EDGE = 1, 3 -- thicker at the bottom, so it looks like it can be pressed
local GAP, PLUS_WIDTH = 3, 10
local BUTTON_EDGE, WORDS_EDGE = 8, 6 -- the space before the keys, and between them and the words
local WORDS_PADDING = { Left = 10, Top = 1, Right = 10, Bottom = 1 } -- what the game gives a button's words
local CANT_PRESS = 0.4 -- how solid it is on a greyed out button

local EDGE = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 } -- the same as the game's text
local FACE = { R = 0.02, G = 0.016, B = 0.012, A = 1.0 }

-- Keys whose name in UE4SS isn't what's on the key.
local DIGITS = { ZERO = "0", ONE = "1", TWO = "2", THREE = "3", FOUR = "4", FIVE = "5", SIX = "6", SEVEN = "7",
    EIGHT = "8", NINE = "9" }

local function NameOf(key)
    if DIGITS[key] then return DIGITS[key] end
    local words = key:gsub("_", " "):lower():gsub("(%a)(%a*)", function(first, rest) return first:upper() .. rest end)
    return words
end

-- The nearest size that's a whole number of pixels on this screen. A line of two and a bit pixels is drawn as two in
-- some places and three in others, so it would change thickness whenever the button moved.
local function WholePixels(owner, size)
    local scale = Pieces.LayoutLibrary():GetViewportScale(owner)
    if scale <= 0 then return size end
    return math.max(1, math.floor(size * scale + 0.5)) / scale
end

-- One key, with whatever's on it.
local function Cap(owner, content, width)
    local top, bottom = WholePixels(owner, TOP_EDGE), WholePixels(owner, BOTTOM_EDGE)
    local cap = Pieces.Plain("Overlay", owner)
    Pieces.Layer(cap, Pieces.Block(owner, EDGE), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(cap, Pieces.Block(owner, FACE), Pieces.FILL, Pieces.FILL,
        { Left = top, Top = top, Right = top, Bottom = bottom })
    Pieces.Layer(cap, content, Pieces.MIDDLE, Pieces.MIDDLE, { Bottom = bottom - top })
    return Pieces.InBox(owner, cap, WholePixels(owner, width), WholePixels(owner, HEIGHT))
end

local function Word(controller, words) return Pieces.Text(controller, words, "SS", EDGE) end

local function ShiftCap(controller, owner)
    return Cap(owner, Word(controller, Text("Keys.Shift")), SHIFT_WIDTH), SHIFT_WIDTH
end

local function KeyCap(controller, owner, key)
    if key == "SPACE" then
        local line = Pieces.InBox(owner, Pieces.Block(owner, EDGE), LINE_WIDTH, WholePixels(owner, LINE_HEIGHT))
        line:SetRenderTranslation({ X = 0, Y = LINE_DROP })
        return Cap(owner, line, SPACE_WIDTH), SPACE_WIDTH
    end
    local name = NameOf(key)
    local width = math.max(HEIGHT, #name * LETTER_WIDTH + LETTER_WIDTH)
    return Cap(owner, Word(controller, name), width), width
end

-- The game keeps a button's words in a box that shrinks them to fit. Nil if an update has moved them.
local function WordsSlot(button)
    local box = button.WBP_GCMCText_1:GetParent():GetParent()
    return Pieces.IsReal(box) and Pieces.IsReal(box.Slot) and box.Slot or nil
end

function Keycap.Put(button, key)
    local name, needsShift = Keys.Read(key)
    if not name then error(tostring(key) .. " isn't a key") end
    local controller = button:GetOwningPlayer()
    local line, width = Pieces.Plain("HorizontalBox", button), 0
    local function Add(piece, pieceWidth)
        local gap = width > 0 and GAP or 0
        Pieces.NextInLine(line, piece, gap)
        width = width + gap + pieceWidth
    end
    if needsShift then
        Add(ShiftCap(controller, button))
        Add(Pieces.InBox(button, Word(controller, "+"), PLUS_WIDTH), PLUS_WIDTH)
    end
    Add(KeyCap(controller, button, name))
    line:SetVisibility(Pieces.CLICK_THROUGH)
    line:SetRenderOpacity(button.Button:GetIsEnabled() and 1 or CANT_PRESS)
    Pieces.Layer(button.Overlay_1, line, Pieces.LEFT, Pieces.MIDDLE, { Left = BUTTON_EDGE })

    local words = WordsSlot(button)
    if words then
        local side = BUTTON_EDGE + width + WORDS_EDGE -- the same on both sides, so the words stay in the middle
        words:SetPadding({ Left = side, Top = WORDS_PADDING.Top, Right = side, Bottom = WORDS_PADDING.Bottom })
    end
    return { Line = line, Words = words }
end

function Keycap.Take(put)
    if Pieces.IsReal(put.Line) then put.Line:RemoveFromParent() end
    if Pieces.IsReal(put.Words) then put.Words:SetPadding(WORDS_PADDING) end
end

return Keycap

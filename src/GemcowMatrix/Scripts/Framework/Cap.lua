--[[
    Cap
    Draws a key the way it looks on a keyboard. Gemcow Settings uses this one too, so changing something here changes
    it there as well.

    - Cap.Make(controller, owner, key, scale) is one key, by its name in UE4SS. Gives back the piece and how wide it is.
      Scale is how many times bigger than on the game's small buttons. Leave it out for those.
    - For one that isn't bound to a key, that's only the word for it.
    - Cap.NameOf(key) is its name for in a sentence: its symbol if that's what's on it, or else plain words.
    - Cap.Word(controller, words) is text to go beside them.
]]

local GameKeys = require("Framework.GameKeys")
local Icons = require("Framework.Icons")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local Text = require("Framework.Localization").Text

local Cap = {}

local HEIGHT, WIDE, LETTER_WIDTH = 20, 44, 8 -- Space and the other wide keys are all the same
local LINE_WIDTH, LINE_HEIGHT, LINE_DROP = 20, 2, 4 -- the underscore on Space
local SIDES, ICON_GAP, END_GAP = 7, 5, 4 -- around an icon by itself, before one, and after one at the end of a key
local TOP_EDGE, BOTTOM_EDGE = 1, 3 -- thicker at the bottom, so it looks like it can be pressed

local EDGE = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 } -- the same as the game's text
local FACE = { R = 0.02, G = 0.016, B = 0.012, A = 1.0 }
local AS_DRAWN = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 } -- our own pictures already have their colours

-- What's on a key, for the ones that aren't just their name in UE4SS. Words are what it says, or Tag is one of
-- Matrix's own words. Icon comes after those, turned by Angle or flipped upside down, and Takes is how wide it looks. A
-- Blank key is a wide one with its icon at the right end. Bare is only the icon, without a key
-- around it. Ours is a picture from the Assets folder to use instead of Icon, if it can be loaded.
local ARROW, ARROW_SIZE, ARROW_WIDTH = "JewelryDesign_Arrow", 18, 11 -- the rest of its picture is empty
-- The game's pictures of a mouse, with one button lit up. The names of the side ones are the wrong way around: the
-- first has a 5 on it, and the second has a 4. They also light the wrong side button: 4 is the bottom one on most mice.
local MOUSE = "/Game/EasyInputPrompts/GraphicContent/MouseAndKeyboard/T_Keyboard_"
local OUR_MOUSE = "Glyphs/UI_Glyph_Mouse"
local MOUSE_SIZE, OUR_MOUSE_SIZE = 29, 27 -- so the mouse itself is as tall as a key, without its empty edges
local function Mouse(name, ours)
    return { Icon = MOUSE .. name, Size = MOUSE_SIZE, Ours = OUR_MOUSE .. ours, OurSize = OUR_MOUSE_SIZE, Bare = true }
end
local FACES = {
    LEFT_MOUSE_BUTTON = Mouse("LeftMouseButton", "Left"),
    RIGHT_MOUSE_BUTTON = Mouse("RightMouseButton", "Right"),
    MIDDLE_MOUSE_BUTTON = Mouse("MiddleMouseButton", "Middle"),
    XBUTTON_ONE = Mouse("ThumbMouseButton2", "4"),
    XBUTTON_TWO = Mouse("ThumbMouseButton", "5"),
    UP_ARROW = { Icon = ARROW, Size = ARROW_SIZE, Takes = ARROW_WIDTH },
    RIGHT_ARROW = { Icon = ARROW, Size = ARROW_SIZE, Takes = ARROW_WIDTH, Angle = 90 },
    DOWN_ARROW = { Icon = ARROW, Size = ARROW_SIZE, Takes = ARROW_WIDTH, Angle = 180 },
    LEFT_ARROW = { Icon = ARROW, Size = ARROW_SIZE, Takes = ARROW_WIDTH, Angle = 270 },
    BACKSPACE = { Icon = ARROW, Size = ARROW_SIZE, Takes = 14, Angle = 270, Blank = true },
    RETURN = { Icon = "T_ReturnIcon", Size = 20, Takes = 15, Flip = true, Blank = true }, -- has empty edges too
    HOME = { Icon = "House" },
    PAGE_UP = { Icon = "Direction_Up" },
    PAGE_DOWN = { Icon = "Direction_Down" },
    CAPS_LOCK = { Tag = "Keys.Caps", Icon = "PadLock" },
    ESCAPE = { Tag = "Keys.Escape" },
    -- Everything on the number pad has a # first.
    ADD = { Words = "#+" }, SUBTRACT = { Words = "#-" }, MULTIPLY = { Words = "#*" }, DIVIDE = { Words = "#/" },
    DECIMAL = { Words = "#." },
    -- UE4SS numbers these ones. This is where they are on a US keyboard.
    OEM_ONE = { Words = ";" }, OEM_TWO = { Words = "/" }, OEM_THREE = { Words = "`" }, OEM_FOUR = { Words = "[" },
    OEM_FIVE = { Words = "\\" }, OEM_SIX = { Words = "]" }, OEM_SEVEN = { Words = "'" }, OEM_PLUS = { Words = "=" },
    OEM_MINUS = { Words = "-" }, OEM_COMMA = { Words = "," }, OEM_PERIOD = { Words = "." },
}
local ICON_SIZE, MOST = 13, HEIGHT - 2 -- anything taller than a key's face would get squashed

local DIGITS = { "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", [0] = "ZERO" }
for digit, name in pairs(DIGITS) do
    FACES[name] = { Words = tostring(digit) }
    FACES["NUM_" .. name] = { Words = "#" .. digit }
end

-- Which side of the keyboard it's on is left out.
local HELD_FACES = {
    SHIFT = { Icon = ARROW, Size = ARROW_SIZE, Takes = ARROW_WIDTH, Blank = true },
    CONTROL = { Tag = "Keys.Control", Width = WIDE },
    ALT = { Tag = "Keys.Alt", Width = WIDE },
}

function Cap.NameOf(key)
    if FACES[key] and FACES[key].Words then return FACES[key].Words end
    local words = key:gsub("_", " "):lower():gsub("(%a)(%a*)", function(first, rest) return first:upper() .. rest end)
    return words
end

-- The game's text sizes, biggest first, by how much bigger they are than the one on the small buttons.
local TEXT_SIZES = { { "L", 1.8 }, { "M", 1.45 }, { "S", 1.18 } }

local function TextSize(scale)
    for _, size in ipairs(TEXT_SIZES) do
        if scale >= size[2] then return size[1] end
    end
    return "SS"
end

-- The nearest size that's a whole number of pixels on this screen. A line of two and a bit pixels is drawn as two in
-- some places and three in others, so it would change thickness whenever the button moved.
local function WholePixels(owner, size)
    local scale = Pieces.LayoutLibrary():GetViewportScale(owner)
    if scale <= 0 then return size end
    return math.max(1, math.floor(size * scale + 0.5)) / scale
end

-- One key, with whatever's on it. That goes in the middle, or at the right end with this much
-- space after it.
local function Draw(owner, content, width, scale, after)
    local top, bottom = WholePixels(owner, TOP_EDGE * scale), WholePixels(owner, BOTTOM_EDGE * scale)
    local cap = Pieces.Plain("Overlay", owner)
    Pieces.Layer(cap, Pieces.Block(owner, EDGE), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(cap, Pieces.Block(owner, FACE), Pieces.FILL, Pieces.FILL,
        { Left = top, Top = top, Right = top, Bottom = bottom })
    Pieces.Layer(cap, content, after and Pieces.RIGHT or Pieces.MIDDLE, Pieces.MIDDLE,
        { Right = (after or 0) * scale, Bottom = bottom - top })
    return Pieces.InBox(owner, cap, WholePixels(owner, width), WholePixels(owner, HEIGHT * scale))
end

-- Words in the same colour as the keys, such as the + between two of them.
function Cap.Word(controller, words, scale) return Pieces.Text(controller, words, TextSize(scale or 1), EDGE) end

-- One that's bigger than its room, because of its empty edges, is made bigger as it's drawn.
local function Icon(owner, face, scale)
    local path = face.Icon:find("^/") and face.Icon or Icons.Path(face.Icon)
    local ours = face.Ours and Picture.Load(owner, face.Ours)
    local picture = Pieces.Picture(owner, ours or path, ours and AS_DRAWN or EDGE)
    if face.Angle then picture:SetRenderTransformAngle(face.Angle) end
    local size = ours and face.OurSize or face.Size or ICON_SIZE
    local room = math.min(size, face.Bare and HEIGHT or MOST)
    local bigger = size / room
    if face.Flip or bigger > 1 then picture:SetRenderScale({ X = bigger, Y = face.Flip and -bigger or bigger }) end
    local onScreen = WholePixels(owner, room * scale)
    return Pieces.InBox(owner, picture, onScreen, onScreen), face.Takes or size
end

function Cap.Make(controller, owner, key, scale)
    scale = scale or 1
    if key == "SPACE" then
        local width = WIDE * scale
        local line = Pieces.InBox(owner, Pieces.Block(owner, EDGE), LINE_WIDTH * scale,
            WholePixels(owner, LINE_HEIGHT * scale))
        line:SetRenderTranslation({ X = 0, Y = LINE_DROP * scale })
        return Draw(owner, line, width, scale), width
    end
    if key == GameKeys.UNBOUND then
        local words = Text("Keybinds.Unbound")
        return Cap.Word(controller, words, scale), #words * LETTER_WIDTH * scale
    end
    local face = HELD_FACES[GameKeys.Modifier(key) or ""] or FACES[key] or { Words = Cap.NameOf(key) }
    local words = face.Tag and Text(face.Tag) or face.Words
    local width = words and (face.Width or #words * LETTER_WIDTH + LETTER_WIDTH) or 0
    local content = words and Cap.Word(controller, words, scale)
    if face.Icon then
        local icon, size = Icon(owner, face, scale)
        if face.Bare then return icon, HEIGHT * scale end
        if content then
            local line = Pieces.Plain("HorizontalBox", owner)
            Pieces.NextInLine(line, content, 0)
            Pieces.NextInLine(line, icon, ICON_GAP * scale)
            content, width = line, width + ICON_GAP + size
        else
            content, width = icon, face.Blank and WIDE or size + SIDES
        end
    end
    width = math.max(HEIGHT, width) * scale
    local empty = face.Blank and (math.min(face.Size, MOST) - face.Takes) / 2 -- the picture's own edge
    return Draw(owner, content, width, scale, empty and END_GAP - empty), width
end

return Cap

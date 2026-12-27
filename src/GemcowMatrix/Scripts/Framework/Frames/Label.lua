--[[
    Label
    The words on a piece, with their icons and title lines, and an image above them. Part of Frames.
]]

local Colours = require("Framework.Frames.Colours")
local Icons = require("Framework.Icons")
local Images = require("Framework.Images")
local Looks = require("Framework.Looks")
local Pieces = require("Framework.Pieces")
local Words = require("Framework.Words")

local Label = {}

-- For each alignment: the side of the frame, and the game's number for the lines.
Label.ALIGN = {
    Left = { Side = Pieces.LEFT, Justify = 0 },
    Centre = { Side = Pieces.MIDDLE, Justify = 1 },
    Right = { Side = Pieces.RIGHT, Justify = 2 },
}
local ICON_IN_TEXT, SPACE = 1.5, 0.28 -- compared to the font size
local LINE_PICTURE = "/Game/AGCMC/UIMisc/Texture/T_GCMCTitleDeco"
local LINE_COLOUR = { R = 1.0, G = 0.847, B = 0.533, A = 0.5 } -- the game's own
local LINE_WIDTH, LINE_HEIGHT, LINE_GAP = 100, 20, 14 -- at the game's title size
local TITLE_SIZE = 25
local KEEP_SHAPE = 2 -- the engine's number for as big as fits, without stretching

local log = function() end

function Label.Start(writeLog) log = writeLog end

-- The game squashes a box that doesn't fit, so the icon is in one that keeps its shape and makes all of it smaller.
-- Nil if there isn't one, or it can't be loaded.
function Label.Icon(window, controller, look, name, size)
    if name == "" then return nil end
    local picture = Icons.Picture(window, name)
    if not picture then return nil end -- its mod isn't there anymore
    local ok, icon = pcall(Pieces.Picture, window, picture, Colours.Of(look.IconColour, controller) or Colours.WHITE)
    if not ok then
        log("The icon " .. name .. " couldn't be shown: " .. tostring(icon))
        return nil
    end
    local shape = Pieces.Plain("ScaleBox", window)
    shape:SetStretch(KEEP_SHAPE)
    shape:AddChild(icon)
    return Pieces.InBox(window, shape, size, size)
end

-- The words, with any icons that are in them. Texts gets each of the game's texts that were used.
local function MakeWords(window, controller, look, texts)
    local style, colour = Looks.TextStyle(look) or "M", Colours.Of(look.TextColour, controller)
    local align, wrap = Label.ALIGN[look.TextAlign], look.WrapWidth
    local function Text(words, justify, wrapAt)
        texts[#texts + 1] = Pieces.Text(controller, words, style, colour, justify, wrapAt)
        return texts[#texts]
    end
    if not Words.HasIcons(look.Text) then return Text(Words.Shown(look.Text), align.Justify, wrap) end

    local size, space = look.FontSize * ICON_IN_TEXT, look.FontSize * SPACE
    -- Adds each part to a box, and gives back the first one's slot.
    local function Fill(parts, addTo)
        local firstSlot
        for _, part in ipairs(parts) do
            local content = part.Text and Text(part.Text)
                or part.Icon and Label.Icon(window, controller, look, part.Icon, size)
            if content then
                local slot = addTo(content)
                slot:SetVerticalAlignment(Pieces.MIDDLE)
                slot:SetPadding({ Left = 0, Top = 0, Right = part.SpaceAfter and space or 0, Bottom = 0 })
                firstSlot = firstSlot or slot
            end
        end
        return firstSlot
    end

    if wrap > 0 then
        local box = Pieces.Plain("WrapBox", window)
        box.bExplicitWrapSize = true
        box.WrapSize = wrap
        box.HorizontalAlignment = align.Side
        for i, parts in ipairs(Words.Split(look.Text, true)) do
            local slot = Fill(parts, function(content) return box:AddChildToWrapBox(content) end)
            if i > 1 and slot then slot:SetNewLine(true) end
        end
        return box
    end
    local column = Pieces.Plain("VerticalBox", window)
    for _, parts in ipairs(Words.Split(look.Text)) do
        local line = Pieces.Plain("HorizontalBox", window)
        Fill(parts, function(content) return line:AddChildToHorizontalBox(content) end)
        column:AddChildToVerticalBox(line):SetHorizontalAlignment(align.Side)
    end
    return column
end

-- The words by themselves, or with an icon on either side. With no words, it's only the icons.
local function WithIcons(text, window, controller, look)
    if not Looks.HasIcon(look) then return text end
    local row = Pieces.Plain("HorizontalBox", window)
    local isFirst = true
    local function Add(content)
        if not content then return end
        local slot = row:AddChildToHorizontalBox(content)
        slot:SetVerticalAlignment(Pieces.MIDDLE)
        slot:SetPadding({ Left = isFirst and 0 or look.IconGap, Top = 0, Right = 0, Bottom = 0 })
        isFirst = false
    end
    Add(Label.Icon(window, controller, look, look.IconLeft, look.IconSize))
    if Looks.HasWords(look) then Add(text) end
    Add(Label.Icon(window, controller, look, look.IconRight, look.IconSize))
    return row
end

-- The words by themselves, or with a title line on each side. The lines grow with the words.
local function WithTitleLines(text, window, look)
    if not look.TitleLines then return text end
    local scale = look.FontSize / TITLE_SIZE
    local row = Pieces.Plain("HorizontalBox", window)
    local function Add(content, gap)
        local slot = row:AddChildToHorizontalBox(content)
        slot:SetVerticalAlignment(Pieces.MIDDLE)
        slot:SetPadding({ Left = gap, Top = 0, Right = gap, Bottom = 0 })
    end
    local function Line(angle)
        local line = Pieces.Picture(window, LINE_PICTURE, LINE_COLOUR)
        line:SetRenderTransformAngle(angle)
        return Pieces.InBox(window, line, LINE_WIDTH * scale, LINE_HEIGHT * scale)
    end
    Add(Line(0), 0)
    Add(text, LINE_GAP * scale)
    Add(Line(180), 0)
    return row
end

-- The rest by itself, or under an image. With nothing else on the piece, it's only the image.
local function WithImage(rest, window, look)
    if not Looks.HasImage(look) then return rest end
    local ok, picture = pcall(Pieces.Picture, window, Images.Path(look.Image), Colours.WHITE)
    if not ok then
        log("The image " .. look.Image .. " couldn't be shown: " .. tostring(picture))
        return rest
    end
    local image = Pieces.InBox(window, picture, look.ImageSize, Images.Height(look.Image, look.ImageSize))
    if not (Looks.HasWords(look) or Looks.HasIcon(look)) then return image end
    local column, side = Pieces.Plain("VerticalBox", window), Label.ALIGN[look.TextAlign].Side
    for _, content in ipairs({ image, rest }) do
        column:AddChildToVerticalBox(content):SetHorizontalAlignment(side)
    end
    return column
end

-- All of it. Also gives back each of the game's texts that are in it.
function Label.Make(window, controller, look)
    local texts = {}
    local words = WithIcons(MakeWords(window, controller, look, texts), window, controller, look)
    return WithImage(WithTitleLines(words, window, look), window, look), texts
end

return Label

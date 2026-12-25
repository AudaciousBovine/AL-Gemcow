--[[
    Frames
    Puts pieces on the screen, from a list of how they look (see Looks.lua). Each one is one of the game's own
    windows, with words inside.

    Frames.New(set) handles one list, and set.Pieces is that list. The rest is for editing them, like Bezel
    does: set.Now is the picked one, and set.Save runs after one is dragged.
]]

local Dragging = require("Framework.Dragging")
local Icons = require("Framework.Icons")
local Looks = require("Framework.Looks")
local Pieces = require("Framework.Pieces")
local Words = require("Framework.Words")

local Frames = {}

local IsReal = Pieces.IsReal
local LAYER = 10 -- the game's menus are on 2. The first piece is one above this.
local WINDOW_STYLES = { Dark = 0, Copper = 1 } -- the game's own numbers. The rest are put together here.

-- Pictures the game puts behind its own names, bright in the middle and dark at the edges.
local GLOWS = {
    Soft = "/Game/AGCMC/UIMisc/Texture/T_GFCenterGradient", -- gem names
    Bright = "/Game/AGCMC/UIMisc/Texture/T_GFWindow_CenterGradient", -- commissions
}

-- How far the backing stays from the edges, so it meets the lines without covering them.
local EDGES = {
    Dark = { Left = 0, Top = 0, Right = 0, Bottom = 3 },
    Copper = { Left = 17, Top = 7, Right = 17, Bottom = 17 },
    Panel = { Left = 8, Top = 8, Right = 8, Bottom = 8 },
    Upgrade = { Left = 8, Top = 8, Right = 8, Bottom = 8 },
    Button = { Left = 6, Top = 6, Right = 6, Bottom = 6 },
    Speech = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
    None = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
}

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local CLEAR = { R = 0.0, G = 0.0, B = 0.0, A = 0.0 }
local SPEECH_BLACK = { R = 0.0, G = 0.0, B = 0.0, A = 0.85 } -- these four are the game's own
local TAIL_SIZE = 60
local PICKED_COLOUR = { R = 0.0, G = 1.0, B = 0.846, A = 1.0 } -- the line around the picked piece
local PICKED_LINE = 2
local LINE_COLOUR = { R = 1.0, G = 0.847, B = 0.533, A = 0.5 }
local DIAMOND_COLOUR = { R = 0.706, G = 0.58, B = 0.478, A = 1.0 }
local TAIL_ACROSS, TAIL_OVERLAP = 30, 8
local DIAMOND_SIZE, DIAMOND_EDGE, DIAMOND_ROOM = 23, 25, 40
-- For each alignment: the side of the frame, and the game's number for the lines.
local ALIGN = {
    Left = { Side = Pieces.LEFT, Justify = 0 },
    Centre = { Side = Pieces.MIDDLE, Justify = 1 },
    Right = { Side = Pieces.RIGHT, Justify = 2 },
}
local ICON_IN_TEXT, SPACE = 1.5, 0.28 -- compared to the font size
local SMALL_ICON, SMALL_ICON_EDGE = 20, 14
local SMALL_DIAMOND, SMALL_DIAMOND_EDGE = 12, 10 -- for the little previews

-- The game's window has empty space around it, so in a preview it's stretched past the edges by this much
-- to fill the row.
local STRETCH = {
    Dark = { Left = 0, Top = -9, Right = 0, Bottom = -2 },
    Copper = { Left = -3, Top = -3, Right = -3, Bottom = -3 },
}

-- How far the colour stays from a preview's edges. Copper's is inside its rails.
local SMALL_EDGE = { Left = 3, Top = 3, Right = 3, Bottom = 3 }
local SMALL_EDGES = { Copper = { Left = 14, Top = 9, Right = 14, Bottom = 9 } }
local LINE_WIDTH, LINE_HEIGHT, LINE_GAP = 100, 20, 14 -- at the game's title size
local TITLE_SIZE = 25

local SMALLEST_MOVE = 0.05 -- in percent of the screen, about a pixel
local MIDDLE_OF_IT = { X = 0.5, Y = 0.5 }

-- Mostly the game's own colours, with where they're from. "Game" isn't here, since that one leaves the
-- text's own colour alone.
local COLOURS = {
    Black = { R = 0.0, G = 0.0, B = 0.0, A = 1.0 }, -- only for behind the words
    White = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 },
    Cream = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 }, -- commission icons
    Parchment = { R = 0.749, G = 0.681, B = 0.584, A = 1.0 }, -- commission descriptions
    Gold = { R = 1.0, G = 0.62, B = 0.2, A = 1.0 }, -- the Commissions Bar's reserved gems
    Ochre = { R = 0.44, G = 0.29, B = 0.042, A = 1.0 }, -- ore commissions, measured from a screenshot
    Bronze = { R = 0.439, G = 0.31, B = 0.2, A = 1.0 }, -- button icons
    Copper = { R = 0.72, G = 0.3, B = 0.13, A = 1.0 },
    Muted = { R = 0.294, G = 0.237, B = 0.16, A = 1.0 }, -- small headings
    Silver = { R = 0.6, G = 0.65, B = 0.7, A = 1.0 },
    Red = { R = 1.0, G = 0.18, B = 0.12, A = 1.0 }, -- the severe awareness flash
    Crimson = { R = 0.78, G = 0.0, B = 0.055, A = 1.0 }, -- the last awareness level
    Orange = { R = 1.0, G = 0.115, B = 0.0, A = 1.0 }, -- awareness going up
    BrightGreen = { R = 0.25, G = 0.9, B = 0.32, A = 1.0 }, -- ticks
    Green = { R = 0.036, G = 0.26, B = 0.108, A = 1.0 }, -- commission cards
    Jade = { R = 0.0, G = 0.707, B = 0.308, A = 1.0 }, -- ability and license upgrades
    Aqua = { R = 0.0, G = 1.0, B = 0.846, A = 1.0 }, -- what a buyer wants
    Blue = { R = 0.0, G = 0.35, B = 0.718, A = 1.0 }, -- the corruption detector
    Periwinkle = { R = 0.225, G = 0.338, B = 1.0, A = 1.0 }, -- auctions
    Violet = { R = 0.199, G = 0.167, B = 0.594, A = 1.0 }, -- the head loupe
}

-- The game's numbers for gem quality. It works these colours out itself, so they're asked for once.
local GAME_LIBRARY = "/Game/AGCMC/Misc/FunctionLibraryGCMC.Default__FunctionLibraryGCMC_C"
local QUALITIES = { Coarse = 1, Common = 2, Fine = 3, Superior = 4, Perfect = 5, Peerless = 6 }

local log = function() end

-- Nil means the text's own colour.
function Frames.Colour(name, controller)
    if QUALITIES[name] and COLOURS[name] == nil then
        COLOURS[name] = false -- so one that can't be read is only tried once
        local ok, problem = pcall(function()
            local colour = Pieces.Class(GAME_LIBRARY):GetMineralQualityColor(QUALITIES[name], controller)
            COLOURS[name] = { R = colour.R, G = colour.G, B = colour.B, A = 1.0 }
            log(("%s quality is R %.3f, G %.3f, B %.3f."):format(name, colour.R, colour.G, colour.B))
        end)
        if not ok then
            COLOURS[name] = false
            log("Reading the " .. name .. " quality colour didn't work: " .. tostring(problem))
        end
    end
    return COLOURS[name] or nil
end

function Frames.Start(writeLog) log = writeLog end

local function IsUp(piece) return piece ~= nil and IsReal(piece.Frame) and piece.Frame:IsInViewport() end

-- Mirrors the whole frame, then mirrors the words back so they still read normally. The blur is
-- mirrored back too, since it's only there to blur what's behind it.
local function Flip(piece, look)
    local scale = { X = look.FlipAcross and -1 or 1, Y = look.FlipDown and -1 or 1 }
    piece.Frame:SetRenderScale(scale)
    piece.Label:SetRenderScale(scale)
    piece.Frame.BackgroundBlur_37:SetRenderScale(scale)
end

-- The game's window has this much empty space above what's in it, so the middle of what you see isn't
-- quite the middle of the window.
local SPACE_ABOVE = 10

-- Hides the game's window, so only what's put on it shows.
local function ClearWindow(window)
    window["Border Brush Color"] = CLEAR
    window.Border_44:SetBrushColor(CLEAR)
    window.BackgroundBlur_37:SetVisibility(Pieces.HIDDEN)
end

-- What goes behind the backing.
local function AddBase(inside, window, controller, style)
    if style == "Button" then
        local button = Pieces.Button(controller)
        button:SetVisibility(Pieces.CLICK_THROUGH)
        Pieces.Layer(inside, Pieces.InBox(window, button, 1, 1), Pieces.FILL, Pieces.FILL)
    elseif style == "Speech" then
        Pieces.Layer(inside, Pieces.Block(window, SPEECH_BLACK), Pieces.FILL, Pieces.FILL)
        local tail = Pieces.Picture(window, TEXTURES .. "T_BubbleEnd", SPEECH_BLACK)
        tail:SetRenderTranslation({ X = TAIL_ACROSS, Y = TAIL_SIZE - TAIL_OVERLAP }) -- hangs off the bottom
        Pieces.Layer(inside, Pieces.InBox(window, tail, TAIL_SIZE, TAIL_SIZE), Pieces.LEFT, Pieces.DOWN)
    end
end

-- What goes over it.
local function AddLines(inside, window, controller, style, diamondSize, diamondEdge)
    if style ~= "Panel" and style ~= "Upgrade" then return end
    Pieces.Layer(inside, Pieces.Notched(controller), Pieces.FILL, Pieces.FILL)
    if style ~= "Upgrade" then return end
    for _, side in ipairs({ Pieces.LEFT, Pieces.RIGHT }) do
        local diamond = Pieces.Picture(window, TEXTURES .. "GFWindow_Rec2", DIAMOND_COLOUR)
        Pieces.Layer(inside, Pieces.InBox(window, diamond, diamondSize, diamondSize), side, Pieces.MIDDLE,
            { Left = diamondEdge, Right = diamondEdge })
    end
end

-- Nil if there isn't one, or it can't be loaded.
local function MakeIcon(window, controller, look, name, size)
    if name == "" then return nil end
    local ok, icon = pcall(Pieces.Picture, window, Icons.Path(name),
        Frames.Colour(look.IconColour, controller) or COLOURS.White)
    if ok then return Pieces.InBox(window, icon, size, size) end
    log("The icon " .. name .. " couldn't be shown: " .. tostring(icon))
    return nil
end

-- The words, with any icons that are in them. Texts gets each of the game's texts that were used.
local function MakeWords(window, controller, look, texts)
    local style, colour = Looks.TextStyle(look) or "M", Frames.Colour(look.TextColour, controller)
    local align, wrap = ALIGN[look.TextAlign], look.WrapWidth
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
                or part.Icon and MakeIcon(window, controller, look, part.Icon, size)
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
    Add(MakeIcon(window, controller, look, look.IconLeft, look.IconSize))
    if Looks.HasWords(look) then Add(text) end
    Add(MakeIcon(window, controller, look, look.IconRight, look.IconSize))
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
        local line = Pieces.Picture(window, TEXTURES .. "T_GCMCTitleDeco", LINE_COLOUR)
        line:SetRenderTransformAngle(angle)
        return Pieces.InBox(window, line, LINE_WIDTH * scale, LINE_HEIGHT * scale)
    end
    Add(Line(0), 0)
    Add(text, LINE_GAP * scale)
    Add(Line(180), 0)
    return row
end

-- Four thin lines around the edges, hidden until the piece is picked.
local function AddOutline(inside, window)
    local lines = {}
    local function Line(across, down, width, height)
        local line = Pieces.InBox(window, Pieces.Block(window, PICKED_COLOUR), width, height)
        line:SetVisibility(Pieces.HIDDEN)
        Pieces.Layer(inside, line, across, down)
        lines[#lines + 1] = line
    end
    Line(Pieces.FILL, Pieces.UP, nil, PICKED_LINE)
    Line(Pieces.FILL, Pieces.DOWN, nil, PICKED_LINE)
    Line(Pieces.LEFT, Pieces.FILL, PICKED_LINE, nil)
    Line(Pieces.RIGHT, Pieces.FILL, PICKED_LINE, nil)
    return lines
end

local function MakeBacking(window, look)
    local backing = Pieces.Block(window, COLOURS.Black)
    if GLOWS[look.Glow] then backing:SetBrushFromTexture(Pieces.Load(GLOWS[look.Glow]), false) end
    return backing
end

-- A small version of a piece for the list of layers, with its style and colours. It fills whatever it's
-- put in, and always shows clearly, even if the real one is see-through.
function Frames.Preview(owner, controller, look, name)
    local inside = Pieces.Plain("Overlay", owner)
    local windowStyle = WINDOW_STYLES[look.Style]
    if windowStyle then
        local window = Pieces.Window(controller)
        window.ShowRec = false
        window:SetWindowStyle(windowStyle)
        window.Image_Rec:SetVisibility(Pieces.HIDDEN)
        window:SetVisibility(Pieces.CLICK_THROUGH)
        Pieces.Layer(inside, window, Pieces.FILL, Pieces.FILL, STRETCH[look.Style])
    elseif look.Style == "Speech" then
        Pieces.Layer(inside, Pieces.Block(owner, SPEECH_BLACK), Pieces.FILL, Pieces.FILL) -- no room for the tail
    else
        AddBase(inside, owner, controller, look.Style)
    end
    local backing = MakeBacking(owner, look)
    backing:SetColorAndOpacity(Frames.Colour(look.BackColour, controller) or COLOURS.Black)
    backing:SetRenderOpacity(look.Backing / 100)
    Pieces.Layer(inside, backing, Pieces.FILL, Pieces.FILL, SMALL_EDGES[look.Style] or SMALL_EDGE)
    AddLines(inside, owner, controller, look.Style, SMALL_DIAMOND, SMALL_DIAMOND_EDGE)
    Pieces.Layer(inside, Pieces.Text(controller, name, "S", Frames.Colour(look.TextColour, controller)),
        Pieces.MIDDLE, Pieces.MIDDLE)
    local function AddIcon(icon, side, edges)
        local isAlone = name == "" and (look.IconLeft == "" or look.IconRight == "")
        icon = MakeIcon(owner, controller, look, icon, SMALL_ICON)
        if not icon then return end
        Pieces.Layer(inside, icon, isAlone and Pieces.MIDDLE or side, Pieces.MIDDLE, not isAlone and edges or nil)
    end
    AddIcon(look.IconLeft, Pieces.LEFT, { Left = SMALL_ICON_EDGE })
    AddIcon(look.IconRight, Pieces.RIGHT, { Right = SMALL_ICON_EDGE })
    return inside
end

function Frames.New(set)
    local board = setmetatable({}, { __index = Frames })
    local shown = {} -- what's on the screen for each piece, found by its look
    local player
    local canDrag = false

    function board.AreShown()
        for _, piece in pairs(shown) do if IsUp(piece) then return true end end
        return false
    end

    local function TakeDown(look)
        local piece = shown[look]
        if piece and IsReal(piece.Frame) then piece.Frame:RemoveFromParent() end
        shown[look] = nil
    end

    function board.Hide()
        for _, piece in pairs(shown) do
            if IsReal(piece.Frame) then piece.Frame:RemoveFromParent() end
        end
        shown, player = {}, nil
    end

    -- Moves a piece, and everything inside it by just as much.
    local function MoveTo(look, x, y)
        local acrossBy, downBy = x - look.X, y - look.Y
        look.X, look.Y = x, y
        if acrossBy == 0 and downBy == 0 then return end
        for _, inner in ipairs(Looks.InsideOf(set.Pieces, look)) do
            inner.X, inner.Y = inner.X + acrossBy, inner.Y + downBy
            if IsUp(shown[inner]) then Dragging.Put(shown[inner].Frame, player, MIDDLE_OF_IT, inner.X, inner.Y) end
        end
    end

    -- Puts a piece at a spot, along with everything inside it. On its own it stays on the screen, but inside
    -- another piece it goes wherever that one does.
    local function Settle(look, x, y)
        local frame = shown[look].Frame
        if look.Inside then
            Dragging.Put(frame, player, MIDDLE_OF_IT, x, y)
            MoveTo(look, x, y)
        else
            MoveTo(look, Dragging.Place(frame, player, MIDDLE_OF_IT, x, y))
        end
    end

    -- Lining up ----------------------------------------------------------------
    -- These are in the same units as the width and height.

    -- The middle of what you see of a piece, and how big it is.
    local function Body(look)
        local screenWidth, screenHeight = Dragging.ScreenSize(player)
        local box = shown[look].Box
        box:ForceLayoutPrepass()
        local size = box:GetDesiredSize()
        local lower = look.FlipDown and -SPACE_ABOVE / 2 or SPACE_ABOVE / 2
        return { X = look.X / 100 * screenWidth, Y = look.Y / 100 * screenHeight + lower,
            Width = size.X, Height = size.Y, Lower = lower }
    end

    -- The same for whatever a piece is inside, which is the screen if it isn't in another piece. Edges is how
    -- far in its lines are.
    local function OuterBody(look)
        local outer = look.Inside
        if outer then
            local body, edges = Body(outer), EDGES[outer.Style]
            body.Edges = outer.FlipDown and
                { Left = edges.Left, Top = edges.Bottom, Right = edges.Right, Bottom = edges.Top } or edges
            return body
        end
        local width, height = Dragging.ScreenSize(player)
        return { X = width / 2, Y = height / 2, Width = width, Height = height, Edges = EDGES.None }
    end

    local function CanMeasure(look) return IsUp(shown[look]) and (not look.Inside or IsUp(shown[look.Inside])) end

    -- Moves a piece that far from the middle of whatever it's in. Either one can be nil to leave it alone.
    local function SetOffset(look, body, outer, x, y)
        local width, height = Dragging.ScreenSize(player)
        Settle(look, x and (outer.X + x) / width * 100 or look.X,
            y and (outer.Y + y - body.Lower) / height * 100 or look.Y)
    end

    -- Puts a piece back at the sides it stays at, or leaves it where it is if there aren't any.
    local function LineUp(look)
        if not CanMeasure(look) then
            Settle(look, look.X, look.Y)
            return
        end
        local body, outer = Body(look), OuterBody(look)
        local spareAcross, spareDown = (outer.Width - body.Width) / 2, (outer.Height - body.Height) / 2
        local x = ({ Left = outer.Edges.Left + look.Gap - spareAcross, Centre = 0,
            Right = spareAcross - outer.Edges.Right - look.Gap })[look.Across]
        local y = ({ Top = outer.Edges.Top + look.Gap - spareDown, Middle = 0,
            Bottom = spareDown - outer.Edges.Bottom - look.Gap })[look.Down]
        SetOffset(look, body, outer, x, y)
    end

    -- How far the picked piece is from the middle of whatever it's in, to the nearest whole number.
    function board.Offset()
        if not CanMeasure(set.Now) then return 0, 0 end
        local body, outer = Body(set.Now), OuterBody(set.Now)
        return math.floor(body.X - outer.X + 0.5), math.floor(body.Y - outer.Y + 0.5)
    end

    -- Moves the picked piece by hand, so it doesn't stay at a side anymore. Either one can be nil.
    function board.SetOffset(x, y)
        local look = set.Now
        if not CanMeasure(look) then return end
        if x then look.Across = "None" end
        if y then look.Down = "None" end
        SetOffset(look, Body(look), OuterBody(look), x, y)
    end

    -- Everything that can change without making the piece again.
    local function Refresh(look)
        local piece = shown[look]
        if not IsUp(piece) then return end
        local frame, box = piece.Frame, piece.Box
        if look.AutoSize then
            box:ClearWidthOverride()
            box:ClearHeightOverride()
        else
            box:SetWidthOverride(look.Width)
            box:SetHeightOverride(look.Height)
        end
        local space = look.AutoSize and look.Padding or 0
        local sides = space + (look.AutoSize and look.Style == "Upgrade" and DIAMOND_ROOM or 0)
        local left = look.TextAlign == "Left" and math.max(sides, look.Padding) or sides
        local right = look.TextAlign == "Right" and math.max(sides, look.Padding) or sides
        piece.Words:SetHorizontalAlignment(ALIGN[look.TextAlign].Side)
        piece.Words:SetPadding({ Left = left, Top = space, Right = right, Bottom = space })
        piece.Backing:SetColorAndOpacity(Frames.Colour(look.BackColour, player) or COLOURS.Black)
        piece.Backing:SetRenderOpacity(look.Backing / 100)
        piece.BackingSlot:SetPadding(EDGES[look.Style])
        frame:SetRenderOpacity(look.Opacity / 100)
        if WINDOW_STYLES[look.Style] then frame:SetWindowStyle(WINDOW_STYLES[look.Style]) end
        frame.Image_Rec:SetVisibility(look.Ornament and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
        Flip(piece, look)
        frame:SetVisibility(canDrag and Pieces.ONLY_INSIDE or Pieces.CLICK_THROUGH)
        LineUp(look)
        -- Its size may have changed, so whatever stays at its sides has to move.
        for _, inner in ipairs(Looks.InsideOf(set.Pieces, look)) do
            if inner.Inside == look and IsUp(shown[inner]) then LineUp(inner) end
        end
    end

    -- For changes to the picked piece.
    function board.Update() Refresh(set.Now) end

    -- Shows which piece is picked. Only while the settings window is open, and only if there's a choice.
    function board.MarkPicked()
        for look, piece in pairs(shown) do
            local marked = canDrag and look == set.Now and #set.Pieces > 1
            for _, line in ipairs(piece.Outline) do
                line:SetVisibility(marked and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
            end
        end
    end

    -- The pieces can only be picked and dragged while the settings window is open. The rest of the time,
    -- clicks go through them to the game.
    function board.LetDrag(allowed)
        canDrag = allowed
        for _, look in ipairs(set.Pieces) do Refresh(look) end
        board.MarkPicked()
    end

    -- Whether this window is one of the pieces.
    function board.IsOurs(address)
        for _, piece in pairs(shown) do
            if IsReal(piece.Frame) and piece.Frame:GetAddress() == address then return true end
        end
        return false
    end

    -- Which piece this button drags, or nil.
    function board.PieceOf(address)
        if not canDrag then return nil end
        for look, piece in pairs(shown) do
            if IsReal(piece.Handle) and piece.Handle:GetAddress() == address then return look end
        end
        return nil
    end

    function board.Drag(look, attempt, onMove)
        local piece = shown[look]
        if not IsUp(piece) then return end
        Dragging.Start(piece.Frame, player, piece.Handle, MIDDLE_OF_IT, look.X, look.Y,
            function(x, y)
                -- It's called while the button is held, even if the mouse hasn't moved. Only a real move lets
                -- go of the sides.
                if math.abs(x - look.X) < SMALLEST_MOVE and math.abs(y - look.Y) < SMALLEST_MOVE then return end
                look.Across, look.Down = "None", "None"
                MoveTo(look, x, y)
                onMove()
            end, set.Save, attempt)
    end

    -- How big the inside of the picked piece is right now, to the nearest step.
    function board.Size(step)
        local box = shown[set.Now].Box
        box:ForceLayoutPrepass()
        local size = box:GetDesiredSize()
        return math.floor(size.X / step + 0.5) * step, math.floor(size.Y / step + 0.5) * step
    end

    local function Put(look, layer)
        TakeDown(look)
        local window = Pieces.Window(player)
        window.ShowRec = look.Ornament
        local piece = { Frame = window }

        local inside = Pieces.Plain("Overlay", window)
        AddBase(inside, window, player, look.Style)
        piece.Backing = MakeBacking(window, look)
        piece.BackingSlot = Pieces.Layer(inside, piece.Backing, Pieces.FILL, Pieces.FILL)
        AddLines(inside, window, player, look.Style, DIAMOND_SIZE, DIAMOND_EDGE)
        local texts = {}
        local words = WithIcons(MakeWords(window, player, look, texts), window, player, look)
        piece.Label = WithTitleLines(words, window, look)
        piece.Words = Pieces.Layer(inside, piece.Label, Pieces.MIDDLE, Pieces.MIDDLE)
        piece.Outline = AddOutline(inside, window)
        local grip
        grip, piece.Handle = Pieces.Handle(player, window)
        Pieces.Layer(inside, grip, Pieces.FILL, Pieces.FILL)
        piece.Box = Pieces.InBox(window, inside)
        piece.Box:SetMinDesiredWidth(Looks.LIMITS.Width[1])
        piece.Box:SetMinDesiredHeight(Looks.LIMITS.Height[1])
        window.NamedSlot:SetContent(piece.Box)

        window:AddToViewport(layer)
        shown[look] = piece
        if not WINDOW_STYLES[look.Style] then ClearWindow(window) end -- the game sets it again when it shows
        if not Looks.TextStyle(look) and Looks.HasWords(look) then
            for _, text in ipairs(texts) do
                local ok, problem = pcall(Pieces.ChangeFontSize, text, look.FontSize)
                if not ok then log("Changing the font size didn't work: " .. tostring(problem)) end
            end
        end
        Refresh(look)
    end

    -- Makes the picked piece again, for changes that need it.
    function board.Remake()
        Put(set.Now, LAYER + Looks.NumberOf(set.Pieces, set.Now))
        board.MarkPicked()
    end

    -- Puts every piece on the screen, from the back to the front.
    function board.Show(controller)
        board.Hide()
        player = controller
        for i, look in ipairs(set.Pieces) do Put(look, LAYER + i) end
        board.MarkPicked()
    end

    return board
end

return Frames

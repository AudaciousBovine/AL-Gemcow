--[[
    Frames
    Puts pieces on the screen, from a list of how they look (see Looks.lua). Each one is one of the game's own
    windows, with words inside.

    Frames.New(set) handles one list, and set.Pieces is that list. The rest is for editing them, like Bezel
    does: set.Now is the picked one, and set.Save runs after one is dragged.
]]

local Colours = require("Framework.Frames.Colours")
local Dragging = require("Framework.Dragging")
local Label = require("Framework.Frames.Label")
local LiningUp = require("Framework.Frames.LiningUp")
local Looks = require("Framework.Looks")
local Pieces = require("Framework.Pieces")
local Styles = require("Framework.Frames.Styles")

local Frames = { Colour = Colours.Of, Preview = require("Framework.Frames.Preview") }

local IsReal, IsUp = Pieces.IsReal, LiningUp.IsUp
local LAYER = 10 -- the game's menus are on 2. The first piece is one above this.
local PICKED_COLOUR = { R = 0.0, G = 1.0, B = 0.846, A = 1.0 } -- the line around the picked piece
local PICKED_LINE = 2
local DIAMOND_ROOM = 40 -- on each side of the words, for the Upgrade style's diamonds
local SMALLEST_MOVE = 0.05 -- in percent of the screen, about a pixel

local log = function() end

function Frames.Start(writeLog)
    log = writeLog
    Colours.Start(writeLog)
    Label.Start(writeLog)
end

-- Mirrors the whole frame, then mirrors the words back so they still read normally. The blur is
-- mirrored back too, since it's only there to blur what's behind it.
local function Flip(piece, look)
    local scale = { X = look.FlipAcross and -1 or 1, Y = look.FlipDown and -1 or 1 }
    piece.Frame:SetRenderScale(scale)
    piece.Label:SetRenderScale(scale)
    piece.Frame.BackgroundBlur_37:SetRenderScale(scale)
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

function Frames.New(set)
    local board = setmetatable({}, { __index = Frames })
    local on = { Shown = {}, Player = nil } -- what's on the screen for each piece, found by its look
    local canDrag = false
    local lining = LiningUp.New(set, on)

    -- Where the picked piece is in whatever it's in, and moving it by hand.
    board.Offset, board.SetOffset = lining.Offset, lining.SetOffset

    function board.AreShown()
        for _, piece in pairs(on.Shown) do if IsUp(piece) then return true end end
        return false
    end

    local function TakeDown(look)
        local piece = on.Shown[look]
        if piece and IsReal(piece.Frame) then piece.Frame:RemoveFromParent() end
        on.Shown[look] = nil
    end

    function board.Hide()
        for _, piece in pairs(on.Shown) do
            if IsReal(piece.Frame) then piece.Frame:RemoveFromParent() end
        end
        on.Shown, on.Player = {}, nil
    end

    -- Everything that can change without making the piece again.
    local function Refresh(look)
        local piece = on.Shown[look]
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
        piece.Words:SetHorizontalAlignment(Label.ALIGN[look.TextAlign].Side)
        piece.Words:SetPadding({ Left = left, Top = space, Right = right, Bottom = space })
        piece.Backing:SetColorAndOpacity(Colours.Of(look.BackColour, on.Player) or Colours.BLACK)
        piece.Backing:SetRenderOpacity(look.Backing / 100)
        piece.BackingSlot:SetPadding(Styles.EDGES[look.Style])
        frame:SetRenderOpacity(look.Opacity / 100)
        if Styles.WINDOW[look.Style] then frame:SetWindowStyle(Styles.WINDOW[look.Style]) end
        frame.Image_Rec:SetVisibility(look.Ornament and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
        Flip(piece, look)
        frame:SetVisibility(canDrag and Pieces.ONLY_INSIDE or Pieces.CLICK_THROUGH)
        lining.LineUp(look)
        -- Its size may have changed, so whatever stays at its sides has to move.
        for _, inner in ipairs(Looks.InsideOf(set.Pieces, look)) do
            if inner.Inside == look and IsUp(on.Shown[inner]) then lining.LineUp(inner) end
        end
    end

    -- For changes to the picked piece.
    function board.Update() Refresh(set.Now) end

    -- Shows which piece is picked. Only while the settings window is open, and only if there's a choice.
    function board.MarkPicked()
        for look, piece in pairs(on.Shown) do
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
        for _, piece in pairs(on.Shown) do
            if IsReal(piece.Frame) and piece.Frame:GetAddress() == address then return true end
        end
        return false
    end

    -- Which piece this button drags, or nil.
    function board.PieceOf(address)
        if not canDrag then return nil end
        for look, piece in pairs(on.Shown) do
            if IsReal(piece.Handle) and piece.Handle:GetAddress() == address then return look end
        end
        return nil
    end

    function board.Drag(look, attempt, onMove)
        local piece = on.Shown[look]
        if not IsUp(piece) then return end
        Dragging.Start(piece.Frame, on.Player, piece.Handle, LiningUp.MIDDLE, look.X, look.Y,
            function(x, y)
                -- It's called while the button is held, even if the mouse hasn't moved. Only a real move lets
                -- go of the sides.
                if math.abs(x - look.X) < SMALLEST_MOVE and math.abs(y - look.Y) < SMALLEST_MOVE then return end
                look.Across, look.Down = "None", "None"
                lining.MoveTo(look, x, y)
                lining.WorkOutPercent(look)
                onMove()
            end, set.Save, attempt)
    end

    -- How big the inside of the picked piece is right now, to the nearest step.
    function board.Size(step)
        local box = on.Shown[set.Now].Box
        box:ForceLayoutPrepass()
        local size = box:GetDesiredSize()
        return math.floor(size.X / step + 0.5) * step, math.floor(size.Y / step + 0.5) * step
    end

    local function Put(look, layer)
        TakeDown(look)
        local window = Pieces.Window(on.Player)
        window.ShowRec = look.Ornament
        local piece = { Frame = window }

        local inside = Pieces.Plain("Overlay", window)
        Styles.AddBase(inside, window, on.Player, look.Style)
        piece.Backing = Styles.MakeBacking(window, look)
        piece.BackingSlot = Pieces.Layer(inside, piece.Backing, Pieces.FILL, Pieces.FILL)
        Styles.AddLines(inside, window, on.Player, look.Style)
        local texts
        piece.Label, texts = Label.Make(window, on.Player, look)
        piece.Words = Pieces.Layer(inside, piece.Label, Pieces.MIDDLE, Pieces.MIDDLE)
        piece.Outline = AddOutline(inside, window)
        local grip
        grip, piece.Handle = Pieces.Handle(on.Player, window)
        Pieces.Layer(inside, grip, Pieces.FILL, Pieces.FILL)
        piece.Box = Pieces.InBox(window, inside)
        piece.Box:SetMinDesiredWidth(Looks.LIMITS.Width[1])
        piece.Box:SetMinDesiredHeight(Looks.LIMITS.Height[1])
        window.NamedSlot:SetContent(piece.Box)

        window:AddToViewport(layer)
        on.Shown[look] = piece
        if not Styles.WINDOW[look.Style] then Styles.ClearWindow(window) end -- the game sets it again when it shows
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
        on.Player = controller
        for i, look in ipairs(set.Pieces) do Put(look, LAYER + i) end
        board.MarkPicked()
    end

    return board
end

return Frames

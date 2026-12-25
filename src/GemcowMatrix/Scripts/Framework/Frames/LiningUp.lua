--[[
    LiningUp
    Where the pieces go: moving one with everything inside it, and keeping it at the sides it stays at, or at its place
    in percent. Part of Frames.

    LiningUp.New(set, on) is for one list. On.Shown is what's on the screen for each piece, and on.Player whose screen.
]]

local Dragging = require("Framework.Dragging")
local Looks = require("Framework.Looks")
local Pieces = require("Framework.Pieces")
local Styles = require("Framework.Frames.Styles")

local LiningUp = {}

LiningUp.MIDDLE = { X = 0.5, Y = 0.5 } -- a piece's spot is for the middle of it

-- The game's window has this much empty space above what's in it, so the middle of what you see isn't
-- quite the middle of the window.
local SPACE_ABOVE = 10

function LiningUp.IsUp(piece) return piece ~= nil and Pieces.IsReal(piece.Frame) and piece.Frame:IsInViewport() end

local IsUp = LiningUp.IsUp

-- Between how far something is from the middle, and where it is in percent of the size. 50 is the middle.
local function ToPercent(offset, size) return 50 + offset / size * 100 end
local function FromPercent(percent, size) return (percent - 50) / 100 * size end

-- Rounded, and without a .0 at the end.
local function Rounded(number, step)
    local rounded = math.floor(number / step + 0.5) * step
    return math.tointeger(rounded) or tonumber(("%.1f"):format(rounded))
end

function LiningUp.New(set, on)
    local lining = {}

    -- Moves a piece, and everything inside it by just as much.
    function lining.MoveTo(look, x, y)
        local acrossBy, downBy = x - look.X, y - look.Y
        look.X, look.Y = x, y
        if acrossBy == 0 and downBy == 0 then return end
        for _, inner in ipairs(Looks.InsideOf(set.Pieces, look)) do
            inner.X, inner.Y = inner.X + acrossBy, inner.Y + downBy
            local piece = on.Shown[inner]
            if IsUp(piece) then Dragging.Put(piece.Frame, on.Player, LiningUp.MIDDLE, inner.X, inner.Y) end
        end
    end

    -- Puts a piece at a spot, along with everything inside it. On its own it stays on the screen, but inside
    -- another piece it goes wherever that one does.
    local function Settle(look, x, y)
        local frame = on.Shown[look].Frame
        if look.Inside then
            Dragging.Put(frame, on.Player, LiningUp.MIDDLE, x, y)
            lining.MoveTo(look, x, y)
        else
            lining.MoveTo(look, Dragging.Place(frame, on.Player, LiningUp.MIDDLE, x, y))
        end
    end

    -- The middle of what you see of a piece, and how big it is, in the same units as its width and height.
    local function Body(look)
        local screenWidth, screenHeight = Dragging.ScreenSize(on.Player)
        local box = on.Shown[look].Box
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
            local body, edges = Body(outer), Styles.EDGES[outer.Style]
            body.Edges = outer.FlipDown and
                { Left = edges.Left, Top = edges.Bottom, Right = edges.Right, Bottom = edges.Top } or edges
            return body
        end
        local width, height = Dragging.ScreenSize(on.Player)
        return { X = width / 2, Y = height / 2, Width = width, Height = height, Edges = Styles.EDGES.None }
    end

    local function CanMeasure(look) return IsUp(on.Shown[look]) and (not look.Inside or IsUp(on.Shown[look.Inside])) end

    -- Moves a piece that far from the middle of whatever it's in. Either one can be nil to leave it alone.
    local function SetOffset(look, body, outer, x, y)
        local width, height = Dragging.ScreenSize(on.Player)
        Settle(look, x and (outer.X + x) / width * 100 or look.X,
            y and (outer.Y + y - body.Lower) / height * 100 or look.Y)
    end

    -- Where a piece is right now, in percent of whatever it's in, for the directions that use that.
    function lining.WorkOutPercent(look)
        if not (look.PercentAcross or look.PercentDown) or not CanMeasure(look) then return end
        local body, outer = Body(look), OuterBody(look)
        if look.PercentAcross then look.AtAcross = ToPercent(body.X - outer.X, outer.Width) end
        if look.PercentDown then look.AtDown = ToPercent(body.Y - outer.Y, outer.Height) end
    end

    -- Puts a piece back at the sides it stays at, or at its place in percent. Leaves it where it is if there's neither.
    function lining.LineUp(look)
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
        if not x and look.PercentAcross and look.AtAcross then x = FromPercent(look.AtAcross, outer.Width) end
        if not y and look.PercentDown and look.AtDown then y = FromPercent(look.AtDown, outer.Height) end
        SetOffset(look, body, outer, x, y)
        local isAtSide = look.Across ~= "None" or look.Down ~= "None"
        local isMissing = look.PercentAcross and not look.AtAcross or look.PercentDown and not look.AtDown
        if isAtSide or isMissing then lining.WorkOutPercent(look) end
    end

    -- Where the picked piece is in whatever it's in: how far from the middle, or in percent if that's on.
    function lining.Offset()
        local look = set.Now
        if not CanMeasure(look) then return 0, 0 end
        local body, outer = Body(look), OuterBody(look)
        local x, y = body.X - outer.X, body.Y - outer.Y
        return look.PercentAcross and Rounded(ToPercent(x, outer.Width), 0.1) or Rounded(x, 1),
            look.PercentDown and Rounded(ToPercent(y, outer.Height), 0.1) or Rounded(y, 1)
    end

    -- Moves the picked piece by hand, so it doesn't stay at a side anymore. They're the same kind of numbers as Offset
    -- gives back. Either one can be nil.
    function lining.SetOffset(x, y)
        local look = set.Now
        if not CanMeasure(look) then return end
        if x then look.Across = "None" end
        if y then look.Down = "None" end
        local outer = OuterBody(look)
        if x and look.PercentAcross then x = FromPercent(x, outer.Width) end
        if y and look.PercentDown then y = FromPercent(y, outer.Height) end
        SetOffset(look, Body(look), outer, x, y)
        lining.WorkOutPercent(look)
    end

    return lining
end

return LiningUp

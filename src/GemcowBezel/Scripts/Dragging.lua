--[[
    Dragging
    Moves one of our windows with the mouse. Its spot is kept in percent of the screen, so it lands in
    the same place at any resolution.
]]

local Pieces = require("Framework.Pieces")

local Dragging = {}

local IsReal = Pieces.IsReal
local isDragging = false

local function Layout() return StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary") end

function Dragging.ScreenSize(player)
    local size, scale = Layout():GetViewportSize(player), Layout():GetViewportScale(player)
    return size.X / scale, size.Y / scale
end

function Dragging.MouseY(player) return Layout():GetMousePositionOnViewport(player).Y end

-- Keeps the whole window on the screen. Anchor is the part of the window its spot is for: 0 is its left
-- or top, 1 is its right or bottom.
local function Keep(spot, anchor, size, screen)
    local least, most = anchor * size, screen - (1 - anchor) * size
    if least > most then return screen * anchor end -- it's bigger than the screen
    return math.max(least, math.min(spot, most))
end

-- Puts the window at a spot, in percent, even if some of it is off the screen.
function Dragging.Put(window, player, anchor, x, y)
    local width, height = Dragging.ScreenSize(player)
    window:SetDesiredSizeInViewport({ X = 0, Y = 0 }) -- zero means as big as it needs to be
    window:SetAlignmentInViewport(anchor)
    window:SetPositionInViewport({ X = x / 100 * width, Y = y / 100 * height }, false)
end

-- The same, but keeps it on the screen, and gives back where it ended up.
function Dragging.Place(window, player, anchor, x, y)
    window:ForceLayoutPrepass()
    local width, height = Dragging.ScreenSize(player)
    local size = window:GetDesiredSize()
    x = Keep(x / 100 * width, anchor.X, size.X, width)
    y = Keep(y / 100 * height, anchor.Y, size.Y, height)
    x, y = x / width * 100, y / height * 100
    Dragging.Put(window, player, anchor, x, y)
    return x, y
end

-- Follows the mouse once a frame, and only while the handle is held down.
-- Moved gets each new spot, and Done runs once it's let go.
function Dragging.Start(window, player, handle, anchor, x, y, moved, done, attempt)
    if isDragging then return end
    isDragging = true
    local mouse = Layout():GetMousePositionOnViewport(player)
    local width, height = Dragging.ScreenSize(player)
    local holdX, holdY = mouse.X - x / 100 * width, mouse.Y - y / 100 * height

    local function Follow()
        local worked = attempt("Dragging", function()
            if not (IsReal(window) and IsReal(handle) and window:IsInViewport()) then
                isDragging = false
                return
            end
            if not handle.Button:IsPressed() then
                isDragging = false
                done()
                return
            end
            local now = Layout():GetMousePositionOnViewport(player)
            moved(Dragging.Place(window, player, anchor,
                (now.X - holdX) / width * 100, (now.Y - holdY) / height * 100))
            ExecuteInGameThreadAfterFrames(1, Follow)
        end)
        if not worked then isDragging = false end
    end
    ExecuteInGameThreadAfterFrames(1, Follow)
end

return Dragging

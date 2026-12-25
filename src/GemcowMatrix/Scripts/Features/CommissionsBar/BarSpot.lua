--[[
    BarSpot
    Where the commissions bar goes on the screen: remembering its spot, keeping it on the screen, and dragging it.

    It's dragged by its header, and so is the small button it shrinks to. It stays in the same spot everywhere. With
    SharedLocation off in the config, each station and menu remembers its own spot instead.

    - BarSpot.Start(bar) gets the table that CommissionsBar shares with its parts.
    - BarSpot.Move(controller) puts the bar where it was left.
    - BarSpot.Drag(save, attempt) follows the mouse until it lets go, then runs save if the bar was moved.
    - BarSpot.Load(saved) and BarSpot.Saved() are for the save file.
]]

local BarPieces = require("Features.CommissionsBar.BarPieces")
local Dragging = require("Framework.Dragging")

local BarSpot = {}

local EDGE_GAP = 20 -- from the side of the screen, until it's dragged
local DRAG_START = 5 -- how far the mouse has to move before it's a drag and not a click
local TOP_LEFT = { X = 0, Y = 0 }

local bar
local spots = {} -- where the bar was left, for each place

function BarSpot.Start(shared) bar = shared end

-- Whether every place uses the same spot.
function BarSpot.IsShared() return bar.Settings().SharedLocation ~= false end

-- Which saved spot to use here: this place's own, or the one they all share. The first time it's shared, it starts
-- from where the bar is now.
local function SpotName(place)
    if not BarSpot.IsShared() then return place end
    spots.Shared = spots.Shared or spots[place]
    return "Shared"
end

-- A spot is for the bar's top left corner. When it's shrunk, the small button goes where the bar's top right corner
-- would be, next to where the - button was. Dragging works in percent of the screen.
local function Across() return bar.IsSmall and BarPieces.WIDTH - bar.SmallSize or 0 end

local function ToPercent(controller, spot)
    local width, height = Dragging.ScreenSize(controller)
    return (spot.X + Across()) / width * 100, spot.Y / height * 100
end

local function FromPercent(controller, x, y)
    local width, height = Dragging.ScreenSize(controller)
    return { X = x / 100 * width - Across(), Y = y / 100 * height }
end

-- Never off the screen. Gives back where it ended up.
local function MoveTo(controller, spot)
    local width, height = Dragging.ScreenSize(controller)
    spot = spot or { X = width - BarPieces.WIDTH - EDGE_GAP, Y = height / 6 } -- where it starts: the right side
    local x, y = ToPercent(controller, spot)
    return FromPercent(controller, Dragging.Place(bar.Window, controller, TOP_LEFT, x, y))
end

function BarSpot.Move(controller) MoveTo(controller, spots[SpotName(bar.Place)]) end

function BarSpot.Drag(save, attempt)
    bar.WasDragged = false
    local controller, name = bar.Window:GetOwningPlayer(), SpotName(bar.Place)
    local corner = MoveTo(controller, spots[name])
    local spot = corner
    local x, y = ToPercent(controller, corner)
    local function OnMoved(newX, newY)
        spot = FromPercent(controller, newX, newY)
        local moved = math.max(math.abs(spot.X - corner.X), math.abs(spot.Y - corner.Y))
        bar.WasDragged = bar.WasDragged or moved > DRAG_START
    end
    local function OnLetGo()
        if not bar.WasDragged then return MoveTo(controller, corner) end
        spots[name] = spot
        save()
    end
    Dragging.Start(bar.Window, controller, bar.DragButton, TOP_LEFT, x, y, OnMoved, OnLetGo, attempt)
end

function BarSpot.Load(saved) spots = saved.Spots or {} end

-- The lines for the save file.
function BarSpot.Saved()
    local lines = {}
    for place, spot in pairs(spots) do
        table.insert(lines, ("        %s = { X = %.0f, Y = %.0f },\n"):format(place, spot.X, spot.Y))
    end
    table.sort(lines)
    return "    Spots = {\n" .. table.concat(lines) .. "    },\n"
end

return BarSpot

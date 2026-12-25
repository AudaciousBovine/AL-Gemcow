--[[
    Icon Picker
    A window with a grid of the game's icons to pick one from.
]]

local Icons = require("Framework.Icons")
local Pieces = require("Framework.Pieces")
local PopUp = require("Framework.PopUp")

local IconPicker = {}

local COLUMNS, CELL, CELL_GAP = 9, 48, 4
local GRID_HEIGHT, GROUP_WIDTH = 416, 100
local GROUP_PICTURES = { General = "Star", Jewellery = "Jewelry", Talents = "Ability" }
local SCROLL_BAR_ROOM = 14
local CELLS_EACH_FRAME = 9 -- so opening it doesn't make the game stop for a moment

local log
local popUp = PopUp.New("Icons.Title")
local grid, onPick
local groupName = Icons.GROUPS[1].Name
local cells = {} -- the addresses of the icons being shown
local turn = 0 -- goes up each time the grid is filled, so an older filling stops

function IconPicker.Start(writeLog) log = writeLog end

function IconPicker.IsOurs(address) return popUp:IsOurs(address) end

function IconPicker.IsOpen() return popUp:IsOpen() end

function IconPicker.OnPress(address, attempt) return popUp:OnPress(address, attempt) end

function IconPicker.Close()
    turn = turn + 1
    popUp:Close()
    grid, cells = nil, {}
end

local function AddCell(row, icon)
    local ok, button = pcall(Pieces.Button, popUp.Player, nil, Icons.Path(icon))
    if not ok then
        log("The icon " .. icon .. " couldn't be shown: " .. tostring(button))
        return
    end
    cells[button:GetAddress()] = true
    popUp:OnClick(button, function() onPick(icon) end)
    local slot = row:AddChildToHorizontalBox(Pieces.InBox(popUp.Window, button, CELL, CELL))
    slot:SetPadding({ Left = 0, Top = 0, Right = CELL_GAP, Bottom = CELL_GAP })
end

-- Adds one row each frame until they're all there.
local function FillFrom(icons, first, this)
    if turn ~= this or not Pieces.IsReal(grid) or not popUp:IsOpen() then return end
    local row = Pieces.Plain("HorizontalBox", popUp.Window)
    grid:AddChild(row)
    for i = first, math.min(first + CELLS_EACH_FRAME - 1, #icons) do AddCell(row, icons[i]) end
    if first + CELLS_EACH_FRAME > #icons then return end
    ExecuteInGameThreadAfterFrames(1, function()
        local ok, problem = pcall(FillFrom, icons, first + CELLS_EACH_FRAME, this)
        if not ok then log("Filling the icons didn't work: " .. tostring(problem)) end
    end)
end

local function ShowGroup(group)
    turn = turn + 1
    groupName = group.Name
    popUp:Forget(cells)
    cells = {}
    grid:ClearChildren()
    grid:SetScrollOffset(0)
    FillFrom(group.Icons, 1, turn)
end

-- Listen(address, run) hears a button's clicks, or stops with nil. Pick(name) runs with the chosen icon.
function IconPicker.Open(controller, listen, pick)
    IconPicker.Close()
    onPick = pick
    local current = Icons.GROUPS[1]
    popUp:Open(controller, listen, function(column)
        local groups = {}
        for i, group in ipairs(Icons.GROUPS) do
            groups[i] = { Tag = "Icons." .. group.Name, Picture = GROUP_PICTURES[group.Name], Width = GROUP_WIDTH,
                Run = function() ShowGroup(group) end }
            if group.Name == groupName then current = group end
        end
        column:AddChildToVerticalBox(popUp:ButtonRow(groups)):SetHorizontalAlignment(Pieces.MIDDLE)
        grid = Pieces.Plain("ScrollBox", popUp.Window)
        local width = COLUMNS * (CELL + CELL_GAP) + SCROLL_BAR_ROOM
        local slot = column:AddChildToVerticalBox(Pieces.InBox(popUp.Window, grid, width, GRID_HEIGHT))
        slot:SetPadding({ Left = PopUp.SIDE, Top = 10, Right = PopUp.SIDE, Bottom = 0 })
    end)
    ShowGroup(current)
    popUp:Place()
end

return IconPicker

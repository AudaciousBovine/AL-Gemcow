--[[
    Icon Picker
    A window with a grid of the game's icons to pick one from.
]]

local Dragging = require("Dragging")
local Icons = require("Icons")
local Localization = require("Localization")
local Pieces = require("Pieces")

local IconPicker = {}

local IsReal = Pieces.IsReal
local Text = Localization.Text

local LAYER = 1001 -- above the settings window
local COLUMNS, CELL, CELL_GAP = 9, 48, 4
local SIDE, TITLE_HEIGHT, BUTTON_HEIGHT, GRID_HEIGHT = 16, 50, 34, 416
local GROUP_WIDTH, CLOSE_WIDTH, BUTTON_GAP = 130, 130, 8
local SCROLL_BAR_ROOM = 14
local CELLS_EACH_FRAME = 9 -- so opening it doesn't make the game stop for a moment
local MIDDLE_OF_IT = { X = 0.5, Y = 0.5 }

local log
local window, player, grid, handle
local listen, onPick -- given by the settings window
local groupName = Icons.GROUPS[1].Name
local spotX, spotY = 50, 50
local cells, others = {}, {} -- the buttons being listened to
local turn = 0 -- goes up each time the grid is filled, so an older filling stops

function IconPicker.Start(writeLog) log = writeLog end

function IconPicker.IsOurs(address) return IsReal(window) and window:GetAddress() == address end

function IconPicker.IsOpen() return IsReal(window) and window:IsInViewport() end

local function Listen(list, button, run)
    list[#list + 1] = button:GetAddress()
    listen(button:GetAddress(), run)
end

local function Forget(list)
    for _, address in ipairs(list) do listen(address, nil) end
end

function IconPicker.Close()
    turn = turn + 1
    if listen then
        Forget(cells)
        Forget(others)
    end
    cells, others = {}, {}
    if IsReal(window) then window:RemoveFromParent() end
    window, player, grid, handle = nil, nil, nil, nil
end

local function AddCell(row, icon)
    local ok, button = pcall(Pieces.Button, player, nil, Icons.Path(icon))
    if not ok then
        log("The icon " .. icon .. " couldn't be shown: " .. tostring(button))
        return
    end
    Listen(cells, button, function() onPick(icon) end)
    local slot = row:AddChildToHorizontalBox(Pieces.InBox(window, button, CELL, CELL))
    slot:SetPadding({ Left = 0, Top = 0, Right = CELL_GAP, Bottom = CELL_GAP })
end

-- Adds one row each frame until they're all there.
local function FillFrom(icons, first, this)
    if turn ~= this or not IsReal(grid) then return end
    local row = Pieces.Plain("HorizontalBox", window)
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
    Forget(cells)
    cells = {}
    grid:ClearChildren()
    grid:SetScrollOffset(0)
    FillFrom(group.Icons, 1, turn)
end

local function AddButtonRow(column, buttons, top)
    local line = Pieces.Plain("HorizontalBox", window)
    for i, info in ipairs(buttons) do
        local button = Pieces.Button(player, Text(info.Tag))
        Listen(others, button, info.Run)
        local slot = line:AddChildToHorizontalBox(Pieces.InBox(window, button, info.Width, BUTTON_HEIGHT))
        slot:SetPadding({ Left = i > 1 and BUTTON_GAP or 0, Top = 0, Right = 0, Bottom = 0 })
    end
    local slot = column:AddChildToVerticalBox(line)
    slot:SetHorizontalAlignment(Pieces.MIDDLE)
    slot:SetPadding({ Left = 0, Top = top, Right = 0, Bottom = 0 })
end

local function Fill()
    local column = Pieces.Plain("VerticalBox", window)
    local title = Pieces.Plain("Overlay", window)
    local grip
    grip, handle = Pieces.Handle(player, window)
    Pieces.Layer(title, grip, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(title, Pieces.Text(player, Text("Icons.Title"), "L"), Pieces.MIDDLE, Pieces.MIDDLE)
    column:AddChildToVerticalBox(Pieces.InBox(window, title, nil, TITLE_HEIGHT))

    local groups, current = {}, Icons.GROUPS[1]
    for i, group in ipairs(Icons.GROUPS) do
        groups[i] = { Tag = "Icons." .. group.Name, Width = GROUP_WIDTH, Run = function() ShowGroup(group) end }
        if group.Name == groupName then current = group end
    end
    AddButtonRow(column, groups, 0)

    grid = Pieces.Plain("ScrollBox", window)
    local width = COLUMNS * (CELL + CELL_GAP) + SCROLL_BAR_ROOM
    local slot = column:AddChildToVerticalBox(Pieces.InBox(window, grid, width, GRID_HEIGHT))
    slot:SetPadding({ Left = SIDE, Top = 10, Right = SIDE, Bottom = 0 })
    AddButtonRow(column, { { Tag = "Settings.Close", Width = CLOSE_WIDTH, Run = IconPicker.Close } }, 8)
    column:AddChildToVerticalBox(Pieces.InBox(window, Pieces.Plain("Overlay", window), nil, SIDE))
    window.NamedSlot:SetContent(column)
    return current
end

-- Listen(address, run) hears a button's clicks, or stops with nil. Pick(name) runs with the chosen icon.
function IconPicker.Open(controller, listenTo, pick)
    IconPicker.Close()
    player, listen, onPick = controller, listenTo, pick
    window = Pieces.Window(controller)
    local group = Fill()
    window:SetVisibility(Pieces.VISIBLE) -- clicks on it don't reach what's behind
    window:AddToViewport(LAYER)
    ShowGroup(group)
    spotX, spotY = Dragging.Place(window, player, MIDDLE_OF_IT, spotX, spotY)
end

-- If that was the title, starts dragging the window. Gives back whether it was.
function IconPicker.OnPress(address, attempt)
    if not (IconPicker.IsOpen() and handle:GetAddress() == address) then return false end
    Dragging.Start(window, player, handle, MIDDLE_OF_IT, spotX, spotY,
        function(x, y) spotX, spotY = x, y end, function() end, attempt)
    return true
end

return IconPicker

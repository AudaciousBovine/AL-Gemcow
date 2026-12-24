--[[
    Settings Window
    The window for changing how the pieces look. It changes the one that's picked, and every change shows
    right away.
]]

local Dragging = require("Dragging")
local Frames = require("Frames")
local History = require("History")
local IconPicker = require("IconPicker")
local Localization = require("Localization")
local Look = require("Look")
local Pieces = require("Pieces")

local SettingsWindow = {}

local IsReal = Pieces.IsReal
local Text = Localization.Text

local LAYER = 1000 -- above all the pieces
local CURSOR_CASE = "GemcowBezel" -- our name on the game's list of reasons to show the mouse
local ARROW = "/Game/AGCMC/UIMisc/Texture/T_TriArrow" -- points up
local WIDTH, ROW_HEIGHT, TITLE_HEIGHT = 400, 38, 50
local NAME_WIDTH, VALUE_WIDTH, ARROW_SIZE = 140, 130, 34
local FIELD_NAME_WIDTH, FIELD_WIDTH = 60, 308
local THIRD_WIDTH, BUTTON_GAP = 117, 8 -- three buttons across the window
local LAYERS_BUTTON_WIDTH, LAYERS_ARROW_SIZE, LAYERS_ARROW_EDGE = 116, 12, 10
local POINT_RIGHT, POINT_LEFT = 90, 270 -- how far to turn the arrow
local TAB_WIDTHS = { Text = 62, Frame = 76, Position = 96, Additions = 110 }
local TAB_ROWS = 7 -- as many as the longest tab has, so the window stays the same size
local TAB_LINE_WIDTH, TAB_LINE_HEIGHT = 40, 2 -- under the open tab's name

-- The list of layers, which opens beside the settings.
local LAYERS_WIDTH, LAYER_WIDTH, LAYER_HEIGHT, LAYER_GAP = 298, 264, 38, 4 -- every layer is the same size
local LAYERS_HEIGHT = 268 -- a longer list scrolls
local ADD_WIDTH, COPY_WIDTH, REMOVE_WIDTH, MOVE_WIDTH = 64, 68, 90, 115
local LONGEST_NAME = 18 -- letters. Two fewer for each layer it's inside, since those are narrower.
local INDENT, DEEPEST_INDENT = 16, 5

-- The picked layer has the game's window ornament beside it on the left, turned to point at it.
local ORNAMENT = "/Game/AGCMC/UIMisc/Texture/T_WindowRec_New"
local ORNAMENT_COLOUR = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 } -- brighter than on a window, to stand out
local ORNAMENT_SIZE, ORNAMENT_ROOM = 25, 26
local ICON_BUTTON_WIDTH = 176
local LIST_EDGE = 4 -- leaves room for the ornament, and lines the layers up with the buttons

local SWATCH_WIDTH, SWATCH_DROP, SIDE_GAP = 50, 5, 16
local LEFT_SIDE = { X = 0.0, Y = 0.5 } -- its spot is for the middle of its left side
local FIELD_COLOUR = { R = 0.006, G = 0.006, B = 0.006, A = 1.0 } -- what the game puts behind its text fields

local GAME_COLOUR = { R = 0.716, G = 0.597, B = 0.423, A = 1.0 } -- the game's usual text

-- Holding an arrow down waits a moment, then keeps going.
local FRAMES_BEFORE_REPEAT, FRAMES_BETWEEN = 20, 3

local FRAMES_TO_FOCUS = 10 -- how long a value gets to be ready for typing
local JUSTIFY_CENTER = 1 -- the engine's number

-- The full names have a number in them that updates can change.
local PRESS_FUNCTION, CLICK_FUNCTION = "OnButtonPressedEvent", "OnButtonClickedEvent"

local log
local onClose -- runs when the window closes
local steps -- how far the arrows move
local window, player, field
local handle -- the header, for dragging the window by
local swatches = {} -- a short line of colour under each colour's name
local refreshes = {} -- one for each row, to show its value again
local typing -- the value being typed in, or nil
local spotX, spotY -- where the window really is. Look.Window is where it was put.
local tabs = {} -- each tab's rows, and the line under its name
local layers, layerList, layersArrow -- the part that opens, the list in it, and the arrow on its button
local rows = {} -- what's in the list
local lastPicked -- so the list only scrolls when a different one is picked
local presses, clicks = {}, {} -- what each of our buttons does
local hooked = {}

local function Attempt(what, fn)
    local ok, problem = pcall(fn)
    if not ok then log(what .. " didn't work: " .. tostring(problem)) end
    return ok
end

function SettingsWindow.IsOurs(address)
    return IsReal(window) and window:GetAddress() == address or IconPicker.IsOurs(address)
end

function SettingsWindow.IsOpen() return IsReal(window) and window:IsInViewport() end

local function ShowValues()
    for _, refresh in ipairs(refreshes) do refresh() end
    for setting, swatch in pairs(swatches) do
        swatch:SetColorAndOpacity(Frames.Colour(Look.Now[setting], player) or GAME_COLOUR)
    end
end

-- Words need the piece made again. Most other things can change in place.
local function Changed(needsNewFrame)
    if not Frames.AreShown() then
        Frames.Show(player)
    elseif needsNewFrame then
        Frames.Remake()
    else
        Frames.Update()
    end
    ShowValues()
end

-- For when a different piece is picked.
local function ShowPicked()
    field:SetText(FText(Look.Now.Text))
    Frames.MarkPicked()
    ShowValues()
end

-- Rows -------------------------------------------------------------------------

local function PutInRow(line, content, width, height)
    local slot = line:AddChildToHorizontalBox(Pieces.InBox(window, content, width, height))
    slot:SetVerticalAlignment(Pieces.MIDDLE)
end

local function NewRow(column, name, nameWidth)
    local line = Pieces.Plain("HorizontalBox", window)
    PutInRow(line, Pieces.Text(player, Text(name), "S"), nameWidth or NAME_WIDTH)
    local slot = column:AddChildToVerticalBox(Pieces.InBox(window, line, nil, ROW_HEIGHT))
    slot:SetPadding({ Left = SIDE_GAP, Top = 0, Right = SIDE_GAP, Bottom = 0 })
    return line
end

local function Arrow(angle, press)
    local button = Pieces.Button(player, nil, ARROW)
    button.Icon:SetRenderTransformAngle(angle)
    presses[button:GetAddress()] = { Button = button, Run = press }
    return button
end

-- A name, then a value with an arrow on each side. Change gets -1 or 1.
local function AddRow(column, name, value, change, needsNewFrame)
    local line = NewRow(column, name)
    local text = Pieces.Text(player, value(), "S")
    local middle = Pieces.Plain("Overlay", window)
    Pieces.Layer(middle, text, Pieces.MIDDLE, Pieces.MIDDLE)
    local function Press(direction)
        return function()
            change(direction)
            Changed(needsNewFrame)
        end
    end
    PutInRow(line, Arrow(270, Press(-1)), ARROW_SIZE, ARROW_SIZE)
    PutInRow(line, middle, VALUE_WIDTH)
    PutInRow(line, Arrow(90, Press(1)), ARROW_SIZE, ARROW_SIZE)
    refreshes[#refreshes + 1] = function() Pieces.ChangeText(text, value()) end
    return middle, text
end

local function AddSwitch(column, name, setting, needsNewFrame)
    local line = NewRow(column, name)
    local switch, button, show = Pieces.Switch(player, window)
    local middle = Pieces.Plain("Overlay", window)
    Pieces.Layer(middle, switch, Pieces.MIDDLE, Pieces.MIDDLE)
    PutInRow(line, middle, VALUE_WIDTH + ARROW_SIZE * 2)
    clicks[button:GetAddress()] = function()
        Look.Now[setting] = not Look.Now[setting]
        Changed(needsNewFrame)
    end
    refreshes[#refreshes + 1] = function() show(Look.Now[setting]) end
end

-- Typing a value ---------------------------------------------------------------

local function StopTyping()
    local was = typing
    typing = nil
    if not (was and IsReal(was.Field) and IsReal(was.Text)) then return end
    was.Field:SetVisibility(Pieces.HIDDEN)
    was.Text:SetVisibility(Pieces.CLICK_THROUGH)
    local number = tonumber(was.Field:GetText():ToString():match("%-?%d+%.?%d*"))
    if not number then return end
    was.Use(number)
    Changed(was.NeedsNewFrame)
end

-- Runs once a frame, and only while a value is being typed. Enter, or clicking anywhere else, ends it.
local function WaitForTyping(this, framesLeft)
    ExecuteInGameThreadAfterFrames(1, function()
        local worked = Attempt("Typing a value", function()
            if typing ~= this or not (SettingsWindow.IsOpen() and IsReal(this.Field)) then return end
            if this.Field:HasKeyboardFocus() then
                WaitForTyping(this, 0)
            elseif framesLeft > 0 then
                WaitForTyping(this, framesLeft - 1)
            else
                StopTyping()
            end
        end)
        if not worked and typing == this then typing = nil end
    end)
end

-- Lets you click the value in a row and type a new one.
local function LetType(middle, text, current, use, needsNewFrame)
    local typed = Pieces.Plain("EditableText", window)
    Attempt("The value's font", function() Pieces.UseGameFont(typed, "S") end)
    typed.SelectAllTextWhenFocused = true
    typed:SetJustification(JUSTIFY_CENTER)
    typed:SetVisibility(Pieces.HIDDEN)
    local grip, button = Pieces.Handle(player, window)
    Pieces.Layer(middle, grip, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(middle, typed, Pieces.FILL, Pieces.MIDDLE)
    clicks[button:GetAddress()] = function()
        StopTyping()
        typing = { Field = typed, Text = text, Use = use, NeedsNewFrame = needsNewFrame }
        typed:SetText(FText(tostring(current())))
        text:SetVisibility(Pieces.HIDDEN)
        typed:SetVisibility(Pieces.VISIBLE)
        typed:SetKeyboardFocus()
        WaitForTyping(typing, FRAMES_TO_FOCUS)
    end
end

-- Rows with a number, which can be stepped with the arrows or typed in.
local function AddNumber(column, name, setting, value, step, needsNewFrame)
    local middle, text = AddRow(column, name, value,
        function(direction) Look.Step(setting, direction * step) end, needsNewFrame)
    LetType(middle, text, function() return Look.Now[setting] end,
        function(number) Look.Set(setting, number) end, needsNewFrame)
end

-- A number that isn't one of the piece's own settings.
local function AddOtherNumber(column, name, get, set)
    local middle, text = AddRow(column, name, function() return tostring(get()) end,
        function(direction) set(get() + direction * steps.Position) end)
    LetType(middle, text, get, set)
end

local function AddColour(column, name, setting, list, afterwards, needsNewFrame)
    local middle = AddRow(column, name, function() return Text("Colour." .. Look.Now[setting]) end,
        function(direction)
            Look.Turn(setting, list, direction)
            afterwards()
        end, needsNewFrame)
    local swatch = Pieces.Block(window, GAME_COLOUR)
    swatch:SetRenderTranslation({ X = 0, Y = SWATCH_DROP }) -- under the word, not across it
    Pieces.Layer(middle, Pieces.InBox(window, swatch, SWATCH_WIDTH, 3), Pieces.MIDDLE, Pieces.DOWN)
    swatches[setting] = swatch
end

-- Picking what's behind the words does nothing while it's at 0%, so show it.
local function MakeBackingShow()
    if Look.Now.Backing == 0 then Look.Now.Backing = 100 end
end

local function AddPercent(column, name, setting)
    AddNumber(column, name, setting,
        function() return Text("Value.Percent", { number = Look.Now[setting] }) end, steps.Percent)
end

-- Changing the width or height turns Auto-Size off, and carries on from the size it was.
local function TakeOverSize()
    if not (Look.Now.AutoSize and Frames.AreShown()) then return end
    Look.Now.Width, Look.Now.Height = Frames.Size(steps.Size)
    Look.Now.AutoSize = false
end

local function AddSize(column, name, setting)
    local middle, text = AddRow(column, name,
        function() return Look.Now.AutoSize and Text("Value.Auto") or tostring(Look.Now[setting]) end,
        function(direction)
            TakeOverSize()
            Look.Step(setting, direction * steps.Size)
        end)
    LetType(middle, text,
        function()
            if not Look.Now.AutoSize then return Look.Now[setting] end
            local width, height = Frames.Size(1)
            return setting == "Width" and width or height
        end,
        function(number)
            TakeOverSize()
            Look.Set(setting, number)
        end)
end

local function WordButton(tag, click)
    local button = Pieces.Button(player, Text(tag))
    clicks[button:GetAddress()] = click
    return button
end

-- Runs once a frame, and only while the text is being typed, so the piece changes along with it.
local function FollowText(grip, framesLeft)
    ExecuteInGameThreadAfterFrames(1, function()
        Attempt("Typing the text", function()
            if not (SettingsWindow.IsOpen() and IsReal(grip)) then return end
            local text = field:GetText():ToString()
            if text ~= Look.Now.Text then
                Look.Now.Text = text
                Changed(true)
            end
            if field:HasKeyboardFocus() then
                FollowText(grip, 0)
            elseif framesLeft > 0 then
                FollowText(grip, framesLeft - 1)
            else
                grip:SetVisibility(Pieces.ONLY_INSIDE)
            end
        end)
    end)
end

local function AddTextRow(column)
    local line = NewRow(column, "Settings.Text", FIELD_NAME_WIDTH)
    field = Pieces.Plain("EditableText", window)
    Attempt("The text field's font", function() Pieces.UseGameFont(field, "S") end)
    field:SetText(FText(Look.Now.Text))
    field.SelectAllTextWhenFocused = true
    -- The game doesn't say when a field is clicked, so an invisible button over it does. It's out of the way
    -- while typing, so the mouse works in the text.
    local grip, button = Pieces.Handle(player, window)
    clicks[button:GetAddress()] = function()
        grip:SetVisibility(Pieces.HIDDEN)
        field:SetKeyboardFocus()
        FollowText(grip, FRAMES_TO_FOCUS)
    end
    local dark = Pieces.Plain("Overlay", window)
    Pieces.Layer(dark, Pieces.Block(window, FIELD_COLOUR), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(dark, field, Pieces.FILL, Pieces.MIDDLE, { Left = 8, Right = 8 })
    Pieces.Layer(dark, grip, Pieces.FILL, Pieces.FILL)
    PutInRow(line, dark, FIELD_WIDTH, ARROW_SIZE)
end

-- Near the edge of the screen, opening the layers moves the window over. It isn't remembered as its
-- spot, so closing them puts it back.
local function PlaceWindow()
    spotX, spotY = Dragging.Place(window, player, LEFT_SIDE, Look.Window.X, Look.Window.Y)
end

-- For changes to which pieces there are, or their order.
local function PiecesChanged()
    Frames.Show(player)
    ShowPicked()
    PlaceWindow()
end

local function AddButtons(column, buttons)
    local line = Pieces.Plain("HorizontalBox", window)
    for i, button in ipairs(buttons) do
        if i > 1 then
            line:AddChildToHorizontalBox(Pieces.InBox(window, Pieces.Plain("Overlay", window), BUTTON_GAP))
        end
        local content = WordButton(button.Tag, function()
            StopTyping()
            button.Run()
        end)
        if button.Line then
            local word = content
            content = Pieces.Plain("Overlay", window)
            Pieces.Layer(content, word, Pieces.FILL, Pieces.FILL)
            Pieces.Layer(content, button.Line, Pieces.MIDDLE, Pieces.DOWN, { Bottom = 4 })
        end
        PutInRow(line, content, button.Width, ARROW_SIZE)
    end
    local slot = column:AddChildToVerticalBox(Pieces.InBox(window, line, nil, ROW_HEIGHT))
    slot:SetHorizontalAlignment(Pieces.MIDDLE)
    return slot
end

-- Layers -----------------------------------------------------------------------

-- A layer is named after its words.
local function LayerName(piece, depth)
    if not Look.HasWords(piece) then return piece.Icon == "" and Text("Layer.Empty") or "" end
    local cut = utf8.len(piece.Text) and utf8.offset(piece.Text, LONGEST_NAME - depth * 2 + 1)
    return cut and cut <= #piece.Text and piece.Text:sub(1, cut - 1) .. "..." or piece.Text
end

-- Everything the preview shows, so it's only made again when one of these changes.
local function LayerLook(piece, depth)
    return table.concat({ depth, piece.Style, piece.TextColour, piece.BackColour, piece.Glow, piece.Backing,
        piece.Icon, piece.IconColour, piece.Text }, "|")
end

local function FillLayer(row, piece, depth)
    local indent = depth * INDENT
    if row.Address then clicks[row.Address] = nil end
    row.Piece, row.Look = piece, LayerLook(piece, depth)
    local content = Pieces.Plain("Overlay", window)
    Pieces.Layer(content, Frames.Preview(window, player, piece, LayerName(piece, depth)), Pieces.FILL,
        Pieces.FILL, { Left = indent + ORNAMENT_ROOM })
    local ornament = Pieces.Picture(window, ORNAMENT, ORNAMENT_COLOUR)
    ornament:SetRenderTransformAngle(-90)
    row.Mark = Pieces.InBox(window, ornament, ORNAMENT_SIZE, ORNAMENT_SIZE)
    Pieces.Layer(content, row.Mark, Pieces.LEFT, Pieces.MIDDLE, { Left = indent })
    local grip, button = Pieces.Handle(player, window)
    Pieces.Layer(content, grip, Pieces.FILL, Pieces.FILL)
    row.Address = button:GetAddress()
    clicks[row.Address] = function()
        StopTyping()
        Look.Pick(row.Piece)
        ShowPicked()
    end
    row.Box:SetContent(content)
end

local function MakeRows()
    for _, row in ipairs(rows) do clicks[row.Address] = nil end
    rows = {}
    layerList:ClearChildren()
    for i = 1, #Look.Pieces do
        local box = Pieces.InBox(window, Pieces.Plain("Overlay", window), LAYER_WIDTH, LAYER_HEIGHT)
        layerList:AddChild(box):SetPadding({ Left = 0, Top = 0, Right = 0, Bottom = LAYER_GAP })
        rows[i] = { Box = box }
    end
end

-- The front layer is at the top. What's inside a layer is under it, further in.
local function ShowLayers()
    if #rows ~= #Look.Pieces then MakeRows() end
    local listed = Look.Listed()
    for i, row in ipairs(rows) do
        local piece, depth = listed[i].Piece, math.min(listed[i].Depth, DEEPEST_INDENT)
        if row.Piece ~= piece or row.Look ~= LayerLook(piece, depth) then FillLayer(row, piece, depth) end
        row.Mark:SetVisibility(piece == Look.Now and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
        if piece == Look.Now and piece ~= lastPicked then
            Attempt("Scrolling to the layer", function() layerList:ScrollWidgetIntoView(row.Box, false, 0, 0) end)
        end
    end
    lastPicked = Look.Now
end

-- The window's spot is for its left side, so opening this makes it grow to the right.
local function OpenLayers(open)
    Look.Window.Layers = open
    layers:SetVisibility(open and Pieces.ONLY_INSIDE or Pieces.HIDDEN)
    layersArrow:SetRenderTransformAngle(open and POINT_LEFT or POINT_RIGHT) -- the way it'll move
end

local function MakeLayers()
    local column = Pieces.Plain("VerticalBox", window)
    local title = Pieces.Plain("Overlay", window)
    Pieces.Layer(title, Pieces.Text(player, Text("Settings.Layers"), "L"), Pieces.MIDDLE, Pieces.MIDDLE)
    column:AddChildToVerticalBox(Pieces.InBox(window, title, nil, TITLE_HEIGHT))
    AddButtons(column, {
        { Tag = "Settings.Add", Width = ADD_WIDTH, Run = function() Look.Add() PiecesChanged() end },
        { Tag = "Settings.Copy", Width = COPY_WIDTH, Run = function() Look.Copy() PiecesChanged() end },
        { Tag = "Settings.Remove", Width = REMOVE_WIDTH, Run = function() Look.Remove() PiecesChanged() end },
    })
    AddButtons(column, {
        { Tag = "Settings.Back", Width = MOVE_WIDTH, Run = function() if Look.Move(-1) then PiecesChanged() end end },
        { Tag = "Settings.Forward", Width = MOVE_WIDTH, Run = function() if Look.Move(1) then PiecesChanged() end end },
    })
    AddButtons(column, {
        { Tag = "Settings.In", Width = MOVE_WIDTH,
            Run = function() if Look.GoIn() then PiecesChanged() end end },
        { Tag = "Settings.Out", Width = MOVE_WIDTH,
            Run = function() if Look.GoOut() then PiecesChanged() end end },
    })
    layerList = Pieces.Plain("ScrollBox", window)
    local box = Pieces.InBox(window, layerList)
    box:SetMaxDesiredHeight(LAYERS_HEIGHT)
    local slot = column:AddChildToVerticalBox(box)
    slot:SetPadding({ Left = LIST_EDGE, Top = 8, Right = 0, Bottom = 16 })
    refreshes[#refreshes + 1] = ShowLayers
    return Pieces.InBox(window, column, LAYERS_WIDTH)
end

-- Tabs -------------------------------------------------------------------------

local function ShowTab(name)
    Look.Window.Tab = name
    for tabName, tab in pairs(tabs) do
        tab.Rows:SetVisibility(tabName == name and Pieces.ONLY_INSIDE or Pieces.HIDDEN)
        tab.Line:SetVisibility(tabName == name and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
    end
end

local function FillText(column)
    AddRow(column, "Settings.TextSize", function() return Text("Size." .. (Look.TextStyle(Look.Now) or "Custom")) end,
        Look.TurnTextSize, true)
    AddNumber(column, "Settings.FontSize", "FontSize", function() return tostring(Look.Now.FontSize) end, 1, true)
    AddColour(column, "Settings.TextColour", "TextColour", Look.COLOURS, function() end, true)
    AddSwitch(column, "Settings.AutoSize", "AutoSize")
    AddNumber(column, "Settings.Padding", "Padding", function() return tostring(Look.Now.Padding) end, steps.Percent)
end

local function FillFrame(column)
    AddRow(column, "Settings.Style", function() return Text("Style." .. Look.Now.Style) end, Look.TurnStyle, true)
    AddSize(column, "Settings.Width", "Width")
    AddSize(column, "Settings.Height", "Height")
    AddColour(column, "Settings.BackColour", "BackColour", Look.BACK_COLOURS, MakeBackingShow)
    AddRow(column, "Settings.Glow", function() return Text("Glow." .. Look.Now.Glow) end, function(direction)
        Look.Turn("Glow", Look.GLOWS, direction)
        MakeBackingShow()
    end, true)
    AddPercent(column, "Settings.Backing", "Backing")
    AddPercent(column, "Settings.Opacity", "Opacity")
end

-- A button that keeps the piece at one side, with a line under it while it's on. Pressing it again lets go.
local function SideButton(setting, side)
    local line = Pieces.InBox(window, Pieces.Block(window, ORNAMENT_COLOUR), TAB_LINE_WIDTH, TAB_LINE_HEIGHT)
    refreshes[#refreshes + 1] = function()
        line:SetVisibility(Look.Now[setting] == side and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
    end
    return { Tag = "LineUp." .. side, Width = THIRD_WIDTH, Line = line, Run = function()
        Look.Now[setting] = Look.Now[setting] ~= side and side or "None"
        Changed()
    end }
end

local function AddSides(column, setting, list)
    local buttons = {}
    for i = 2, #list do buttons[i - 1] = SideButton(setting, list[i]) end -- the first one is None
    AddButtons(column, buttons)
end

-- X and Y are from the middle of whatever the piece is in, so 0 and 0 is right in the middle.
local function FillPosition(column)
    AddOtherNumber(column, "Settings.PositionX", function() return (Frames.Offset()) end,
        function(x) Frames.SetOffset(x, nil) end)
    AddOtherNumber(column, "Settings.PositionY", function() return (select(2, Frames.Offset())) end,
        function(y) Frames.SetOffset(nil, y) end)
    AddSides(column, "Across", Look.ACROSS)
    AddSides(column, "Down", Look.DOWN)
    AddNumber(column, "Settings.Gap", "Gap", function() return tostring(Look.Now.Gap) end, 1)
    AddSwitch(column, "Settings.FlipAcross", "FlipAcross")
    AddSwitch(column, "Settings.FlipDown", "FlipDown")
end

local function UseIcon(name)
    IconPicker.Close()
    Look.Now.Icon = name
    Changed(true)
end

local function FillAdditions(column)
    AddSwitch(column, "Settings.Ornament", "Ornament")
    AddSwitch(column, "Settings.TitleLines", "TitleLines", true)
    AddButtons(column, {
        { Tag = "Settings.ChooseIcon", Width = ICON_BUTTON_WIDTH, Run = function()
            IconPicker.Open(player, function(address, run) clicks[address] = run end, UseIcon)
        end },
        { Tag = "Settings.RemoveIcon", Width = ICON_BUTTON_WIDTH, Run = function() UseIcon("") end },
    })
    AddNumber(column, "Settings.IconSize", "IconSize", function() return tostring(Look.Now.IconSize) end, 1, true)
    AddColour(column, "Settings.IconColour", "IconColour", Look.BACK_COLOURS, function() end, true)
    AddRow(column, "Settings.IconSide", function() return Text("IconSide." .. Look.Now.IconSide) end,
        function(direction) Look.Turn("IconSide", Look.ICON_SIDES, direction) end, true)
    AddNumber(column, "Settings.IconGap", "IconGap", function() return tostring(Look.Now.IconGap) end, 1, true)
end

local FILL_TAB = { Text = FillText, Frame = FillFrame, Position = FillPosition, Additions = FillAdditions }

local function AddTabs(column)
    local buttons = {}
    local pages = Pieces.Plain("Overlay", window)
    for i, name in ipairs(Look.TABS) do
        local tabRows = Pieces.Plain("VerticalBox", window)
        FILL_TAB[name](tabRows)
        Pieces.Layer(pages, tabRows, Pieces.FILL, Pieces.UP)
        local line = Pieces.InBox(window, Pieces.Block(window, ORNAMENT_COLOUR), TAB_LINE_WIDTH, TAB_LINE_HEIGHT)
        tabs[name] = { Rows = tabRows, Line = line }
        buttons[i] = { Tag = "Tab." .. name, Width = TAB_WIDTHS[name], Line = line, Run = function() ShowTab(name) end }
    end
    AddButtons(column, buttons)
    local slot = column:AddChildToVerticalBox(Pieces.InBox(window, pages, nil, ROW_HEIGHT * TAB_ROWS))
    slot:SetPadding({ Left = 0, Top = 6, Right = 0, Bottom = 0 })
end

-- At the top right, beside where the layers open.
local function AddLayersButton(title)
    local content = Pieces.Plain("Overlay", window)
    Pieces.Layer(content, WordButton("Settings.Layers", function()
        StopTyping()
        OpenLayers(not Look.Window.Layers)
        PlaceWindow()
    end), Pieces.FILL, Pieces.FILL)
    layersArrow = Pieces.Picture(window, ARROW, GAME_COLOUR)
    Pieces.Layer(content, Pieces.InBox(window, layersArrow, LAYERS_ARROW_SIZE, LAYERS_ARROW_SIZE),
        Pieces.RIGHT, Pieces.MIDDLE, { Right = LAYERS_ARROW_EDGE })
    Pieces.Layer(title, Pieces.InBox(window, content, LAYERS_BUTTON_WIDTH, ARROW_SIZE),
        Pieces.RIGHT, Pieces.MIDDLE, { Right = SIDE_GAP })
end

local function AddEndButtons(column)
    local slot = AddButtons(column, {
        { Tag = "Settings.Undo", Width = THIRD_WIDTH, Run = function() History.Undo(PiecesChanged) end },
        { Tag = "Settings.Reset", Width = THIRD_WIDTH, Run = function()
            Look.Reset()
            PiecesChanged()
        end },
        { Tag = "Settings.Close", Width = THIRD_WIDTH, Run = SettingsWindow.Close },
    })
    slot:SetPadding({ Left = 0, Top = 8, Right = 0, Bottom = 12 })
end

local function Fill()
    local column = Pieces.Plain("VerticalBox", window)
    local title = Pieces.Plain("Overlay", window)
    local grip
    grip, handle = Pieces.Handle(player, window)
    Pieces.Layer(title, grip, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(title, Pieces.Text(player, Text("Settings.Title"), "L"), Pieces.MIDDLE, Pieces.MIDDLE)
    AddLayersButton(title)
    column:AddChildToVerticalBox(Pieces.InBox(window, title, nil, TITLE_HEIGHT))

    AddTextRow(column)
    AddTabs(column)
    AddEndButtons(column)

    layers = MakeLayers()
    local sides = Pieces.Plain("HorizontalBox", window)
    sides:AddChildToHorizontalBox(Pieces.InBox(window, column, WIDTH))
    sides:AddChildToHorizontalBox(layers)
    window.NamedSlot:SetContent(sides)
    OpenLayers(Look.Window.Layers)
    ShowTab(Look.Window.Tab)
end

-- Clicks -----------------------------------------------------------------------

-- Runs once every few frames, and only while an arrow is held down.
local function KeepGoing(press, frames)
    ExecuteInGameThreadAfterFrames(frames, function()
        Attempt("Holding an arrow", function()
            if not (SettingsWindow.IsOpen() and IsReal(press.Button)) then return end
            if not press.Button.Button:IsPressed() then return end
            press.Run()
            KeepGoing(press, FRAMES_BETWEEN)
        end)
    end)
end

-- Pressing a piece picks it, and dragging moves it. Waits a frame, since finishing a typed value can
-- make the piece again while the game is still busy with the press.
local function PickAndDrag(address)
    ExecuteInGameThreadAfterFrames(1, function()
        Attempt("Picking a piece", function()
            if not SettingsWindow.IsOpen() then return end
            local look = Frames.PieceOf(address)
            if not look then return end
            StopTyping()
            History.Note()
            if look ~= Look.Now then
                Look.Pick(look)
                ShowPicked()
            end
            Frames.Drag(look, Attempt, ShowValues)
        end)
    end)
end

local function OnPress(button)
    if IsReal(handle) and button:GetAddress() == handle:GetAddress() then
        Dragging.Start(window, player, handle, LEFT_SIDE, spotX, spotY, function(x, y)
            spotX, spotY = x, y
            Look.Window.X, Look.Window.Y = x, y
        end, Look.Save, Attempt)
        return
    end
    if IconPicker.OnPress(button:GetAddress(), Attempt) then return end
    if Frames.PieceOf(button:GetAddress()) then
        PickAndDrag(button:GetAddress())
        return
    end
    local press = presses[button:GetAddress()]
    if not press then return end
    StopTyping()
    History.Note()
    press.Run()
    KeepGoing(press, FRAMES_BEFORE_REPEAT)
end

-- The game is still busy with the click, so wait a frame. Switches have moved by then too, and Close can
-- safely remove the button that was clicked.
local function OnClick(button)
    local click = clicks[button:GetAddress()]
    if not click then return end
    ExecuteInGameThreadAfterFrames(1, function()
        Attempt("That button", function()
            StopTyping()
            History.Note()
            click()
        end)
    end)
end

-- Safe to call again; it only connects once.
local function Follow(classPath, partOfName, callback)
    Pieces.Class(classPath):ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if not (name:find("^BndEvt") and name:find(partOfName, 1, true)) then return end
        local path = fn:GetFullName():match("^%S+%s+(.+)$")
        if hooked[path] == fn:GetAddress() then return end
        RegisterHook(path, function(self)
            Attempt("Following a button", function() callback(self:get()) end)
        end)
        hooked[path] = fn:GetAddress()
    end)
end

-- Opening and closing ----------------------------------------------------------

function SettingsWindow.Close()
    typing = nil
    if IsReal(player) then
        Attempt("Hiding the mouse", function() player:SetCursorCase(false, FName(CURSOR_CASE)) end)
    end
    Attempt("Closing the icons", IconPicker.Close)
    lastPicked = nil
    Attempt("Letting go of the frame", function() Frames.LetDrag(false) end)
    if IsReal(window) then window:RemoveFromParent() end
    window, player, field, handle, layers, layerList, layersArrow = nil, nil, nil, nil, nil, nil, nil
    refreshes, presses, clicks, swatches, rows, tabs = {}, {}, {}, {}, {}, {}
    Attempt("Saving the frame", Look.Save)
    onClose()
end

local function Open(controller, settings)
    steps = { Size = settings.SizeStep or 10, Percent = settings.PercentStep or 5,
        Position = settings.PositionStep or 1 }
    refreshes, presses, clicks, swatches, rows, tabs = {}, {}, {}, {}, {}, {}
    player = controller
    window = Pieces.Window(controller)
    Fill()
    Follow(Pieces.BUTTON_CLASS, PRESS_FUNCTION, OnPress)
    Follow(Pieces.BUTTON_CLASS, CLICK_FUNCTION, OnClick)
    window:SetVisibility(Pieces.VISIBLE) -- clicks on it don't reach the game behind
    window:AddToViewport(LAYER)
    controller:SetCursorCase(true, FName(CURSOR_CASE))
    if not Frames.AreShown() then Frames.Show(controller) end
    Frames.LetDrag(true)
    ShowValues()
    History.SetLimit(settings.UndoLimit or 20)
    History.Note()
    PlaceWindow() -- last, so it knows how big the list is
end

function SettingsWindow.Open(controller, settings)
    local ok, problem = pcall(Open, controller, settings)
    if not ok then
        SettingsWindow.Close() -- never leave half a window up
        error(problem, 0)
    end
end

function SettingsWindow.Start(writeLog, whenClosed)
    log, onClose = writeLog, whenClosed
    IconPicker.Start(writeLog)
end

return SettingsWindow

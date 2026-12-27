--[[
    Settings Window
    The window for changing how the pieces look. It changes the one that's picked, and every change shows
    right away.
]]

local Dragging = require("Framework.Dragging")
local Follow = require("Framework.Follow")
local Frames = require("Frames")
local History = require("History")
local IconPicker = require("IconPicker")
local Notice = require("Framework.Notice")
local PresetPicker = require("PresetPicker")
local Presets = require("Presets")
local Icons = require("Framework.Icons")
local Localization = require("Framework.Localization")
local Look = require("Look")
local Pieces = require("Framework.Pieces")
local Words = require("Framework.Words")

local SettingsWindow = {}

local IsReal = Pieces.IsReal
local Text = Localization.Text

local LAYER = 1000 -- above all the pieces
local CURSOR_CASE = "GemcowBezel" -- our name on the game's list of reasons to show the mouse
local ARROW = "/Game/AGCMC/UIMisc/Texture/T_TriArrow" -- points up
local WINDOW_LINE = "/Game/AGCMC/UIMisc/Texture/T_GFWindow_Line"
local UNTINTED = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 } -- the picture's own colours
local WIDTH, ROW_HEIGHT, TITLE_HEIGHT = 400, 38, 60
local NAME_WIDTH, VALUE_WIDTH, ARROW_SIZE = 140, 130, 34
local FIELD_NAME_WIDTH, FIELD_WIDTH = 60, 308
local FIELD_HEIGHT, FIELD_ROW_HEIGHT = 46, 50 -- as tall as the one in the jewellery presets
local BUTTON_SIZE, BUTTON_ROW_HEIGHT = 50, 56 -- the Small size from Matrix's commissions bar
local THIRD_WIDTH, BUTTON_GAP = 117, 8 -- three buttons across the window
local LAYERS_BUTTON_WIDTH, LAYERS_ARROW_SIZE = 68, 12
local POINT_RIGHT, POINT_LEFT = 90, 270 -- how far to turn the arrow
local TAB_WIDTH = 86
local TAB_HEIGHT = ROW_HEIGHT * 9 -- the tallest one's, so the window stays the same size
local TAB_LINE_WIDTH, TAB_LINE_HEIGHT = 20, 2 -- under the open tab's icon

-- The list of layers, which opens beside the settings.
local LAYERS_WIDTH, LAYER_WIDTH, LAYER_HEIGHT, LAYER_GAP = 298, 264, 38, 4 -- every layer is the same size
local LAYERS_HEIGHT = 398 -- a longer list scrolls
local LONGEST_NAME = 18 -- letters. Two fewer for each layer it's inside, since those are narrower.
local INDENT, DEEPEST_INDENT = 16, 5

local DROP_LINE, START_DRAG = 3, 8 -- how far the mouse moves before a press is a drag
local DROP_EDGE = 10 -- how near the top or bottom of a layer counts as above or below it, not inside
local INSIDE_COLOUR = { R = 1.0, G = 0.847, B = 0.533, A = 0.35 } -- over the layer it would go inside
local FIRST_WRAP, LEAST_WRAP = 200, 50 -- where wrapping starts from, and where it turns off
local LIST_EDGE = 4 -- leaves room for the ornament, and lines the layers up with the buttons

local FOOTER_HEIGHT, KEYS_GAP = 56, 24 -- the bar of keys along the bottom
local SWATCH_WIDTH, SWATCH_DROP, SIDE_GAP = 50, 5, 16
local LEFT_SIDE = { X = 0.0, Y = 0.5 } -- its spot is for the middle of its left side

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
local layerKeys -- the layers' part of the bar of keys
local rows = {} -- what's in the list
local isDraggingLayer = false
local keys = {} -- what each key is called
local lastPicked -- so the list only scrolls when a different one is picked
local presses, clicks = {}, {} -- what each of our buttons does

local function Attempt(what, fn)
    local ok, problem = pcall(fn)
    if not ok then log(what .. " didn't work: " .. tostring(problem)) end
    return ok
end

function SettingsWindow.IsOurs(address)
    return IsReal(window) and window:GetAddress() == address or IconPicker.IsOurs(address)
        or PresetPicker.IsOurs(address) or Notice.IsOurs(address)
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

-- Name is the tag for its words, or something to put there instead.
local function NewRow(column, name, nameWidth, height)
    local line = Pieces.Plain("HorizontalBox", window)
    local shown = type(name) == "string" and Pieces.Text(player, Text(name), "S") or name
    PutInRow(line, shown, nameWidth or NAME_WIDTH)
    local slot = column:AddChildToVerticalBox(Pieces.InBox(window, line, nil, height or ROW_HEIGHT))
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

-- Where the piece is. The name is a button that switches between pixels and percent, without moving the piece.
-- Setting is PercentAcross or PercentDown.
local function AddPosition(column, name, setting, get, set)
    local button = Pieces.Button(player, Text(name))
    local label = Pieces.Plain("Overlay", window)
    Pieces.Layer(label, Pieces.InBox(window, button, NAME_WIDTH - BUTTON_GAP, ARROW_SIZE), Pieces.LEFT, Pieces.MIDDLE)
    clicks[button:GetAddress()] = function()
        StopTyping()
        Look.Now[setting] = not Look.Now[setting]
        Look.ForgetPercent(Look.Now)
        Changed()
    end
    local middle, text = AddRow(column, label, function() return tostring(get()) end,
        function(direction) set(get() + direction * steps.Position) end)
    LetType(middle, text, get, set)
    local wasPercent
    refreshes[#refreshes + 1] = function()
        local isPercent = Look.Now[setting]
        if isPercent == wasPercent then return end
        wasPercent = isPercent
        local words = Text(isPercent and name .. "Percent" or name)
        button.Text = FText(words) -- so the game keeps it if it draws the button again
        Pieces.ChangeText(button.WBP_GCMCText_1, words)
        Pieces.AddTooltip(button, Text(isPercent and "Tip.UsePixels" or "Tip.UsePercent"))
        button:ResetCachedTooltip() -- or it keeps showing the first one
    end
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

-- Picking a colour does nothing while its strength is 0%, so this turns it up.
local function MakeShow(strength, percent)
    return function()
        if Look.Now[strength] == 0 then Look.Now[strength] = percent end
    end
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

-- What each button shows. Their names are in tooltips instead, so there's less to translate.
local PICTURES = {
    Add = { "AddCancel", 45 }, -- turned from an X into a plus
    Copy = { "CopyComponent_20260905" },
    Remove = { "TrashCan", 0, Pieces.RED },
    Layers = { "SelectAll" },
    Undo = { "TutorialHistory" },
    Reset = { "Reset" },
    Close = { "T_ReturnIcon" },
    SavePreset = { "Save" },
    LoadPreset = { "JewelryDesign_OpenFolder" },
    AddIconLeft = { "AddCancel", 45 }, -- until there's an icon to show instead
    AddIconRight = { "AddCancel", 45 },
    DeleteIconLeft = { "TrashCan", 0, Pieces.RED },
    DeleteIconRight = { "TrashCan", 0, Pieces.RED },
    IconInText = { "NoteBook" },
    TextTab = { "QuillAndInk" },
    FrameTab = { "GenerateSetting_20260906" },
    PositionTab = { "PositionMarker" },
    AdditionsTab = { "Cube" },
    Left = { "Direction_Left" },
    Centre = { "CenterAlign", 90 },
    Right = { "Direction_Right" },
    Top = { "Direction_Up" },
    Middle = { "CenterAlign" },
    Bottom = { "Direction_Down" },
}

-- The buttons that have a key too, and what it's called in the config.
local BUTTON_KEYS = { Undo = "Undo", Remove = "DeleteLayer" }

-- Some keys have a short name in the config, so those have a nicer one to show.
local function KeyName(name)
    local key = keys[name]
    if not key then return nil end
    local shown = Text("Key." .. key)
    return shown ~= "Key." .. key and shown or key
end

local function IconButton(name, click)
    local picture, angle, colour = table.unpack(PICTURES[name])
    local button = Pieces.Button(player, nil, Icons.Path(picture), angle, colour)
    clicks[button:GetAddress()] = click
    Pieces.AddTooltip(button, Text("Tip." .. name, { key = KeyName(BUTTON_KEYS[name]) }))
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
    local line = NewRow(column, "Settings.Text", FIELD_NAME_WIDTH, FIELD_ROW_HEIGHT)
    field = Pieces.Plain("EditableTextBox", window)
    Attempt("The text field's style", function() Pieces.UseTextBoxStyle(field) end)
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
    local box = Pieces.Plain("Overlay", window)
    Pieces.Layer(box, field, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(box, grip, Pieces.FILL, Pieces.FILL)
    PutInRow(line, box, FIELD_WIDTH, FIELD_HEIGHT)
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

-- A line for under a button's icon, which shows while something is on.
local function Underline(isOn)
    local line = Pieces.InBox(window, Pieces.Block(window, Pieces.BRIGHT), TAB_LINE_WIDTH, TAB_LINE_HEIGHT)
    refreshes[#refreshes + 1] = function()
        line:SetVisibility(isOn() and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
    end
    return line
end

-- A button with Icon shows whatever that gives back, or its own picture when that's empty.
local function AddButtons(column, buttons)
    local line = Pieces.Plain("HorizontalBox", window)
    for i, button in ipairs(buttons) do
        if i > 1 then
            local space = Pieces.Plain("Overlay", window)
            line:AddChildToHorizontalBox(Pieces.InBox(window, space, button.Space or BUTTON_GAP))
        end
        local content = IconButton(button.Name, function()
            StopTyping()
            button.Run()
        end)
        if button.Icon then
            local real, shown = content, ""
            refreshes[#refreshes + 1] = function()
                local icon = button.Icon()
                if icon == shown then return end
                local picture, angle = icon ~= "" and Icons.Picture(window, icon), 0
                if not picture then
                    picture, angle = table.unpack(PICTURES[button.Name])
                    picture = Icons.Path(picture)
                end
                Pieces.ChangePicture(real, picture, angle)
                shown = icon
            end
        end
        if button.Line then
            local picture = content
            content = Pieces.Plain("Overlay", window)
            Pieces.Layer(content, picture, Pieces.FILL, Pieces.FILL)
            Pieces.Layer(content, button.Line, Pieces.MIDDLE, Pieces.DOWN, { Bottom = 4 })
        end
        PutInRow(line, Pieces.Square(window, content, BUTTON_SIZE), button.Width, BUTTON_SIZE)
    end
    local slot = column:AddChildToVerticalBox(Pieces.InBox(window, line, nil, BUTTON_ROW_HEIGHT))
    slot:SetHorizontalAlignment(Pieces.MIDDLE)
    return slot
end

-- Layers -----------------------------------------------------------------------

-- A layer is named after its words, or its image if it has none.
local function LayerName(piece, depth)
    if not Look.HasWords(piece) then
        if Look.HasImage(piece) then return Text("Image." .. piece.Image) end
        return Look.HasIcon(piece) and "" or Text("Layer.Empty")
    end
    local name = Words.Plain(piece.Text)
    if name == "" then name = piece.Text end -- only icons, so their names
    local cut = utf8.len(name) and utf8.offset(name, LONGEST_NAME - depth * 2 + 1)
    return cut and cut <= #name and name:sub(1, cut - 1) .. "..." or name
end

-- Everything the preview shows, so it's only made again when one of these changes.
local function LayerLook(piece, depth)
    return table.concat({ depth, piece.Style, piece.TextColour, piece.BackColour, piece.Backing, piece.GlowStyle,
        piece.GlowColour, piece.GlowStrength, piece.IconLeft, piece.IconRight, piece.IconColour, piece.Image,
        piece.Text }, "|")
end

-- Shows where a dragged layer would go.
local function DropLine(content, side, indent)
    local line = Pieces.InBox(window, Pieces.Block(window, Pieces.BRIGHT), nil, DROP_LINE)
    line:SetVisibility(Pieces.HIDDEN)
    Pieces.Layer(content, line, Pieces.FILL, side, { Left = indent + Pieces.POINTER_ROOM })
    return line
end

local function FillLayer(row, piece, depth)
    local indent = depth * INDENT
    if row.Address then clicks[row.Address] = nil end
    row.Piece, row.Look = piece, LayerLook(piece, depth)
    local content = Pieces.Plain("Overlay", window)
    Pieces.Layer(content, Frames.Preview(window, player, piece, LayerName(piece, depth)), Pieces.FILL,
        Pieces.FILL, { Left = indent + Pieces.POINTER_ROOM })
    row.Mark = Pieces.Pointer(window)
    Pieces.Layer(content, row.Mark, Pieces.LEFT, Pieces.MIDDLE, { Left = indent })
    local grip, button = Pieces.Handle(player, window)
    Pieces.Layer(content, grip, Pieces.FILL, Pieces.FILL)
    row.Address, row.Button = button:GetAddress(), button
    clicks[row.Address] = function()
        Look.Pick(piece) -- not the row's, since that can change when it's dropped
        ShowPicked()
    end
    local inside = Pieces.Block(window, INSIDE_COLOUR)
    inside:SetVisibility(Pieces.HIDDEN)
    Pieces.Layer(content, inside, Pieces.FILL, Pieces.FILL, { Left = indent + Pieces.POINTER_ROOM })
    row.Marks = {
        Above = DropLine(content, Pieces.UP, indent),
        Inside = inside,
        Below = DropLine(content, Pieces.DOWN, indent),
        End = DropLine(content, Pieces.DOWN, 0),
    }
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

-- Dragging a layer to another spot in the list, or onto another layer to put it inside. Follows the mouse
-- once a frame, only while it's held down.
local function DragLayer(address)
    local index
    for i, row in ipairs(rows) do if row.Address == address then index = i end end
    if not index or isDraggingLayer then return end
    local held, list = rows[index], layerList
    local piece = held.Piece
    local size = 1 + #Look.InsideOf(piece) -- what's inside it is listed right after it
    local lastOther = index + size > #rows and index - 1 or #rows
    local pitch = LAYER_HEIGHT + LAYER_GAP
    local startY, startScroll = Dragging.MouseY(player), list:GetScrollOffset()
    local moved, target, place = false, nil, nil

    -- Which layer the middle of the dragged one is over, and which part of it. Nil over its own spot.
    local function FindSpot(by)
        local middle = (index - 1) * pitch + LAYER_HEIGHT / 2 + by
        if middle >= #rows * pitch then return rows[lastOther], "End" end
        local over = math.max(1, math.floor(middle / pitch) + 1)
        if over >= index and over < index + size then return nil end
        local down = middle - (over - 1) * pitch
        if down < DROP_EDGE then return rows[over], "Above" end
        return rows[over], down > LAYER_HEIGHT - DROP_EDGE and "Below" or "Inside"
    end
    local function ShowSpot()
        for _, row in ipairs(rows) do
            for name, mark in pairs(row.Marks) do
                mark:SetVisibility(row == target and name == place and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
            end
        end
    end
    local function Slide(by)
        for i = index, index + size - 1 do rows[i].Box:SetRenderTranslation({ X = 0, Y = by }) end
    end
    local function Follow()
        local worked = Attempt("Dragging a layer", function()
            if not (SettingsWindow.IsOpen() and IsReal(held.Button)) or rows[index] ~= held then
                isDraggingLayer = false
                return
            end
            if not held.Button.Button:IsPressed() then
                isDraggingLayer = false
                Slide(0)
                local other = target and place ~= "End" and target.Piece or nil
                local onto = place
                target, place = nil, nil
                ShowSpot()
                if onto then
                    Look.Drop(piece, other, onto)
                    Look.Pick(piece)
                    PiecesChanged()
                end
                return
            end
            local by = Dragging.MouseY(player) - startY + list:GetScrollOffset() - startScroll
            moved = moved or math.abs(by) > START_DRAG
            if moved then
                Slide(by)
                target, place = FindSpot(by)
                ShowSpot()
            end
            ExecuteInGameThreadAfterFrames(1, Follow)
        end)
        if not worked then isDraggingLayer = false end
    end
    isDraggingLayer = true
    Follow()
end

local function IsLayer(address)
    for _, row in ipairs(rows) do if row.Address == address then return true end end
    return false
end

-- The window's spot is for its left side, so opening this makes it grow to the right.
local function OpenLayers(open)
    Look.Window.Layers = open
    layers:SetVisibility(open and Pieces.ONLY_INSIDE or Pieces.HIDDEN)
    layerKeys:SetVisibility(open and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
    layersArrow:SetRenderTransformAngle(open and POINT_LEFT or POINT_RIGHT) -- the way it'll move
end

local function Listen(address, run) clicks[address] = run end

local function OpenPresets()
    IconPicker.Close()
    PresetPicker.Close()
    PresetPicker.Open(player, Listen, function(piece) return LayerName(piece, 0) end, function(pieces)
        Look.AddGroup(pieces)
        PiecesChanged()
    end)
end

local function SavePreset()
    Presets.Save()
    Notice.Show(player, Text("Presets.Saved"))
    if PresetPicker.IsOpen() then OpenPresets() end -- so the new one is in the list
end

local function MakeLayers()
    local column = Pieces.Plain("VerticalBox", window)
    local title = Pieces.Plain("Overlay", window)
    Pieces.Layer(title, Pieces.Text(player, Text("Settings.Layers"), "L"), Pieces.MIDDLE, Pieces.MIDDLE)
    column:AddChildToVerticalBox(Pieces.InBox(window, title, nil, TITLE_HEIGHT))
    AddButtons(column, {
        { Name = "Add", Width = BUTTON_SIZE, Run = function() Look.Add() PiecesChanged() end },
        { Name = "Copy", Width = BUTTON_SIZE, Run = function() Look.Copy() PiecesChanged() end },
        { Name = "Remove", Width = BUTTON_SIZE, Run = function() Look.Remove() PiecesChanged() end },
        { Name = "SavePreset", Width = BUTTON_SIZE, Run = SavePreset },
        { Name = "LoadPreset", Width = BUTTON_SIZE, Run = OpenPresets },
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
    AddRow(column, "Settings.TextAlign", function() return Text("LineUp." .. Look.Now.TextAlign) end,
        function(direction) Look.Turn("TextAlign", Look.ALIGNS, direction) end, true)
    local middle, text = AddRow(column, "Settings.WrapWidth", function()
        return Look.Now.WrapWidth == 0 and Text("Value.Off") or tostring(Look.Now.WrapWidth)
    end, function(direction)
        if Look.Now.WrapWidth == 0 then
            if direction > 0 then Look.Now.WrapWidth = FIRST_WRAP end
            return
        end
        Look.Step("WrapWidth", direction * steps.Size)
        if Look.Now.WrapWidth < LEAST_WRAP then Look.Now.WrapWidth = 0 end
    end, true)
    LetType(middle, text, function() return Look.Now.WrapWidth end,
        function(number) Look.Set("WrapWidth", number) end, true)
end

local function FillFrame(column)
    AddRow(column, "Settings.Style", function() return Text("Style." .. Look.Now.Style) end, Look.TurnStyle, true)
    AddSize(column, "Settings.Width", "Width")
    AddSize(column, "Settings.Height", "Height")
    AddColour(column, "Settings.BackColour", "BackColour", Look.BACK_COLOURS, MakeShow("Backing", 100))
    AddPercent(column, "Settings.Backing", "Backing")
    AddRow(column, "Settings.GlowStyle", function() return Text("Glow." .. Look.Now.GlowStyle) end, function(direction)
        Look.Turn("GlowStyle", Look.GLOW_STYLES, direction)
        MakeShow("GlowStrength", 50)()
    end, true)
    AddColour(column, "Settings.GlowColour", "GlowColour", Look.BACK_COLOURS, MakeShow("GlowStrength", 50))
    AddPercent(column, "Settings.GlowStrength", "GlowStrength")
    AddPercent(column, "Settings.Opacity", "Opacity")
end

-- A button that keeps the piece at one side, with a line under it while it's on. Pressing it again lets go.
local function SideButton(setting, side)
    local line = Underline(function() return Look.Now[setting] == side end)
    return { Name = side, Width = THIRD_WIDTH, Line = line, Run = function()
        Look.Now[setting] = Look.Now[setting] ~= side and side or "None"
        Changed()
    end }
end

local function AddSides(column, setting, list)
    local buttons = {}
    for i = 2, #list do buttons[i - 1] = SideButton(setting, list[i]) end -- the first one is None
    AddButtons(column, buttons)
end

-- X and Y are from the middle of whatever the piece is in, so 0 and 0 is right in the middle. In percent, that's 50.
local function FillPosition(column)
    AddPosition(column, "Settings.PositionX", "PercentAcross", function() return (Frames.Offset()) end,
        function(x) Frames.SetOffset(x, nil) end)
    AddPosition(column, "Settings.PositionY", "PercentDown", function() return (select(2, Frames.Offset())) end,
        function(y) Frames.SetOffset(nil, y) end)
    AddSides(column, "Across", Look.ACROSS)
    AddSides(column, "Down", Look.DOWN)
    AddNumber(column, "Settings.Gap", "Gap", function() return tostring(Look.Now.Gap) end, 1)
    AddSwitch(column, "Settings.FlipAcross", "FlipAcross")
    AddSwitch(column, "Settings.FlipDown", "FlipDown")
end

-- Puts an icon's name at the end of the words. It can be moved from there like any other word.
local function UseIconInText(name)
    IconPicker.Close()
    local text = Look.Now.Text
    local space = text ~= "" and not text:find("%s$") and " " or ""
    Look.Now.Text = text .. space .. "[" .. Icons.ShortName(name) .. "]"
    field:SetText(FText(Look.Now.Text))
    Changed(true)
end

local function PickIcon(use)
    PresetPicker.Close()
    IconPicker.Open(player, Listen, use)
end

-- Which is IconLeft or IconRight.
local function UseIcon(which, name)
    IconPicker.Close()
    Look.Now[which] = name
    Changed(true)
end

local function AddIconButton(which, space)
    return { Name = "Add" .. which, Width = BUTTON_SIZE, Space = space, Icon = function() return Look.Now[which] end,
        Run = function() PickIcon(function(name) UseIcon(which, name) end) end }
end

local function DeleteIconButton(which)
    return { Name = "Delete" .. which, Width = BUTTON_SIZE, Run = function() UseIcon(which, "") end }
end

local function FillAdditions(column)
    AddSwitch(column, "Settings.Ornament", "Ornament")
    AddSwitch(column, "Settings.TitleLines", "TitleLines", true)
    local between = (WIDTH - SIDE_GAP * 2 - BUTTON_SIZE * 5 - BUTTON_GAP * 2) // 2
    AddButtons(column, {
        AddIconButton("IconLeft"), DeleteIconButton("IconLeft"),
        { Name = "IconInText", Width = BUTTON_SIZE, Space = between, Run = function() PickIcon(UseIconInText) end },
        AddIconButton("IconRight", between), DeleteIconButton("IconRight"),
    })
    AddNumber(column, "Settings.IconSize", "IconSize", function() return tostring(Look.Now.IconSize) end, 1, true)
    AddColour(column, "Settings.IconColour", "IconColour", Look.BACK_COLOURS, function() end, true)
    AddNumber(column, "Settings.IconGap", "IconGap", function() return tostring(Look.Now.IconGap) end, 1, true)
    AddRow(column, "Settings.Image", function() return Text("Image." .. Look.Now.Image) end, function(direction)
        Look.ClearIfNew(Look.Now, Text("Frame.Text"))
        Look.Turn("Image", Look.IMAGES, direction)
        field:SetText(FText(Look.Now.Text))
    end, true)
    AddNumber(column, "Settings.ImageSize", "ImageSize", function() return tostring(Look.Now.ImageSize) end,
        steps.Size, true)
end

local FILL_TAB = { Text = FillText, Frame = FillFrame, Position = FillPosition, Additions = FillAdditions }

local function AddTabs(column)
    local buttons = {}
    local pages = Pieces.Plain("Overlay", window)
    for i, name in ipairs(Look.TABS) do
        local tabRows = Pieces.Plain("VerticalBox", window)
        FILL_TAB[name](tabRows)
        Pieces.Layer(pages, tabRows, Pieces.FILL, Pieces.UP)
        local line = Pieces.InBox(window, Pieces.Block(window, Pieces.BRIGHT), TAB_LINE_WIDTH, TAB_LINE_HEIGHT)
        tabs[name] = { Rows = tabRows, Line = line }
        buttons[i] = { Name = name .. "Tab", Width = TAB_WIDTH, Line = line, Run = function() ShowTab(name) end }
    end
    AddButtons(column, buttons)
    local slot = column:AddChildToVerticalBox(Pieces.InBox(window, pages, nil, TAB_HEIGHT))
    slot:SetPadding({ Left = 0, Top = 6, Right = 0, Bottom = 0 })
end

-- At the top right, beside where the layers open.
local function AddLayersButton(title)
    local content = Pieces.Plain("Overlay", window)
    local button = IconButton("Layers", function()
        StopTyping()
        OpenLayers(not Look.Window.Layers)
        PlaceWindow()
    end)
    Pieces.Layer(content, Pieces.InBox(window, button, BUTTON_SIZE, BUTTON_SIZE), Pieces.LEFT, Pieces.MIDDLE)
    layersArrow = Pieces.Picture(window, ARROW, GAME_COLOUR)
    Pieces.Layer(content, Pieces.InBox(window, layersArrow, LAYERS_ARROW_SIZE, LAYERS_ARROW_SIZE),
        Pieces.RIGHT, Pieces.MIDDLE)
    Pieces.Layer(title, Pieces.InBox(window, content, LAYERS_BUTTON_WIDTH, BUTTON_SIZE),
        Pieces.RIGHT, Pieces.MIDDLE, { Right = SIDE_GAP })
end

-- What the keys do, in columns of names.
local function KeyList(columns)
    local line = Pieces.Plain("HorizontalBox", window)
    for i, names in ipairs(columns) do
        local lines = Pieces.Plain("VerticalBox", window)
        for _, name in ipairs(names) do
            local words = Text("Keys." .. name, { key = KeyName(name) })
            lines:AddChildToVerticalBox(Pieces.Text(player, words, "SS", Frames.Colour("Muted", player)))
        end
        local slot = line:AddChildToHorizontalBox(lines)
        slot:SetPadding({ Left = i > 1 and KEYS_GAP or 0, Top = 0, Right = 0, Bottom = 0 })
        slot:SetVerticalAlignment(Pieces.MIDDLE)
    end
    local bar = Pieces.Plain("Overlay", window)
    Pieces.Layer(bar, line, Pieces.MIDDLE, Pieces.MIDDLE)
    return bar
end

-- The keys along the bottom, under a line like the ones in the game's windows. The ones for layers are
-- under the layers, and hide with them.
local function MakeFooter()
    local footer = Pieces.Plain("HorizontalBox", window)
    local keysHere = KeyList({ { "Settings", "ShowFrames" }, { "HideUI", "Undo" } })
    footer:AddChildToHorizontalBox(Pieces.InBox(window, keysHere, WIDTH, FOOTER_HEIGHT))
    layerKeys = Pieces.InBox(window, KeyList({ { "DeleteLayer" } }), LAYERS_WIDTH, FOOTER_HEIGHT)
    footer:AddChildToHorizontalBox(layerKeys)
    local withLine = Pieces.Plain("Overlay", window)
    Pieces.Layer(withLine, footer, Pieces.FILL, Pieces.FILL)
    local line = Pieces.InBox(window, Pieces.Picture(window, WINDOW_LINE, UNTINTED), nil, 2)
    Pieces.Layer(withLine, line, Pieces.FILL, Pieces.UP)
    return withLine
end

-- Close is at the left, and the other two are at the right.
local function AddEndButtons(column)
    local between = WIDTH - SIDE_GAP * 2 - BUTTON_SIZE * 3 - BUTTON_GAP
    local slot = AddButtons(column, {
        { Name = "Close", Width = BUTTON_SIZE, Run = SettingsWindow.Close },
        { Name = "Undo", Width = BUTTON_SIZE, Space = between, Run = function() History.Undo(PiecesChanged) end },
        { Name = "Reset", Width = BUTTON_SIZE, Run = function()
            Look.Reset()
            PiecesChanged()
        end },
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
    local footer = MakeFooter()
    local sides = Pieces.Plain("HorizontalBox", window)
    sides:AddChildToHorizontalBox(Pieces.InBox(window, column, WIDTH))
    sides:AddChildToHorizontalBox(layers)
    local everything = Pieces.Plain("VerticalBox", window)
    everything:AddChildToVerticalBox(sides)
    everything:AddChildToVerticalBox(footer)
    window.NamedSlot:SetContent(everything)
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
    if PresetPicker.OnPress(button:GetAddress(), Attempt) then return end
    if IsLayer(button:GetAddress()) then
        local address = button:GetAddress()
        ExecuteInGameThreadAfterFrames(1, function()
            Attempt("Holding a layer", function()
                StopTyping()
                History.Note()
                DragLayer(address)
            end)
        end)
        return
    end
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

-- Opening and closing ----------------------------------------------------------

function SettingsWindow.Close()
    typing = nil
    if IsReal(player) then
        Attempt("Hiding the mouse", function() player:SetCursorCase(false, FName(CURSOR_CASE)) end)
    end
    Attempt("Closing the icons", IconPicker.Close)
    Attempt("Closing the presets", PresetPicker.Close)
    Attempt("Hiding the notice", Notice.Hide)
    lastPicked, isDraggingLayer = nil, false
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
    Follow(Pieces.BUTTON_CLASS, PRESS_FUNCTION, OnPress, Attempt)
    Follow(Pieces.BUTTON_CLASS, CLICK_FUNCTION, OnClick, Attempt)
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

-- For the keys. They're left alone while something is being typed or dragged.
local function CanUseKeys()
    return SettingsWindow.IsOpen() and not typing and not isDraggingLayer and not field:HasKeyboardFocus()
end

-- These two give back whether they did something.
function SettingsWindow.Undo()
    return CanUseKeys() and History.Undo(PiecesChanged)
end

-- Not while a menu is up, so it's clear what would be deleted.
function SettingsWindow.DeleteLayer()
    if not CanUseKeys() or IconPicker.IsOpen() or PresetPicker.IsOpen() then return false end
    History.Note()
    Look.Remove()
    PiecesChanged()
    return true
end

-- Names has the key for each thing under Keys in the config.
function SettingsWindow.SetKeys(names) keys = names end

function SettingsWindow.Start(writeLog, whenClosed)
    log, onClose = writeLog, whenClosed
    IconPicker.Start(writeLog)
    PresetPicker.Start(writeLog)
end

return SettingsWindow

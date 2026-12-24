--[[
    Pieces
    Makes the game's own windows, buttons and text, and the engine's plain boxes to put them in.
]]

local Pieces = {}

local WBPS = "/Game/AGCMC/UIMisc/WBPs/"
local WINDOW_CLASS = WBPS .. "WBP_GCMCWindow.WBP_GCMCWindow_C"
local BORDER_CLASS = WBPS .. "WBP_GCMCBorder.WBP_GCMCBorder_C"
local TEXT_CLASS = "/Game/AGCMC/UIMisc/TextStyles/WBP_GCMCText.WBP_GCMCText_C"
local TEXT_STYLES = "/Game/AGCMC/UIMisc/TextStyles/TS_Text_"

Pieces.BUTTON_CLASS = WBPS .. "WBP_GCMCButton.WBP_GCMCButton_C"
Pieces.TOGGLE_CLASS = WBPS .. "WBP_GCMCToggle.WBP_GCMCToggle_C"

-- The engine's numbers for these.
Pieces.FILL, Pieces.LEFT, Pieces.MIDDLE, Pieces.RIGHT, Pieces.DOWN = 0, 1, 2, 3, 3
Pieces.VISIBLE, Pieces.HIDDEN, Pieces.CLICK_THROUGH = 0, 1, 3
Pieces.ONLY_INSIDE = 4 -- clicks go through it, but not through what's inside it

function Pieces.IsReal(object) return object ~= nil and object:IsValid() end

function Pieces.Class(path)
    local class = StaticFindObject(path)
    if not Pieces.IsReal(class) then
        LoadAsset(path:match("^[^.]+"))
        class = StaticFindObject(path)
    end
    if not Pieces.IsReal(class) then error(path .. " wasn't found") end
    return class
end

-- Loads a picture or a text style.
function Pieces.Load(path) return Pieces.Class(path .. "." .. path:match("[^/]+$")) end

local function Make(classPath, controller)
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local piece = library:Create(controller, Pieces.Class(classPath), controller)
    if not Pieces.IsReal(piece) then error("the game didn't make a new " .. classPath) end
    return piece
end

-- One of the engine's plain pieces, such as "SizeBox". It belongs to the owner's window.
function Pieces.Plain(name, owner)
    local piece = StaticConstructObject(StaticFindObject("/Script/UMG." .. name), owner.WidgetTree)
    if not Pieces.IsReal(piece) then error("the engine didn't make a " .. name) end
    return piece
end

function Pieces.Window(controller) return Make(WINDOW_CLASS, controller) end

-- The thin double line with notched corners.
function Pieces.Notched(controller)
    local border = Make(BORDER_CLASS, controller)
    border:SetVisibility(Pieces.CLICK_THROUGH)
    return border
end

function Pieces.Text(controller, words, size, colour)
    local text = Make(TEXT_CLASS, controller)
    text.TextStyle = Pieces.Load(TEXT_STYLES .. size)
    text.Text = FText(words)
    if colour then
        text.OverrideColor = true
        text.SlateColorOverride = { SpecifiedColor = colour, ColorUseRule = 0 }
    end
    text:SetVisibility(Pieces.CLICK_THROUGH)
    return text
end

-- For sizes the game doesn't have a style for. Only works once the text is on the screen, since the
-- game sets the size from its style then.
function Pieces.ChangeFontSize(text, size)
    local block = text.TextBlock
    block.Font.Size = size
    block:SetFont(block.Font)
end

function Pieces.ChangeText(text, words)
    text.Text = FText(words)
    text:Refresh()
end

-- A button with either words or a picture on it.
function Pieces.Button(controller, words, picture)
    local button = Make(Pieces.BUTTON_CLASS, controller)
    button.Text = FText(words or "")
    button.TextWithButton = false
    button.EnableIcon = picture ~= nil
    if picture then button.Texture = Pieces.Load(picture) end
    return button
end

-- The game's own sliding switch, without the words it can have beside it.
function Pieces.Toggle(controller)
    local toggle = Make(Pieces.TOGGLE_CLASS, controller)
    toggle.Text = FText("")
    return toggle
end

-- See-through, for dragging or clicking whatever it's on. The game's button asks for about 500 x 500 by itself, so
-- it goes in a tiny box. It still stretches to fill whatever it's put on.
-- Gives back the box to put on something, and the button to listen for.
function Pieces.Handle(controller, owner)
    local handle = Pieces.Button(controller)
    handle.EnableFrame = false
    handle.AutoHoverAnim = false
    return Pieces.InBox(owner, handle, 1, 1), handle
end

-- Makes a text field use the game's font, in one of its sizes.
function Pieces.UseGameFont(field, size) field:SetFont(Pieces.Load(TEXT_STYLES .. size).FontInfo) end

function Pieces.Block(owner, colour)
    local block = Pieces.Plain("Image", owner)
    block:SetColorAndOpacity(colour)
    block:SetVisibility(Pieces.CLICK_THROUGH)
    return block
end

function Pieces.Picture(owner, path, colour)
    local picture = Pieces.Block(owner, colour)
    picture:SetBrushFromTexture(Pieces.Load(path), false)
    return picture
end

function Pieces.InBox(owner, content, width, height)
    local box = Pieces.Plain("SizeBox", owner)
    if width then box:SetWidthOverride(width) end
    if height then box:SetHeightOverride(height) end
    box:SetContent(content)
    return box
end

-- Puts something on an overlay. Edges are how much space to leave on each side.
function Pieces.Layer(overlay, content, across, down, edges)
    local slot = overlay:AddChildToOverlay(content)
    slot:SetHorizontalAlignment(across)
    slot:SetVerticalAlignment(down)
    edges = edges or {}
    slot:SetPadding({ Left = edges.Left or 0, Top = edges.Top or 0, Right = edges.Right or 0, Bottom = edges.Bottom or 0 })
    return slot
end

return Pieces

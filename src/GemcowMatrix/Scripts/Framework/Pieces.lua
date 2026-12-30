--[[
    Pieces
    Makes the game's own windows, buttons and text, and the engine's plain boxes to put them in. Other
    Gemcow mods use this one too, so changing something here changes it for all of them.

    An owner is the window a piece is made for, and has to be on the screen for it to show.
]]

local Style = require("Framework.Style")

local Pieces = {}

local WBPS = "/Game/AGCMC/UIMisc/WBPs/"
local BORDER_CLASS = WBPS .. "WBP_GCMCBorder.WBP_GCMCBorder_C"
local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local TEXT_STYLES = "/Game/AGCMC/UIMisc/TextStyles/TS_Text_"
local PRESET_DIALOG = "/Game/AGCMC/CharacterAndItem/Adornment/WBP_AdornmentPresetDialog.WBP_AdornmentPresetDialog_C"

-- The sizes and colours of the game's own switch.
local SWITCH_WIDTH, SWITCH_HEIGHT, KNOB_SIZE, KNOB_CORE, KNOB_EDGE = 52, 24, 16, 6, 4
local KNOB_TRAVEL = SWITCH_WIDTH - KNOB_SIZE - KNOB_EDGE * 2
local FILL_EDGE = { Left = 3, Top = 3, Right = 3, Bottom = 3 }
local FILL_COLOUR = { R = 0.95, G = 0.58, B = 0.24, A = 0.6 }
local KNOB_COLOUR = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 }
local CORE_COLOUR = { R = 1.0, G = 0.846613, B = 0.532915, A = 1.0 }

local KEEP_EDGES = 1 -- the engine's number for it
local FRAME_EDGE = { Left = 0.1, Top = 0.1, Right = 0.1, Bottom = 0.1 }

Pieces.BUTTON_CLASS = WBPS .. "WBP_GCMCButton.WBP_GCMCButton_C"
Pieces.TEXT_CLASS = "/Game/AGCMC/UIMisc/TextStyles/WBP_GCMCText.WBP_GCMCText_C"
Pieces.WINDOW_CLASS = WBPS .. "WBP_GCMCWindow.WBP_GCMCWindow_C"

-- The game's window ornament, turned to point at whatever is picked in a list.
local POINTER, POINTER_SIZE = TEXTURES .. "T_WindowRec_New", 25
Pieces.POINTER_ROOM = 26
Pieces.BRIGHT = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 } -- brighter than on a window, to stand out

Pieces.RED = { R = 1.0, G = 0.18, B = 0.12, A = 1.0 } -- for the icon on anything that deletes

-- The engine's numbers for these.
Pieces.FILL, Pieces.LEFT, Pieces.UP, Pieces.MIDDLE, Pieces.RIGHT, Pieces.DOWN = 0, 1, 1, 2, 3, 3
Pieces.VISIBLE, Pieces.HIDDEN, Pieces.CLICK_THROUGH = 0, 1, 3 -- hidden things don't take up any space
Pieces.ONLY_INSIDE = 4 -- clicks go through it, but not through what's inside it

function Pieces.IsReal(object) return object ~= nil and object:IsValid() end

-- Whether it's on the screen, by itself or inside something else.
function Pieces.IsShowing(widget)
    return Pieces.IsReal(widget) and widget:IsVisible()
        and (widget:IsInViewport() or Pieces.IsReal(widget:GetParent()))
end

-- The game may not have loaded this yet, so load it if it's missing.
function Pieces.Class(path)
    local class = StaticFindObject(path)
    if not Pieces.IsReal(class) then
        LoadAsset(path:match("^[^.]+"))
        class = StaticFindObject(path)
    end
    if not Pieces.IsReal(class) then -- some are only found by their whole path
        LoadAsset(path)
        class = StaticFindObject(path)
    end
    if not Pieces.IsReal(class) then error(path .. " wasn't found") end
    return class
end

-- Loads a picture, a text style or anything else that isn't a class.
function Pieces.Load(path) return Pieces.Class(path .. "." .. path:match("[^/]+$")) end

-- A picture can be a path to one of the game's, or one that's already loaded (see Picture.lua).
local function Texture(picture) return type(picture) == "string" and Pieces.Load(picture) or picture end

-- For where things are on the screen, and how big it is.
function Pieces.LayoutLibrary() return StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary") end

-- Another of one of the game's own pieces.
function Pieces.Make(classPath, controller)
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local piece = library:Create(controller, Pieces.Class(classPath), controller)
    if not Pieces.IsReal(piece) then error("the game didn't make a new " .. classPath) end
    return piece
end

-- One of the engine's plain pieces, such as "SizeBox", or a full path for one the game added.
function Pieces.Plain(name, owner)
    local path = name:find("^/") and name or "/Script/UMG." .. name
    local piece = StaticConstructObject(StaticFindObject(path), owner.WidgetTree)
    if not Pieces.IsReal(piece) then error("the engine didn't make a " .. name) end
    return piece
end

function Pieces.Window(controller) return Pieces.Make(Pieces.WINDOW_CLASS, controller) end

-- The thin double line with notched corners.
function Pieces.Notched(controller)
    local border = Pieces.Make(BORDER_CLASS, controller)
    border:SetVisibility(Pieces.CLICK_THROUGH)
    return border
end

-- Size is one of the game's own: SS, S, M, L, XL, XXL or XXXL. Justify is 0 for left, 1 for the middle
-- and 2 for right. WrapAt is how wide a line can be.
function Pieces.Text(controller, words, size, colour, justify, wrapAt)
    local text = Pieces.Make(Pieces.TEXT_CLASS, controller)
    if size then text.TextStyle = Pieces.Load(TEXT_STYLES .. size) end
    text.Text = FText(words)
    if justify then text.TextJustify = justify end
    if wrapAt and wrapAt > 0 then text.WrapTextAt = wrapAt end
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

-- A button with either words or a picture on it. Angle turns the picture.
function Pieces.Button(controller, words, picture, angle, colour)
    local button = Pieces.Make(Pieces.BUTTON_CLASS, controller)
    button.Text = FText(words or "")
    button.TextWithButton = false
    button.EnableIcon = picture ~= nil
    if picture then button.Texture = Texture(picture) end
    if angle then button.Icon:SetRenderTransformAngle(angle) end
    if colour then button.IconColor = colour end
    return button
end

-- Changes a button's picture while it's on the screen.
function Pieces.ChangePicture(button, picture, angle)
    local texture = Texture(picture)
    button.Texture = texture -- so the game keeps it if it draws the button again
    button.Icon:SetBrushFromTexture(texture, false)
    button.Icon:SetRenderTransformAngle(angle or 0)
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

-- The game's font on a plain "TextBlock", in one of our own sizes, from Style.Text.
function Pieces.UseOurFont(text, preset)
    Pieces.UseGameFont(text, preset.From)
    text.Font.Size = preset.Size
    text:SetFont(text.Font)
end

-- Some words on a plain "TextBlock". Preset is from Style.Text, and colour from Style.Colour.
function Pieces.Words(owner, words, preset, colour)
    local text = Pieces.Plain("TextBlock", owner)
    Pieces.UseOurFont(text, preset)
    text:SetText(FText(words))
    text:SetColorAndOpacity({ SpecifiedColor = colour, ColorUseRule = 0 })
    return text
end

-- Makes an "EditableTextBox" look like the one for a jewellery preset's name: its frame, colours, font and spacing.
-- Do this before putting it in anything, since it only reads its style when it's first drawn.
function Pieces.UseTextBoxStyle(box)
    Pieces.Class(PRESET_DIALOG) -- so it's loaded
    local original = StaticFindObject(PRESET_DIALOG .. ":WidgetTree.NameInput")
    if not Pieces.IsReal(original) then error("the game's text box wasn't found") end
    box.WidgetStyle = original.WidgetStyle
end

-- A plain box of one colour.
function Pieces.Block(owner, colour)
    local block = Pieces.Plain("Image", owner)
    block:SetColorAndOpacity(colour)
    block:SetVisibility(Pieces.CLICK_THROUGH)
    return block
end

-- See-through, and stops clicks from reaching what's behind it. A picture can't, since the game still hears those.
function Pieces.ClickCatcher(owner)
    local catcher = Pieces.Plain("Button", owner)
    catcher.IsFocusable = false
    catcher:SetBackgroundColor(Style.Colour.Clear)
    return catcher
end

-- Picture is a path, or one that's already loaded.
function Pieces.Picture(owner, picture, colour)
    local image = Pieces.Block(owner, colour)
    image:SetBrushFromTexture(Texture(picture), false)
    return image
end

-- A picture whose corners and edges stay the same size while the rest stretches. Edge is how much of the picture
-- those are on each side, from 0 to 1.
function Pieces.Stretched(owner, picture, edge, colour)
    local image = Pieces.Picture(owner, picture, colour)
    image.Brush.DrawAs = KEEP_EDGES
    image.Brush.Margin = edge
    image:SetBrush(image.Brush)
    return image
end

-- The frame around the game's buttons, black inside.
function Pieces.Frame(owner)
    return Pieces.Stretched(owner, TEXTURES .. "T_GCMCButton", FRAME_EDGE, Style.Colour.White)
end

-- Putting something in a box that isn't a real piece crashes the game, so stop with an error instead.
local function Check(content)
    if not Pieces.IsReal(content) then error("that isn't something that can go on the screen", 3) end
end

-- Holds something at a set size. Leave out the width or height to let it be as big as it needs.
function Pieces.InBox(owner, content, width, height)
    Check(content)
    local box = Pieces.Plain("SizeBox", owner)
    if width then box:SetWidthOverride(width) end
    if height then box:SetHeightOverride(height) end
    box:SetContent(content)
    return box
end

function Pieces.Pointer(owner)
    local picture = Pieces.Picture(owner, POINTER, Pieces.BRIGHT)
    picture:SetRenderTransformAngle(-90)
    return Pieces.InBox(owner, picture, POINTER_SIZE, POINTER_SIZE)
end

-- Keeps something square in the middle of a wider space, since the game stretches a button's picture to fit it.
function Pieces.Square(owner, content, size)
    local space = Pieces.Plain("Overlay", owner)
    Pieces.Layer(space, Pieces.InBox(owner, content, size, size), Pieces.MIDDLE, Pieces.MIDDLE)
    return space
end

-- Made to look like the game's sliding switch, since that one doesn't show while the game is paused.
-- Gives back the switch, the button to listen for, and a function that shows it on or off.
function Pieces.Switch(controller, owner)
    local switch, knob = Pieces.Plain("Overlay", owner), Pieces.Plain("Overlay", owner)
    local button = Pieces.Button(controller)
    local fill = Pieces.Picture(owner, TEXTURES .. "T_GFSelected", FILL_COLOUR)
    local ring = Pieces.Picture(owner, TEXTURES .. "T_GFWindow_Rec_NoFill", KNOB_COLOUR)
    local core = Pieces.Block(owner, CORE_COLOUR)
    core:SetRenderTransformAngle(45) -- so it's a diamond

    Pieces.Layer(switch, button, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(switch, fill, Pieces.FILL, Pieces.FILL, FILL_EDGE)
    Pieces.Layer(knob, ring, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(knob, Pieces.InBox(owner, core, KNOB_CORE, KNOB_CORE), Pieces.MIDDLE, Pieces.MIDDLE)
    Pieces.Layer(switch, Pieces.InBox(owner, knob, KNOB_SIZE, KNOB_SIZE), Pieces.LEFT, Pieces.MIDDLE,
        { Left = KNOB_EDGE })

    local function Show(on)
        fill:SetRenderOpacity(on and 1 or 0)
        core:SetRenderOpacity(on and 1 or 0)
        knob:SetRenderTranslation({ X = on and KNOB_TRAVEL or 0, Y = 0 })
    end
    return Pieces.InBox(owner, switch, SWITCH_WIDTH, SWITCH_HEIGHT), button, Show
end

-- Puts something on an overlay. Edges are how much space to leave on each side.
function Pieces.Layer(overlay, content, across, down, edges)
    Check(content)
    local slot = overlay:AddChildToOverlay(content)
    slot:SetHorizontalAlignment(across)
    slot:SetVerticalAlignment(down)
    edges = edges or {}
    slot:SetPadding({ Left = edges.Left or 0, Top = edges.Top or 0,
        Right = edges.Right or 0, Bottom = edges.Bottom or 0 })
    return slot
end

-- Puts something at the end of a line, with a gap before it.
function Pieces.NextInLine(line, content, gap)
    Check(content)
    local slot = line:AddChildToHorizontalBox(content)
    slot:SetVerticalAlignment(Pieces.MIDDLE)
    slot:SetPadding({ Left = gap, Top = 0, Right = 0, Bottom = 0 })
    return slot
end

-- The game's buttons have their own tooltips. Only works before the button is on the screen.
function Pieces.AddTooltip(button, words) button.TooltipTextGCMC = FText(words) end

return Pieces

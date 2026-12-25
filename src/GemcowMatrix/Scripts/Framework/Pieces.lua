--[[
    Pieces
    Makes the game's own buttons, text and other pieces, and the engine's plain boxes to put them in.

    An owner is the window a piece is made for, and has to be on the screen for it to show.
]]

local Pieces = {}

local TEXT_STYLES = "/Game/AGCMC/UIMisc/TextStyles/TS_Text_"

Pieces.BUTTON_CLASS = "/Game/AGCMC/UIMisc/WBPs/WBP_GCMCButton.WBP_GCMCButton_C"
Pieces.TEXT_CLASS = "/Game/AGCMC/UIMisc/TextStyles/WBP_GCMCText.WBP_GCMCText_C"
Pieces.WINDOW_CLASS = "/Game/AGCMC/UIMisc/WBPs/WBP_GCMCWindow.WBP_GCMCWindow_C"

-- The engine's numbers for these.
Pieces.FILL, Pieces.LEFT, Pieces.UP, Pieces.MIDDLE, Pieces.RIGHT, Pieces.DOWN = 0, 1, 1, 2, 3, 3
Pieces.HIDDEN, Pieces.CLICK_THROUGH = 1, 3 -- hidden things don't take up any space
Pieces.ONLY_INSIDE = 4 -- clicks go through it, but not through what's inside it

function Pieces.IsReal(object) return object ~= nil and object:IsValid() end

-- The game may not have loaded this yet, so load it if it's missing.
function Pieces.Class(path)
    local class = StaticFindObject(path)
    if not Pieces.IsReal(class) then
        LoadAsset(path:match("^[^.]+"))
        class = StaticFindObject(path)
    end
    if not Pieces.IsReal(class) then error(path .. " wasn't found") end
    return class
end

-- Loads a picture, a text style or anything else that isn't a class.
function Pieces.Load(path) return Pieces.Class(path .. "." .. path:match("[^/]+$")) end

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

-- Size is one of the game's own: SS, S, M, L, XL, XXL or XXXL.
function Pieces.Text(controller, words, size)
    local text = Pieces.Make(Pieces.TEXT_CLASS, controller)
    if size then text.TextStyle = Pieces.Load(TEXT_STYLES .. size) end
    text.Text = FText(words)
    text:SetVisibility(Pieces.CLICK_THROUGH)
    return text
end

-- A button with either words or a picture on it.
function Pieces.Button(controller, words, picture)
    local button = Pieces.Make(Pieces.BUTTON_CLASS, controller)
    button.Text = FText(words or "")
    button.TextWithButton = false
    button.EnableIcon = picture ~= nil
    if picture then button.Texture = Pieces.Load(picture) end
    return button
end

-- A plain box of one colour.
function Pieces.Block(owner, colour)
    local block = Pieces.Plain("Image", owner)
    block:SetColorAndOpacity(colour)
    block:SetVisibility(Pieces.CLICK_THROUGH)
    return block
end

-- Picture is a path, or one that's already loaded.
function Pieces.Picture(owner, picture, colour)
    local image = Pieces.Block(owner, colour)
    image:SetBrushFromTexture(type(picture) == "string" and Pieces.Load(picture) or picture, false)
    return image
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

return Pieces

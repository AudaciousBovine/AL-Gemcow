--[[
    Own Window
    A window that's all ours, drawn to look like the game's dark one with the diamond on top. It's put together from the
    engine's plain pieces. Only the pictures are the game's.

    - OwnWindow.New(player, width, height, layer) puts an empty one in the middle of the screen, and fades it in.
    - window:Put(piece, side, across, top, width, height) puts something in it. Side is OwnWindow.LEFT, MIDDLE or RIGHT:
      what it stays lined up with if the window gets wider. Across is how far it is from there, and top is how far down.
      Leave out the width and height to let it be its own size, so it grows away from its side.
    - window:Widen(width) makes the window wider. It stays in the middle.
    - window:Holder() is what to make its pieces for, or nil once it's gone. window:Close() fades it out.
]]

local Fade = require("Framework.Fade")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnWindow = {}
OwnWindow.__index = OwnWindow

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local BASE, DIAMOND = TEXTURES .. "T_GFWindow_Base", TEXTURES .. "T_WindowRec_New"
local BASE_EDGE = { Left = 0.0, Top = 0.03, Right = 0.0, Bottom = 0.03 } -- how much of the picture is its lines
local BLUR, BLUR_EDGES = 3.0, { Left = 4, Top = 14, Right = 4, Bottom = 4 }
local DIAMOND_SIZE, DIAMOND_UP = 25, -6.5 -- the game's own, so it sits on the line
local CENTRE = { X = 0.5, Y = 0.5 }

OwnWindow.LEFT, OwnWindow.MIDDLE, OwnWindow.RIGHT = 0.0, 0.5, 1.0

function OwnWindow.New(player, width, height, layer)
    local self = setmetatable({}, OwnWindow)
    local holder = Pieces.Make(Pieces.TEXT_CLASS, player) -- only used as something to hold the rest
    local screen, layers = Pieces.Plain("CanvasPanel", holder), Pieces.Plain("Overlay", holder)
    self.Inside = Pieces.Plain("CanvasPanel", holder)

    local base = Pieces.Stretched(holder, BASE, BASE_EDGE, Style.Colour.White)
    base:SetVisibility(Pieces.VISIBLE) -- so clicks don't reach what's behind the window
    local blur = Pieces.Plain("BackgroundBlur", holder)
    blur:SetBlurStrength(BLUR)
    blur:SetApplyAlphaToBlur(true) -- so it fades along with the window
    blur:SetVisibility(Pieces.CLICK_THROUGH)
    local diamond = Pieces.InBox(holder, Pieces.Picture(holder, DIAMOND, Style.Colour.Diamond), DIAMOND_SIZE,
        DIAMOND_SIZE)
    diamond:SetRenderTranslation({ X = 0, Y = DIAMOND_UP })
    diamond:SetVisibility(Pieces.CLICK_THROUGH)

    Pieces.Layer(layers, base, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(layers, blur, Pieces.FILL, Pieces.FILL, BLUR_EDGES)
    Pieces.Layer(layers, self.Inside, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(layers, diamond, Pieces.MIDDLE, Pieces.UP)

    local slot = screen:AddChildToCanvas(layers)
    slot:SetAnchors({ Minimum = CENTRE, Maximum = CENTRE })
    slot:SetAlignment(CENTRE)
    slot:SetSize({ X = width, Y = height })
    self.Slot, self.Height = slot, height
    for _, piece in ipairs({ holder, screen, layers, self.Inside }) do piece:SetVisibility(Pieces.ONLY_INSIDE) end
    holder.WidgetTree.RootWidget = screen
    holder:AddToViewport(layer)
    self.Path = holder:GetFullName():match("^%S+%s+(.+)$")
    self.Fade = Fade.New(function(opacity)
        local now = self:Holder()
        if not now then return false end
        now:SetRenderOpacity(opacity)
    end, 0)
    self.Fade:To(1, Style.Fade.In)
    return self
end

function OwnWindow:Put(piece, side, across, top, width, height)
    local slot, corner = self.Inside:AddChildToCanvas(piece), { X = side, Y = 0.0 }
    slot:SetAnchors({ Minimum = corner, Maximum = corner })
    slot:SetAlignment(corner)
    slot:SetPosition({ X = side == OwnWindow.RIGHT and -across or across, Y = top })
    if width then slot:SetSize({ X = width, Y = height }) else slot:SetAutoSize(true) end
end

function OwnWindow:Widen(width) self.Slot:SetSize({ X = width, Y = self.Height }) end

-- Asked for by name each time, since a window that's gone can leave something else at its address.
function OwnWindow:Holder()
    local holder = StaticFindObject(self.Path)
    return Pieces.IsReal(holder) and holder:IsInViewport() and holder or nil
end

function OwnWindow:Close()
    local holder = self:Holder()
    if not holder then return end
    holder:SetVisibility(Pieces.CLICK_THROUGH) -- nothing on it can be clicked twice
    self.Fade:To(0, Style.Fade.Out, function()
        local now = self:Holder()
        if now then now:RemoveFromParent() end
    end)
end

return OwnWindow

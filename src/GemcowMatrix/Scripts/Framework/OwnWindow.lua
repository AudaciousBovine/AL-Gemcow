--[[
    Own Window
    A window that's all ours, a dark one that fades out at the sides, with the diamond on top. It's put together from
    the engine's plain pieces. Only the pictures are the game's.

    - OwnWindow.New(player, width, height, layer) puts an empty one in the middle of the screen, and fades it in.
    - window:Put(piece, side, across, top, width, height) puts something in it. Side is OwnWindow.LEFT, MIDDLE or RIGHT:
      what it stays lined up with if the window gets wider. Across is how far it is from there, and top is how far down.
      Leave out the width and height to let it be its own size, so it grows away from its side.
    - window:Widen(width) makes the window wider, and window:Resize(width, height) sets both. It stays in the middle.
    - window:Holder() is what to make its pieces for, or nil once it's gone. window:Close() fades it out.
]]

local OwnScreen = require("Framework.OwnScreen")
local Panel = require("Framework.Panel")

local OwnWindow = {}
OwnWindow.__index = OwnWindow

local CENTRE = { X = 0.5, Y = 0.5 }

OwnWindow.LEFT, OwnWindow.MIDDLE, OwnWindow.RIGHT = 0.0, 0.5, 1.0

function OwnWindow.New(player, width, height, layer)
    local self = setmetatable({ Height = height }, OwnWindow)
    self.Screen = OwnScreen.New(player, layer)
    local panel
    panel, self.Inside = Panel.Make(self:Holder(), true)
    self.Slot = self.Screen.Canvas:AddChildToCanvas(panel)
    self.Slot:SetAnchors({ Minimum = CENTRE, Maximum = CENTRE })
    self.Slot:SetAlignment(CENTRE)
    self:Widen(width)
    return self
end

function OwnWindow:Put(piece, side, across, top, width, height)
    local slot, corner = self.Inside:AddChildToCanvas(piece), { X = side, Y = 0.0 }
    slot:SetAnchors({ Minimum = corner, Maximum = corner })
    slot:SetAlignment(corner)
    slot:SetPosition({ X = side == OwnWindow.RIGHT and -across or across, Y = top })
    if width then slot:SetSize({ X = width, Y = height }) else slot:SetAutoSize(true) end
end

function OwnWindow:Widen(width) self:Resize(width, self.Height) end

function OwnWindow:Resize(width, height)
    self.Height = height
    self.Slot:SetSize({ X = width, Y = height })
end

function OwnWindow:Holder() return self.Screen:Holder() end

function OwnWindow:Close() self.Screen:Close() end

return OwnWindow

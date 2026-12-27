--[[
    Own Screen
    An empty layer over the whole screen to put our own pieces on. It fades in, and fades out when it's closed.

    - OwnScreen.New(player, layer) puts one up. screen.Canvas is a "CanvasPanel" to put things on.
    - screen:Holder() is what to make its pieces for, or nil once it's gone. screen:Close() takes it down.
]]

local Fade = require("Framework.Fade")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnScreen = {}
OwnScreen.__index = OwnScreen

function OwnScreen.New(player, layer)
    local self = setmetatable({}, OwnScreen)
    local holder = Pieces.Make(Pieces.TEXT_CLASS, player) -- only used as something to hold the rest
    self.Canvas = Pieces.Plain("CanvasPanel", holder)
    self.Canvas:SetVisibility(Pieces.ONLY_INSIDE)
    holder:SetVisibility(Pieces.ONLY_INSIDE)
    holder.WidgetTree.RootWidget = self.Canvas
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

-- Asked for by name each time, since a window that's gone can leave something else at its address.
function OwnScreen:Holder()
    local holder = StaticFindObject(self.Path)
    return Pieces.IsReal(holder) and holder:IsInViewport() and holder or nil
end

function OwnScreen:Close()
    local holder = self:Holder()
    if not holder then return end
    holder:SetVisibility(Pieces.CLICK_THROUGH) -- nothing on it can be clicked twice
    self.Fade:To(0, Style.Fade.Out, function()
        local now = self:Holder()
        if now then now:RemoveFromParent() end
    end)
end

return OwnScreen

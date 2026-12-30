--[[
    Own Screen
    An empty layer over the whole screen to put our own pieces on. It fades in, and fades out when it's closed.

    - OwnScreen.New(player, layer) puts one up. screen.Canvas is a "CanvasPanel" to put things on.
    - OwnScreen.Make(player) is one that isn't up yet, for a menu that fades its parts by itself. Gives back the game's
      piece too. Call its AddToViewport once everything's on it, so nothing half done is left behind.
    - screen:Cover(colour) puts a see-through colour behind everything on it, and stops clicks from going through.
    - screen:Stage(width, height) is a "CanvasPanel" that big in the middle, to put everything on. It shrinks to fit
      on a narrow screen.
    - screen:Holder() is what to make its pieces for, or nil once it's gone. screen:Close() takes it down.
      screen:Remove() does that right away, without a fade. One from Make only has Remove.
]]

local ByName = require("Framework.ByName")
local Fade = require("Framework.Fade")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local Style = require("Framework.Style")

local OwnScreen = {}
OwnScreen.__index = OwnScreen

local BEHIND = -1

function OwnScreen.Make(player)
    local self = setmetatable({}, OwnScreen)
    local holder = Pieces.Make(Pieces.TEXT_CLASS, player) -- only used as something to hold the rest
    self.Canvas = Pieces.Plain("CanvasPanel", holder)
    self.Canvas:SetVisibility(Pieces.ONLY_INSIDE)
    holder:SetVisibility(Pieces.ONLY_INSIDE)
    holder.WidgetTree.RootWidget = self.Canvas
    self.Path = ByName.PathOf(holder)
    return self, holder
end

function OwnScreen.New(player, layer)
    local self, holder = OwnScreen.Make(player)
    holder:AddToViewport(layer)
    self.Fade = Fade.New(function(opacity)
        local now = self:Holder()
        if not now then return false end
        now:SetRenderOpacity(opacity)
    end, 0)
    self.Fade:To(1, Style.Fade.In)
    return self
end

function OwnScreen:Cover(colour)
    local owner = self:Holder()
    for _, piece in ipairs({ Pieces.Block(owner, colour), Pieces.ClickCatcher(owner) }) do
        Place.Everywhere(self.Canvas, piece):SetZOrder(BEHIND)
    end
end

function OwnScreen:Stage(width, height)
    local owner, library, edges = self:Holder(), Pieces.LayoutLibrary(), Style.Space.Large * 2
    local stage = Pieces.Plain("CanvasPanel", owner)
    stage:SetVisibility(Pieces.ONLY_INSIDE)
    Place.From(self.Canvas, stage, Place.CENTRE, Place.CENTRE, 0, 0, width, height)
    local size, real = library:GetViewportSize(owner), library:GetViewportScale(owner)
    local scale = math.min(1, size.X / real / (width + edges), size.Y / real / (height + edges))
    stage:SetRenderScale({ X = scale, Y = scale })
    return stage
end

function OwnScreen:Holder() return ByName.OnScreen(self.Path) end

function OwnScreen:Remove()
    local holder = self:Holder()
    if holder then holder:RemoveFromParent() end
end

function OwnScreen:Close()
    local holder = self:Holder()
    if not holder then return end
    holder:SetVisibility(Pieces.CLICK_THROUGH) -- nothing on it can be clicked twice
    self.Fade:To(0, Style.Fade.Out, function() self:Remove() end)
end

return OwnScreen

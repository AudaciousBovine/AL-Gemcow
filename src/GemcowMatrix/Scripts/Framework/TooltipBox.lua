--[[
    Tooltip Box
    The small box with words that OwnTooltip shows by the mouse. This is how all of ours look.

    - TooltipBox.Open(player, words) fades one in by the mouse.
    - box:Follow() moves it to where the mouse is now, and keeps it on the screen. Call it once a frame.
    - box:Close() fades it out.
]]

local Dragging = require("Framework.Dragging")
local OwnScreen = require("Framework.OwnScreen")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local Style = require("Framework.Style")

local TooltipBox = {}
TooltipBox.__index = TooltipBox

local LAYER = 2000 -- above all of our menus and the game's, and below the black screen (see Curtain)
local BLACK = { R = 0.0, G = 0.0, B = 0.0, A = 0.85 } -- so it can be read over anything
local EDGES = Place.Edges(Style.Space.Medium, Style.Space.Small, Style.Space.Medium, Style.Space.Small)
local ACROSS, BELOW, ABOVE = 12, 24, 8 -- how far from the mouse's point, so the mouse isn't in the way

local function Draw(self, words)
    local holder = self.Screen:Holder()
    local piece = Pieces.Plain("Overlay", holder)
    Pieces.Layer(piece, Pieces.Block(holder, BLACK), Pieces.FILL, Pieces.FILL)
    Panel.AddLines(piece, holder)
    Pieces.Layer(piece, Pieces.Words(holder, words, Style.Text.Medium, Style.Colour.Text), Pieces.MIDDLE,
        Pieces.MIDDLE, EDGES)
    piece:SetVisibility(Pieces.CLICK_THROUGH) -- or it would be what the mouse is on
    self.Slot = Place.At(self.Screen.Canvas, piece, 0, 0)
    piece:ForceLayoutPrepass() -- so the engine works out its size now
    local size = piece:GetDesiredSize()
    self.Width, self.Height = size.X, size.Y
end

function TooltipBox.Open(player, words)
    local self = setmetatable({ Player = player, Screen = OwnScreen.New(player, LAYER) }, TooltipBox)
    local worked, problem = pcall(Draw, self, words)
    if not worked then
        self.Screen:Remove() -- so nothing half done stays on the screen
        error(problem, 0)
    end
    return self
end

-- Goes above the mouse if there's no room below it.
function TooltipBox:Follow()
    if not self.Screen:Holder() then return end
    local mouse = Pieces.LayoutLibrary():GetMousePositionOnViewport(self.Player)
    local width, height = Dragging.ScreenSize(self.Player)
    local x, y = mouse.X + ACROSS, mouse.Y + BELOW
    if y + self.Height > height then y = mouse.Y - ABOVE - self.Height end
    self.Slot:SetPosition({ X = math.max(0, math.min(x, width - self.Width)), Y = math.max(0, y) })
end

function TooltipBox:Close() self.Screen:Close() end

return TooltipBox

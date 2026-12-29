--[[
    Tooltip Box
    The small box with words that OwnTooltip shows by the mouse. This is how all of ours look.

    - TooltipBox.Open(player, words) fades one in by the mouse.
    - box:Follow() moves it to where the mouse is now, and keeps it on the screen. Call it once a frame.
    - box:Close() fades it out.

    How far it is from the pointer is TooltipX and TooltipY in config.lua. That's read each time one opens, so a change
    shows while Mod Configuration is still open.
]]

local Dragging = require("Framework.Dragging")
local ModsFolder = require("Framework.ModsFolder")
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
local POINTER_WIDTH, POINTER_HEIGHT = 24, 32 -- the game's (Slate/T_Cursor), in real pixels. Its top left corner clicks.
local NORMAL_X, NORMAL_Y = 0, 16 -- the same as in config.lua

-- With the normal ones if the file has a mistake in it.
local function ReadAway()
    local worked, mine = pcall(function() return dofile(ModsFolder.HOME .. "/config.lua").Features.MainMenu end)
    if not worked or type(mine) ~= "table" then mine = {} end
    return tonumber(mine.TooltipX) or NORMAL_X, tonumber(mine.TooltipY) or NORMAL_Y
end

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
    self.X, self.Y = ReadAway()
    local worked, problem = pcall(Draw, self, words)
    if not worked then
        self.Screen:Remove() -- so nothing half done stays on the screen
        error(problem, 0)
    end
    return self
end

-- To the right or below, or the same distance the other way if there's no room there.
local function PickSide(middle, away, size, room)
    if middle + away + size <= room then return middle + away end
    if middle - away - size >= 0 then return middle - away - size end
    return math.max(0, room - size) -- no room either way, so up against the edge
end

function TooltipBox:Follow()
    if not self.Screen:Holder() then return end
    local library = Pieces.LayoutLibrary()
    local mouse, scale = library:GetMousePositionOnViewport(self.Player), library:GetViewportScale(self.Player)
    local width, height = Dragging.ScreenSize(self.Player)
    self.Slot:SetPosition({
        X = PickSide(mouse.X + POINTER_WIDTH / 2 / scale, self.X, self.Width, width),
        Y = PickSide(mouse.Y + POINTER_HEIGHT / 2 / scale, self.Y, self.Height, height),
    })
end

function TooltipBox:Close() self.Screen:Close() end

return TooltipBox

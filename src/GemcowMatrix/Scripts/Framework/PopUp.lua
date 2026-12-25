--[[
    Pop Up
    A small window with a title to drag it by, something in the middle, and a close button at the bottom
    left. Whatever opens it fills in the middle. The title and tooltips are tags for the mod's own words.
]]

local Dragging = require("Framework.Dragging")
local Icons = require("Framework.Icons")
local Localization = require("Framework.Localization")
local Pieces = require("Framework.Pieces")

local PopUp = {}
PopUp.__index = PopUp

PopUp.SIDE = 16 -- the space around what's in the middle

local LAYER = 1001 -- above a mod's other windows
local TITLE_HEIGHT, BUTTON_SIZE, BUTTON_GAP = 50, 50, 8
local MIDDLE_OF_IT = { X = 0.5, Y = 0.5 }

function PopUp.New(title) return setmetatable({ Title = title, X = 50, Y = 50, Heard = {} }, PopUp) end

function PopUp:IsOurs(address) return Pieces.IsReal(self.Window) and self.Window:GetAddress() == address end

function PopUp:IsOpen() return Pieces.IsReal(self.Window) and self.Window:IsInViewport() end

function PopUp:OnClick(button, run)
    local address = button:GetAddress()
    self.Heard[address] = true
    self.Listen(address, run)
end

-- Stops hearing all of its buttons, or just the ones in the list.
function PopUp:Forget(list)
    for address in pairs(list or self.Heard) do
        self.Listen(address, nil)
        self.Heard[address] = nil
    end
end

function PopUp:Close()
    if self.Listen then self:Forget() end
    self.Heard = {}
    if Pieces.IsReal(self.Window) then self.Window:RemoveFromParent() end
    self.Window, self.Handle = nil, nil
end

-- A line of buttons. Each has a Tag for its tooltip, a Picture, what to Run, and maybe a Width and a Colour.
function PopUp:ButtonRow(buttons)
    local line = Pieces.Plain("HorizontalBox", self.Window)
    for i, info in ipairs(buttons) do
        local button = Pieces.Button(self.Player, nil, Icons.Path(info.Picture), nil, info.Colour)
        Pieces.AddTooltip(button, Localization.Text(info.Tag))
        self:OnClick(button, info.Run)
        local slot = line:AddChildToHorizontalBox(Pieces.InBox(self.Window,
            Pieces.Square(self.Window, button, BUTTON_SIZE), info.Width or BUTTON_SIZE, BUTTON_SIZE))
        slot:SetPadding({ Left = i > 1 and BUTTON_GAP or 0, Top = 0, Right = 0, Bottom = 0 })
    end
    return line
end

-- Listen(address, run) hears a button's clicks, or stops with nil. Fill(column) adds what goes in the middle.
-- Buttons are for the bottom right, if there are any.
function PopUp:Open(controller, listen, fill, buttons)
    self:Close()
    self.Player, self.Listen = controller, listen
    self.Window = Pieces.Window(controller)
    local column, title = Pieces.Plain("VerticalBox", self.Window), Pieces.Plain("Overlay", self.Window)
    local grip
    grip, self.Handle = Pieces.Handle(controller, self.Window)
    Pieces.Layer(title, grip, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(title, Pieces.Text(controller, Localization.Text(self.Title), "L"), Pieces.MIDDLE, Pieces.MIDDLE)
    column:AddChildToVerticalBox(Pieces.InBox(self.Window, title, nil, TITLE_HEIGHT))
    fill(column)
    local bottom = Pieces.Plain("Overlay", self.Window)
    local close = { Tag = "Tip.Close", Picture = "T_ReturnIcon", Run = function() self:Close() end }
    Pieces.Layer(bottom, self:ButtonRow({ close }), Pieces.LEFT, Pieces.MIDDLE)
    if buttons then Pieces.Layer(bottom, self:ButtonRow(buttons), Pieces.RIGHT, Pieces.MIDDLE) end
    column:AddChildToVerticalBox(bottom):SetPadding(
        { Left = PopUp.SIDE, Top = 8, Right = PopUp.SIDE, Bottom = PopUp.SIDE })
    self.Window.NamedSlot:SetContent(column)
    self.Window:SetVisibility(Pieces.VISIBLE) -- clicks on it don't reach what's behind
    self.Window:AddToViewport(LAYER)
end

-- Once everything's in it, so its size is known.
function PopUp:Place()
    self.X, self.Y = Dragging.Place(self.Window, self.Player, MIDDLE_OF_IT, self.X, self.Y)
end

-- If that was the title, starts dragging the window. Gives back whether it was.
function PopUp:OnPress(address, attempt)
    if not (self:IsOpen() and self.Handle:GetAddress() == address) then return false end
    Dragging.Start(self.Window, self.Player, self.Handle, MIDDLE_OF_IT, self.X, self.Y,
        function(x, y) self.X, self.Y = x, y end, function() end, attempt)
    return true
end

return PopUp

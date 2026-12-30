--[[
    Scroll Anywhere
    The wheel only reaches a list while the mouse is on something in it. This makes it work on the empty parts of the
    screen too.

    It's an unseen "ScrollBox" that covers the whole screen, behind everything else. Turning the wheel over it moves it,
    and each frame the list is moved by the same amount and the unseen one goes back to its middle. So there's no key
    to listen for, and a list still gets the wheel itself when the mouse is on it.

    - ScrollAnywhere.New(owner, canvas, list) makes one. Add it before the pieces that go over it.
    - wheel:Look() is for each frame.
    - wheel:Use(isUsed) turns it on or off, such as while the list isn't showing.
]]

local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")

local ScrollAnywhere = {}
ScrollAnywhere.__index = ScrollAnywhere

local MIDDLE = 10000 -- far more than the wheel can turn in one frame

function ScrollAnywhere.New(owner, canvas, list)
    local wheel = Pieces.Plain("ScrollBox", owner)
    -- Before it's on the screen, since these are only read when it's first drawn.
    wheel.bIsFocusable = false -- so clicking on nothing doesn't take the keys from the game's window
    wheel.bAllowRightClickDragScrolling = false
    wheel:SetScrollbarVisibility(Pieces.HIDDEN)
    wheel:AddChild(Pieces.InBox(owner, Pieces.Plain("Spacer", owner), 1, MIDDLE * 2)) -- always taller than the screen
    Place.Everywhere(canvas, wheel)
    wheel:SetScrollOffset(MIDDLE)
    return setmetatable({ Wheel = wheel, List = list, Before = MIDDLE }, ScrollAnywhere)
end

function ScrollAnywhere:Look()
    local now = self.Wheel:GetScrollOffset()
    local moved = now - self.Before
    self.Before = now
    if moved == 0 then return end
    self.Wheel:SetScrollOffset(MIDDLE)
    self.Before = MIDDLE
    -- A jump this big is the engine putting it back to the top, not the wheel.
    if math.abs(moved) > MIDDLE / 2 then return end
    local list = self.List
    list:SetScrollOffset(math.max(0, math.min(list:GetScrollOffsetOfEnd(), list:GetScrollOffset() + moved)))
end

function ScrollAnywhere:Use(isUsed) self.Wheel:SetVisibility(isUsed and Pieces.VISIBLE or Pieces.HIDDEN) end

return ScrollAnywhere

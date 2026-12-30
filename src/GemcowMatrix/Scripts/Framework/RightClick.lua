--[[
    Right Click
    Whether something was right clicked. The engine's plain pieces can't tell a script about those, so this hears the
    button itself, and goes by what the mouse is on.

    - RightClick.New() is for one thing that can be right clicked. Each needs its own.
    - click:Look(isOver) is true once when it was just right clicked. Call it once a frame, even while it shouldn't do
      anything, or a click from then counts later. IsOver is whether the mouse is on it now.
    - click:IsNear() is whether the mouse is on it, or was a moment ago.
]]

local Presses = require("Framework.Presses")

local RightClick = {}
RightClick.__index = RightClick

local Count = Presses.Of("RIGHT_MOUSE_BUTTON")

-- Pressing the right button makes the engine lose track of what the mouse is on, sometimes before we hear about the
-- click. So this many frames after the mouse was on it still count.
local NEAR = 8
local last -- the one the mouse was on last, since the next one can be that close

function RightClick.New() return setmetatable({ Count = Count(), Near = 0 }, RightClick) end

function RightClick:IsNear() return self.Near > 0 end

function RightClick:Look(isOver)
    local count = Count()
    local isNew = count ~= self.Count
    self.Count = count
    self.Near = isOver and NEAR or math.max(0, self.Near - 1)
    if isOver then last = self end
    return isNew and last == self and self:IsNear()
end

return RightClick

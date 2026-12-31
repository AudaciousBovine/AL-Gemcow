--[[
    Mouse On
    Whether the mouse is on something. This is the only file that asks the engine, so there's one place to fix it.

    - MouseOn.New() is for one thing. Whatever owns the thing makes it, and everything else reads the owner's answer.
    - mouse:Look(piece) asks if the mouse is on the piece now, and keeps the answer in mouse.IsOver. Call it once a
      frame.
    - MouseOn.Ask(piece) is for asking only once, such as when a key is pressed.
]]

local MouseOn = {}
MouseOn.__index = MouseOn

function MouseOn.New() return setmetatable({ IsOver = false }, MouseOn) end

function MouseOn.Ask(piece) return piece:IsHovered() end

function MouseOn:Look(piece)
    self.IsOver = MouseOn.Ask(piece)
    return self.IsOver
end

return MouseOn

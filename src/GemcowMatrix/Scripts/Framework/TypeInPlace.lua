--[[
    Type In Place
    A box that takes the place of a name while you type a new one. Enter keeps what's typed. Clicking anywhere else, or
    the screen being asked to cancel, leaves the name how it was.

    - TypeInPlace.New(owner, look) is one, with its words picked. Look is the same as for OwnTextBox.
    - typing.Piece is what goes on the screen, and typing:Words() is what's typed, without spaces around it.
    - typing:Look() is for each frame. Gives back "Keep" after Enter and "Stop" after a click somewhere else. Whoever
      made it takes it away then.
    - typing:Again() is for a name that can't be used. It puts the cursor back, instead of taking the box away.
]]

local OwnTextBox = require("Framework.OwnTextBox")
local Presses = require("Framework.Presses")

local TypeInPlace = {}
TypeInPlace.__index = TypeInPlace

local UNTIL_TYPING = 2 -- frames until the typing cursor can go in the box
-- Enter takes the cursor out of the box, the same as clicking somewhere else, and a script hears about the key a little
-- before or after that. So they count as one if they're this many frames apart.
local NEAR = 8

local EnterCount = Presses.Of("RETURN")

function TypeInPlace.New(owner, look)
    look.PicksAll = true
    local self = setmetatable({ Box = OwnTextBox.Make(owner, look) }, TypeInPlace)
    self.Piece = self.Box.Piece
    self:Again()
    return self
end

function TypeInPlace:Again()
    self.Frames, self.HadCursor, self.SinceCursor = 0, false, 0
    self.Enters, self.SinceEnter = EnterCount(), math.huge
end

function TypeInPlace:Words() return self.Box:Trimmed() end

function TypeInPlace:Look()
    self.Box:Look()
    self.Frames = self.Frames + 1
    if self.Frames == UNTIL_TYPING then self.Box:Focus() end
    local enters = EnterCount()
    self.SinceEnter = enters ~= self.Enters and 0 or self.SinceEnter + 1
    self.Enters = enters
    if self.Box:HasCursor() then
        self.HadCursor, self.SinceCursor = true, 0
        return nil
    end
    if not self.HadCursor then return nil end
    self.SinceCursor = self.SinceCursor + 1
    if self.SinceEnter <= NEAR then return "Keep" end
    return self.SinceCursor > NEAR and "Stop" or nil
end

return TypeInPlace

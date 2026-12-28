--[[
    Escape Guard
    Lets something on our screen have Escape to itself, such as a list that's open. The game's own window is still
    behind ours, and Escape closes that. The game can tie a window's Escape to a button, and leaves it alone while that
    button can't be used. So this ties it to a tiny piece of ours that can't be seen.

    - EscapeGuard.New(owner, canvas, window) is one. Window is the full name of the game's window. Leave
      it out if there isn't one, and it only listens.
    - guard:Block(true) stops Escape from closing it, and guard:Block(false) lets it again.
    - guard:WasPressed() is whether Escape was pressed since it was blocked, or since the last time this was asked.
    - guard:Release() is for when our screen closes. Escape goes back to normal.
]]

local Pieces = require("Framework.Pieces")

local EscapeGuard = {}
EscapeGuard.__index = EscapeGuard

local LIBRARY = "/Script/GCMC.Default__EscInteractionLibrary"
local WAIT = 2 -- frames before Escape works again, so the press that closed our list doesn't also close the window

local presses = 0

RegisterKeyBind(Key.ESCAPE, function()
    ExecuteInGameThread(function() presses = presses + 1 end)
end)

local function PathOf(object) return object:GetFullName():match("^%S+%s+(.+)$") end

-- Asked for by name each time, since a window that's gone can leave something else at its address.
local function Find(path)
    local object = StaticFindObject(path)
    return Pieces.IsReal(object) and object or nil
end

function EscapeGuard.New(owner, canvas, window)
    local self = setmetatable({ Window = window, IsBlocked = false, Seen = presses }, EscapeGuard)
    local piece = Pieces.Block(owner, { R = 0.0, G = 0.0, B = 0.0, A = 0.0 })
    piece:SetVisibility(Pieces.VISIBLE)
    canvas:AddChildToCanvas(piece):SetSize({ X = 1, Y = 1 })
    self.Piece = PathOf(piece)
    self:TieTo(piece)
    return self
end

function EscapeGuard:TieTo(piece)
    local window = self.Window and Find(self.Window)
    if window then StaticFindObject(LIBRARY):SetEscWindowControl(window, window, piece, false) end
end

local function Allow(self, isAllowed)
    local piece = Find(self.Piece)
    if not piece then return end
    piece:SetIsEnabled(isAllowed)
    piece:SetVisibility(isAllowed and Pieces.VISIBLE or Pieces.HIDDEN)
end

function EscapeGuard:Block(isBlocked)
    if isBlocked == self.IsBlocked then return end
    self.IsBlocked, self.Seen = isBlocked, presses
    if isBlocked then
        local piece = Find(self.Piece)
        if piece then self:TieTo(piece) end -- another screen over the same window may have taken it
        return Allow(self, false)
    end
    ExecuteInGameThreadAfterFrames(WAIT, function()
        if not self.IsBlocked then Allow(self, true) end
    end)
end

function EscapeGuard:WasPressed()
    local isNew = presses ~= self.Seen
    self.Seen = presses
    return isNew
end

-- Tied to the window itself, which can always be used.
function EscapeGuard:Release() self:TieTo(self.Window and Find(self.Window)) end

return EscapeGuard

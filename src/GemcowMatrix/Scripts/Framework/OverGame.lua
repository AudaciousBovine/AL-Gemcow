--[[
    Over Game
    For a menu of ours that goes over one of the game's. The game's stays open behind it where it can't be seen, since
    it still does the work, and it comes back if ours ever fails.

    - OverGame.New(window) is for one of the game's windows. over.Path is its name.
    - over:Window() is that window, or nil once it's gone. over:Is(window) is whether another one is the same.
    - over:Hide(piece, was) hides the window, or something on it, and clicks go through it then. It's safe to do again
      if the game shows it. Was is the visibility it gets back, for one the game can use again after ours has closed.
      Leave it out for the one it has now. With false it still gets clicks.
    - over:Show() puts back everything it hid.
    - OverGame.Runner(name, giveBack, attempt, log) gives back Run(what, fn), for everything our menu does. If something
      doesn't work, it runs giveBack, so there's always a menu you can use. Name is what the game's is called in the
      log. Run gives back whether it worked.
]]

local ByName = require("Framework.ByName")
local Pieces = require("Framework.Pieces")

local OverGame = {}
OverGame.__index = OverGame

function OverGame.New(window) return setmetatable({ Path = ByName.PathOf(window), Hidden = {} }, OverGame) end

function OverGame:Window() return ByName.Find(self.Path) end

function OverGame:Is(window) return ByName.PathOf(window) == self.Path end

function OverGame:Hide(piece, was)
    local path = ByName.PathOf(piece)
    local known = self.Hidden[path]
    if not known then -- only the first time, since it's already hidden after that
        if was == nil then was = piece:GetVisibility() end
        known = { Was = was }
        self.Hidden[path] = known
    end
    if known.Was then piece:SetVisibility(Pieces.CLICK_THROUGH) end
    piece:SetRenderOpacity(0.0)
end

function OverGame:Show()
    for path, known in pairs(self.Hidden) do
        local piece = ByName.Find(path)
        if piece then
            if known.Was then piece:SetVisibility(known.Was) end
            piece:SetRenderOpacity(1.0)
        end
    end
    self.Hidden = {}
end

function OverGame.Runner(name, giveBack, attempt, log)
    return function(what, fn)
        if attempt(what, fn) then return true end
        attempt("Going back to the game's " .. name, giveBack)
        log("The game's own " .. name .. " is back.")
        return false
    end
end

return OverGame

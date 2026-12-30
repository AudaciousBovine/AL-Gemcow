--[[
    Fade Swap
    Changes what's on part of a screen while nobody can see it: fades it out, changes it, and fades it back in. For
    something that's only there once, like a title or a whole page. FadeShow is for one that comes or goes. The times
    are in Style.Fade.

    - FadeSwap.New(isShown) is for one part of a screen. IsShown is whether there's anything to see on it yet.
    - swap:Run(pieces, change) does it. Pieces are what fades. Change runs in between, and gives back false if there's
      nothing to show now, so it stays faded out. If it's run again before the change, only the new change happens.
    - swap.IsLeaving is true until the change, for not reacting to the mouse anymore.

    It stops if the screen is gone, and then the change never runs.
]]

local ByName = require("Framework.ByName")
local Fade = require("Framework.Fade")
local Style = require("Framework.Style")

local FadeSwap = {}
FadeSwap.__index = FadeSwap

function FadeSwap.New(isShown)
    local self = setmetatable({ Paths = {} }, FadeSwap)
    self.Fade = Fade.New(function(opacity)
        for path in pairs(self.Paths) do
            local piece = ByName.Find(path)
            if not piece then return false end
            piece:SetRenderOpacity(opacity)
        end
    end, isShown and 1 or 0)
    return self
end

function FadeSwap:Run(pieces, change)
    -- Added to the ones that are still fading from before, so none of them get left halfway.
    for _, piece in ipairs(pieces) do self.Paths[ByName.PathOf(piece)] = true end
    self.Change = change
    if self.IsLeaving then return end
    self.IsLeaving = true
    self.Fade:To(0, Style.Fade.Out, function()
        self.IsLeaving = false
        if self.Change() == false then return end
        self.Fade:To(1, Style.Fade.In, function() self.Paths = {} end)
    end)
end

return FadeSwap

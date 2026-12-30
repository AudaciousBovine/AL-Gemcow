--[[
    Fade Show
    Shows and hides a piece on one of our screens with a quick fade, so it doesn't pop. The times are in Style.Fade.
    While it's fading out it can't be clicked anymore.

    - FadeShow.New(piece, visibility, isShown, seconds) is for one. Visibility is how it is while it's shown, one of the
      numbers from Pieces. IsShown is how it starts, without a fade. Seconds is for a different time than those, both
      ways.
    - shown:Show(isShown, done) fades it in or out. Done runs once it's there, unless it changed again before that, or
      the screen it's on is gone.
    - shown:Set(isShown) does it right away, for before anyone can see it.
    - shown:Away() fades it out, and takes it off the screen for good.

    Keep one for each piece, and use it for all of its fades. Two of them would pull it both ways.
]]

local ByName = require("Framework.ByName")
local Fade = require("Framework.Fade")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local FadeShow = {}
FadeShow.__index = FadeShow

function FadeShow.New(piece, visibility, isShown, seconds)
    local self = setmetatable({ Piece = piece, Visibility = visibility, Seconds = seconds }, FadeShow)
    self:Set(isShown)
    return self
end

-- Only made once it's needed, since most things on a long list never fade.
local function FadeOf(self)
    if self.Fade then return self.Fade end
    local path = ByName.PathOf(self.Piece)
    self.Path = path
    self.Fade = Fade.New(function(opacity)
        local piece = ByName.Find(path)
        if not piece then return false end -- the screen it was on is gone
        piece:SetRenderOpacity(opacity)
    end, self.IsShown and 1 or 0)
    return self.Fade
end

function FadeShow:Set(isShown)
    self.IsShown = isShown
    if self.Fade then self.Fade:Set(isShown and 1 or 0) end
    self.Piece:SetVisibility(isShown and self.Visibility or Pieces.HIDDEN)
end

function FadeShow:Show(isShown, done)
    if isShown == self.IsShown then return end
    local fade = FadeOf(self)
    self.IsShown = isShown
    self.Piece:SetVisibility(isShown and self.Visibility or Pieces.CLICK_THROUGH)
    local seconds = self.Seconds or isShown and Style.Fade.In or Style.Fade.Out
    fade:To(isShown and 1 or 0, seconds, function()
        local piece = not isShown and ByName.Find(self.Path)
        if piece then piece:SetVisibility(Pieces.HIDDEN) end
        if done then done() end
    end)
end

function FadeShow:Away()
    self:Show(false, function()
        local piece = ByName.Find(self.Path)
        if piece then piece:RemoveFromParent() end
    end)
end

return FadeShow

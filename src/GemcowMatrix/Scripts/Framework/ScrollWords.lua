--[[
    Scroll Words
    Some words on one line that can be too long for it. Up to 24 characters they get smaller to fit, the same as
    OneLine. Longer ones stay as big as 24 would be and are cut off at the edge, and slide along while the mouse is on
    them.

    - ScrollWords.New(owner, words, preset, colour, width) is one, that wide. words.Piece is what goes on the screen.
      Preset is from Style.Text, and colour from Style.Colour.
    - words:Look(seconds, isOver) moves them along. Run it once a frame. IsOver is whether the mouse is on them, or on
      whatever they're part of. It does nothing if they aren't too long, or while they're back at the start.
    - ScrollWords.MOST is that 24.
]]

local OneLine = require("Framework.OneLine")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local ScrollWords = { MOST = 24 }
ScrollWords.__index = ScrollWords

local CUT_OFF = 1 -- the engine's number for not showing what's outside of it
local SPEED = 80 -- how far they slide in a second
local REST = 1 -- seconds they stay still at each end
local BACK = 4 -- how many times quicker they go back once the mouse is gone
local MIDDLE_LEFT = { X = 0.0, Y = 0.5 }
local START = { X = 0, Y = 0 }

local function Length(words) return utf8.len(words) or #words end

function ScrollWords.New(owner, words, preset, colour, width)
    local self = setmetatable({ Width = width, Preset = preset, At = 0, Passed = 0 }, ScrollWords)
    self.Length = Length(words)
    self.Piece = OneLine(owner, self.Length > ScrollWords.MOST and "" or words, preset, colour, width)
    if self.Length <= ScrollWords.MOST then return self end
    -- A canvas lets them be as long as they need. The box around it cuts them off, and is as tall as any other line.
    local canvas = Pieces.Plain("CanvasPanel", owner)
    self.Words = Pieces.Words(owner, words, preset, colour)
    local slot = canvas:AddChildToCanvas(self.Words)
    slot:SetAnchors({ Minimum = MIDDLE_LEFT, Maximum = MIDDLE_LEFT })
    slot:SetAlignment(MIDDLE_LEFT)
    slot:SetAutoSize(true)
    canvas:SetVisibility(Pieces.CLICK_THROUGH)
    self.Piece:SetContent(canvas)
    self.Piece:SetClipping(CUT_OFF)
    return self
end

local function Measure(words)
    words:ForceLayoutPrepass() -- so the engine works out its size now
    return words:GetDesiredSize().X
end

-- How far they have to slide. Only works once they're on the screen.
local function Fit(self)
    local long = Measure(self.Words)
    if long <= 0 then return end
    local scale = math.min(1, self.Width / (long * ScrollWords.MOST / self.Length))
    self.Words.Font.Size = math.floor(self.Preset.Size * scale)
    self.Words:SetFont(self.Words.Font)
    self.Far = math.max(0, Measure(self.Words) - self.Width)
end

-- Stays, slides to the end, stays, and slides back.
local function PlaceAt(passed, far)
    local slide = far / SPEED
    passed = passed % ((REST + slide) * 2)
    if passed < REST then return 0 end
    if passed < REST + slide then return (passed - REST) * SPEED end
    if passed < REST * 2 + slide then return far end
    return far - (passed - REST * 2 - slide) * SPEED
end

function ScrollWords:Look(seconds, isOver)
    if not self.Words then return end
    if not self.Far then Fit(self) end
    if not self.Far or self.Far == 0 or not isOver and self.At == 0 then
        self.Passed = 0
        return
    end
    self.Passed = isOver and self.Passed + seconds or 0
    local at = isOver and PlaceAt(self.Passed, self.Far) or math.max(0, self.At - SPEED * BACK * seconds)
    if at == self.At then return end
    self.At = at
    self.Words:SetRenderTranslation(at > 0 and { X = -at, Y = 0 } or START)
end

return ScrollWords

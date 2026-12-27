--[[
    Slide
    Changes a few numbers smoothly at the same time, such as where something is and how big. It's quick at first, then
    settles. For something that only fades, there's Fade.

    - Slide.New(draw, now) is for one thing. Now is a table of the numbers it starts with, and draw(now) shows them.
    - Slide.Piece(piece, now) is one for a piece on the screen. X and Y are how far it is from its place, and it has a
      Scale and an Opacity too.
    - slide:To(goal, seconds, wait, done) goes from however it is now to the numbers in goal. Ones that aren't in it
      stay the same. Wait is how many seconds before it starts. Done runs once it's there. A new one takes over from
      one that isn't finished, and then the old one's done never runs.
    - slide:Look(seconds) moves it along. Run it once a frame. It does nothing while there's nothing to move.
]]

local Slide = {}
Slide.__index = Slide

local LONGEST_FRAME = 0.05 -- seconds, so a slow frame doesn't skip any of it

function Slide.New(draw, now)
    local self = setmetatable({ Draw = draw, Now = now }, Slide)
    draw(now)
    return self
end

function Slide.Piece(piece, now)
    local start = { X = 0, Y = 0, Scale = 1, Opacity = 1 }
    for name, number in pairs(now) do start[name] = number end
    return Slide.New(function(at)
        piece:SetRenderTranslation({ X = at.X, Y = at.Y })
        piece:SetRenderScale({ X = at.Scale, Y = at.Scale })
        piece:SetRenderOpacity(at.Opacity)
    end, start)
end

function Slide:To(goal, seconds, wait, done)
    local from = {}
    for name in pairs(goal) do from[name] = self.Now[name] end
    self.Going = { From = from, Goal = goal, Seconds = seconds, Passed = -(wait or 0), Done = done }
end

function Slide:Look(seconds)
    local going = self.Going
    if not going then return end
    going.Passed = going.Passed + math.min(seconds, LONGEST_FRAME)
    if going.Passed < 0 then return end
    local part = math.min(1, going.Passed / going.Seconds)
    local eased = 1 - (1 - part) ^ 3
    for name, goal in pairs(going.Goal) do
        self.Now[name] = part < 1 and going.From[name] + (goal - going.From[name]) * eased or goal
    end
    self.Draw(self.Now)
    if part < 1 then return end
    self.Going = nil
    if going.Done then going.Done() end
end

return Slide

--[[
    Fade
    Fades something in or out, so nothing on our menus pops. The times are in Style.Fade.

    - Fade.New(draw, opacity) is for one thing. Draw(opacity) shows it that see-through, from 0 to 1, and gives back
      false once the thing is gone. Opacity is how it starts.
    - fade:To(opacity, seconds, done) fades it from however it looks now, then runs done if there is one. A new one
      takes over from one that isn't finished, and then the old one's done never runs.
    - fade:Set(opacity) goes there right away, and stops one that isn't finished.

    - Fade.WhenSmooth(seconds, run) waits until the game has run smoothly for that long, then runs it with how long that
      took. For something that opens while the game's still loading, since the screen is black or frozen then.

    Only runs while something's fading or waiting, once a frame.
]]

local Fade = {}
Fade.__index = Fade

local LONGEST_FRAME = 0.05 -- seconds. A slow frame, like when the menu first loads, doesn't skip the fade.
local SLOW_FRAME, LONGEST_WAIT = 0.1, 5 -- seconds. It gives up waiting after that, in case the game is always slow.

function Fade.New(draw, opacity)
    local self = setmetatable({ Draw = draw, Now = opacity }, Fade)
    draw(opacity)
    return self
end

function Fade:To(opacity, seconds, done)
    local from, passed, last, mine = self.Now, 0, os.clock(), {}
    self.Going = mine
    seconds = seconds * math.abs(opacity - from) -- halfway there only takes half as long
    local function Next()
        if self.Going ~= mine then return end
        local now = os.clock()
        passed, last = passed + math.min(now - last, LONGEST_FRAME), now
        local part = seconds > 0 and math.min(1, passed / seconds) or 1
        self.Now = from + (opacity - from) * (1 - (1 - part) ^ 2) -- quick at first, then it settles
        local worked, isThere = pcall(self.Draw, self.Now)
        if worked and isThere == false then return end
        if worked and part < 1 then return ExecuteInGameThreadAfterFrames(1, Next) end
        if not worked then print("[GemcowMatrix] Fading didn't work: " .. tostring(isThere) .. "\n") end
        self.Now = opacity
        if done then done() end -- also when it didn't work, so nothing's left half closed
    end
    ExecuteInGameThreadAfterFrames(1, Next)
end

function Fade:Set(opacity)
    self.Going, self.Now = nil, opacity
    self.Draw(opacity)
end

function Fade.WhenSmooth(seconds, run)
    local start, last, smooth, waited = os.clock(), os.clock(), 0, 0
    local function Next()
        local now = os.clock()
        local frame = now - last
        last, waited = now, waited + math.min(frame, SLOW_FRAME) -- so one long freeze doesn't use it all up
        smooth = frame < SLOW_FRAME and smooth + frame or 0
        if smooth >= seconds or waited >= LONGEST_WAIT then return run(now - start) end
        ExecuteInGameThreadAfterFrames(1, Next)
    end
    ExecuteInGameThreadAfterFrames(1, Next)
end

return Fade

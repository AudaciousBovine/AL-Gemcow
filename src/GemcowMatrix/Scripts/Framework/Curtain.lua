--[[
    Curtain
    A black screen over everything, to hide a scene that isn't ready to be seen. Nothing under it can be clicked.

    - Curtain.Down(player, log) puts it up. Does nothing if it's already up.
    - Curtain.Lift(seconds) fades it out. Clicks go through it from the moment it starts.
    - Curtain.TakeOff() takes it off right away, even if it's already fading.
    - Curtain.IsDown() is whether it's up, and not lifting yet.
    - Curtain.WhenLifted(run) runs that once it starts lifting, whatever the reason. Gives back false if it isn't up.
    - Curtain.WhenGone(run) runs that once it can't be seen any more. Gives back false if it already can't be.

    It always comes off. It lifts by itself after LONGEST seconds, and it's taken off if its fade doesn't finish.
]]

local Fade = require("Framework.Fade")
local OwnScreen = require("Framework.OwnScreen")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local Curtain = {}

local LAYER = 3000 -- above everything, ours and the game's
local LONGEST = 5 -- seconds
local LONGEST_FADE = 2 -- seconds, before it's taken off without one

local black -- the one that's up, until it starts lifting
local last -- the same, until it's gone

local function RunAll(mine, callbacks)
    for _, run in ipairs(callbacks) do
        local worked, problem = pcall(run)
        if not worked then mine.Log("After the black screen didn't work: " .. tostring(problem)) end
    end
end

local function Finish(mine)
    if black ~= mine then return end
    black = nil
    mine.Lifted = os.clock()
    RunAll(mine, mine.OnLift)
end

local function Gone(mine)
    Finish(mine) -- in case the game took it off
    if last == mine then last = nil end
    RunAll(mine, mine.OnGone)
end

function Curtain.Lift(seconds)
    local mine = black
    if not mine then return end
    mine.Log(("Lifting the black screen after %.2f seconds."):format(os.clock() - mine.Since))
    Finish(mine) -- first, so what's under it starts even if the fade doesn't work
    local worked, problem = pcall(function()
        mine.Screen:Holder():SetVisibility(Pieces.CLICK_THROUGH)
        mine.Fade:To(0, seconds, function() mine.Screen:Remove() end)
    end)
    if worked then return end
    mine.Log("Fading the black screen didn't work: " .. tostring(problem))
    pcall(function() mine.Screen:Remove() end)
end

-- Once a frame while it's on the screen. Gives back whether to keep looking.
local function Check(mine)
    if not mine.Screen:Holder() then
        Gone(mine)
        return false
    end
    local now = os.clock()
    if mine.Lifted then
        if now - mine.Lifted >= LONGEST_FADE then mine.Screen:Remove() end
        return true
    end
    if now - mine.Since >= LONGEST then
        mine.Log("The black screen has been up too long.")
        Curtain.Lift(Style.Fade.Slow)
    end
    return true
end

local function Guard(mine)
    ExecuteInGameThreadAfterFrames(1, function()
        local worked, answer = pcall(Check, mine)
        if worked and answer then return Guard(mine) end
        if worked then return end
        mine.Log("Watching the black screen didn't work: " .. tostring(answer))
        pcall(function() mine.Screen:Remove() end)
        Gone(mine)
    end)
end

function Curtain.Down(player, log)
    if black then return end
    local screen, holder = OwnScreen.Make(player)
    holder:AddToViewport(LAYER)
    local mine = { Screen = screen, Log = log, Since = os.clock(), OnLift = {}, OnGone = {} }
    black, last = mine, mine
    Guard(mine) -- before anything else on it, so it comes off even if the rest doesn't work
    screen:Cover(Style.Colour.Black)
    mine.Fade = Fade.New(function(opacity)
        local now = screen:Holder()
        if not now then return false end
        now:SetRenderOpacity(opacity)
    end, 1)
end

function Curtain.TakeOff()
    if last then last.Screen:Remove() end
end

function Curtain.IsDown() return black ~= nil end

function Curtain.WhenLifted(run)
    if not black then return false end
    black.OnLift[#black.OnLift + 1] = run
    return true
end

function Curtain.WhenGone(run)
    if not last then return false end
    last.OnGone[#last.OnGone + 1] = run
    return true
end

return Curtain

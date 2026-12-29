--[[
    When Sharp
    The game shows a new scene blurry at first, and sharpens it while you're looking. This tells when that's done.

    WhenSharp(isWanted, run) looks until nothing is getting sharper any more, then runs it with how many seconds that
    took, and the most it saw at once. It stops for good, without running it, once isWanted() isn't true.

    Each look goes through every texture and model that's loaded, which takes about 5 ms, so only use it behind a black
    screen. Nothing is kept between looks, so it can't touch one the game has thrown away.
]]

local IsReal = require("Framework.Pieces").IsReal

local KIND = "StreamableRenderAsset" -- what the engine calls anything that can start blurry
local FRAMES_BETWEEN = 5
local LOOKS_TO_BE_SURE = 2 -- in a row

local function HowMany()
    local count = 0
    for _, asset in ipairs(FindAllOf(KIND) or {}) do
        if IsReal(asset) and asset.bHasStreamingUpdatePending then count = count + 1 end
    end
    return count
end

return function(isWanted, run)
    local start, most, sharp = os.clock(), 0, 0
    local function Look()
        if not isWanted() then return end
        local count = HowMany()
        most = math.max(most, count)
        sharp = count == 0 and sharp + 1 or 0
        if sharp >= LOOKS_TO_BE_SURE then return run(os.clock() - start, most) end
        ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN, Look)
    end
    Look()
end

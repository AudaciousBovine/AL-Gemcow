--[[
    Freeze
    Pauses the game while anything of Bezel's is on the screen, so nothing moves while you line it up.
]]

local Freeze = {}

local FRAMES_FIRST = 2 -- the game changes the mouse on its next frame, so let it do that before pausing

local log
local paused = false -- only true if it was us
local turn = 0 -- goes up with each change, so an older one that's still waiting gives up

local function Engine() return StaticFindObject("/Script/Engine.Default__GameplayStatics") end

function Freeze.Start(writeLog) log = writeLog end

function Freeze.Off(player)
    turn = turn + 1
    if not paused then return end
    paused = false
    if player and player:IsValid() then Engine():SetGamePaused(player, false) end
end

-- Pauses if it's still wanted a moment from now. If it's paused already, it stays that way, so nothing
-- moves when the settings open or close.
function Freeze.On(player, isWanted)
    turn = turn + 1
    local this = turn
    ExecuteInGameThreadAfterFrames(FRAMES_FIRST, function()
        local ok, problem = pcall(function()
            if turn ~= this or not (player:IsValid() and isWanted()) then return end
            if Engine():IsGamePaused(player) then
                -- If it wasn't us, it isn't ours to undo. If it was, the mouse can't change by itself.
                if paused then player:RefreshHardwareCursorVisibility() end
                return
            end
            paused = Engine():SetGamePaused(player, true)
            if not paused then log("The game wouldn't pause.") end
        end)
        if not ok then log("Pausing didn't work: " .. tostring(problem)) end
    end)
end

return Freeze

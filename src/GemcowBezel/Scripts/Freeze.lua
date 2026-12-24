--[[
    Freeze
    Pauses the game while anything of Bezel's is on the screen, so nothing moves while you line it up.
    The music keeps playing.
]]

local Freeze = {}

-- The game changes the mouse on its next frame, and the music needs one to hear it's now a menu sound.
local FRAMES_FIRST = 2

-- The game's music players, and the sounds each one has.
local MUSIC = {
    MusicMgr = { "AudioCompA", "AudioCompB" },
    BP_MusicPlayer_C = { "Audio_Normal", "Audio_HighAwareness" },
}


local log
local paused = false -- only true if it was us
local turn = 0 -- goes up with each change, so an older one that's still waiting gives up

local music = {} -- the sounds that were changed, to put back after

-- Menu sounds aren't paused with the game, so the music becomes one for now.
local function KeepMusic()
    for class, names in pairs(MUSIC) do
        for _, player in ipairs(FindAllOf(class) or {}) do
            for _, name in ipairs(names) do
                local sound = player:IsValid() and player[name]
                if sound and sound:IsValid() and not sound.bIsUISound then
                    sound:SetUISound(true)
                    music[#music + 1] = sound
                end
            end
        end
    end
end

local function PutMusicBack()
    local changed = music
    music = {}
    for _, sound in ipairs(changed) do
        if sound:IsValid() then sound:SetUISound(false) end
    end
end

local function Engine() return StaticFindObject("/Script/Engine.Default__GameplayStatics") end

function Freeze.Start(writeLog) log = writeLog end

function Freeze.Off(player)
    turn = turn + 1
    if not paused then
        pcall(PutMusicBack) -- in case it was let go before it got to pause
        return
    end
    paused = false
    if player and player:IsValid() then Engine():SetGamePaused(player, false) end
    local ok, problem = pcall(PutMusicBack)
    if not ok then log("Putting the music back didn't work: " .. tostring(problem)) end
end

-- Pauses if it's still wanted a moment from now. If it's paused already, it stays that way, so nothing
-- moves when the settings open or close.
function Freeze.On(player, isWanted)
    turn = turn + 1
    local this = turn
    if not paused then
        local ok, problem = pcall(KeepMusic)
        if not ok then log("Keeping the music on didn't work: " .. tostring(problem)) end
    end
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

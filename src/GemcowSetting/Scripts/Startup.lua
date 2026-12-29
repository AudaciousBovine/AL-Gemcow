--[[
    Startup
    Starts this mod at a safe time, and tells the other Gemcow mods how it went.

    UE4SS loads mods on its own thread, and doesn't stop the game's thread from running our code at the same time. Both
    use the same memory, so that can crash the game. So while a mod loads, all it does is call this, as its last step.

    - Startup.Begin(mod, log, start) runs start on the game's thread once the mod is done loading. Then it posts Ready,
      or Failed if there was an error. Mod is its folder's name.

    Posts are UE4SS's shared variables. Nothing protects those from two threads either, so only use them on the game's.
    This mod has its own copy, since it has to work without Gemcow Matrix.
]]

local Startup = {}

local FRAMES_TO_WAIT = 2 -- so the mod's main.lua is done before anything runs
local POST = "Gemcow.Startup." -- then the mod's folder

function Startup.Begin(mod, log, start)
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        local worked, problem = pcall(start)
        ModRef:SetSharedVariable(POST .. mod, worked and "Ready" or "Failed")
        log(worked and "Ready." or "Couldn't start: " .. tostring(problem))
    end)
end

return Startup

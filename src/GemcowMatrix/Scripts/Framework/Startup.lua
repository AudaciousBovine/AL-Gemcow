--[[
    Startup
    Starts a mod at a safe time, after the one it needs, and tells the other Gemcow mods how it went.

    UE4SS loads mods on its own thread, in no set order, and doesn't stop the game's thread from running our code at the
    same time. Both use the same memory, so that can crash the game. So while a mod loads, all it does is call this, as
    its last step.

    - Startup.Begin(mod, log, start, needed, first) runs start on the game's thread once the mod is done loading. Then
      it posts Ready, or Failed if there was an error. Mod is its folder's name. Needed is the folder of a mod to wait
      for first, if there is one. It starts anyway if that one is missing, turned off or failed, or takes too long.
      First is for anything to do before the wait.

    Posts are UE4SS's shared variables. Nothing protects those from two threads either, so only use them on the game's.
    Gemcow Setting has a smaller one of its own, since it has to work without this mod. Both use the same POST.
]]

local ModsFolder = require("Framework.ModsFolder")

local Startup = {}

local FRAMES_TO_WAIT = 2 -- so the mod's main.lua is done before anything runs
local LONGEST_WAIT = 3 -- seconds, for the needed mod
local POST = "Gemcow.Startup." -- then the mod's folder

-- Whether to keep waiting for the needed mod. Logs why when it's done.
local function MustWait(needed, waited, log)
    local answer = ModRef:GetSharedVariable(POST .. needed)
    if answer then
        log(("%s: %s, after waiting %.2f seconds."):format(needed, answer, waited))
        return false
    end
    if not ModsFolder.IsOn(needed) then
        log(needed .. " isn't installed, or it's turned off.")
        return false
    end
    if waited >= LONGEST_WAIT then
        log(("%s hasn't answered after %.2f seconds, so starting without it."):format(needed, waited))
        return false
    end
    return true
end

function Startup.Begin(mod, log, start, needed, first)
    local since
    local function Look()
        if not since then
            since = os.clock()
            local worked, problem = pcall(first or function() end)
            if not worked then log("Getting ready to start didn't work: " .. tostring(problem)) end
        end
        if needed then
            local worked, answer = pcall(MustWait, needed, os.clock() - since, log)
            if not worked then log("Waiting for " .. needed .. " didn't work: " .. tostring(answer)) end
            if worked and answer then return ExecuteInGameThreadAfterFrames(1, Look) end
        end
        local worked, problem = pcall(start)
        ModRef:SetSharedVariable(POST .. mod, worked and "Ready" or "Failed")
        log(worked and "Ready." or "Couldn't start: " .. tostring(problem))
    end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, Look)
end

return Startup

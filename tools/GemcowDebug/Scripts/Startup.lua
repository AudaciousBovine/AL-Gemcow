--[[
    Startup
    Starts GemcowDebug in two steps, so it can watch the other Gemcow mods start without getting in their way.

    UE4SS loads mods on its own thread, and doesn't stop the game's thread from running our code at the same time.
    Both use the same memory, so that can crash the game. So while this mod loads, all it does is call this, as its
    last step.

    - Startup.Begin(log, first, start) runs first as soon as this mod is done loading. That's for things that only look.
      It runs start once Gemcow Matrix has started or failed, or after a few seconds without an answer.

    It also logs when each Gemcow mod says how its start went. Those lines begin with START. Mods say it with UE4SS's
    shared variables, and nothing protects those from two threads, so only use them on the game's. This mod has its own
    copy of this, since it has to work when Matrix doesn't.
]]

local Startup = {}

local FRAMES_TO_WAIT = 2 -- so the mod's main.lua is done before anything runs
local LONGEST_WAIT = 3 -- seconds, for Matrix
local LONGEST_WATCH = 10 -- seconds, for the ones that haven't said anything
local POST = "Gemcow.Startup." -- then the mod's folder
local OWN, NEEDED = "GemcowDebug", "GemcowMatrix"
local MODS = { "GemcowSetting", "GemcowMatrix", "GemcowBezel" }

local function Attempt(log, what, run)
    local worked, problem = pcall(run)
    if not worked then log(what .. " didn't work: " .. tostring(problem)) end
    return worked
end

function Startup.Begin(log, first, start)
    local answers, since, hasStarted = {}, nil, false

    -- Logs each new answer, and gives back the mods that still haven't said anything.
    local function ReadAnswers(waited)
        local missing = {}
        for _, mod in ipairs(MODS) do
            if not answers[mod] then
                answers[mod] = ModRef:GetSharedVariable(POST .. mod)
                if answers[mod] then
                    log(("START %s: %s, %.2f seconds in."):format(mod, tostring(answers[mod]), waited))
                else
                    missing[#missing + 1] = mod
                end
            end
        end
        return missing
    end

    local function Watch()
        if not since then
            since = os.clock()
            Attempt(log, "The first step", first)
        end
        local waited, missing = os.clock() - since, {}
        Attempt(log, "Reading how the others started", function() missing = ReadAnswers(waited) end)
        if not hasStarted and (answers[NEEDED] or waited >= LONGEST_WAIT) then
            hasStarted = true
            local worked = Attempt(log, "Starting", start)
            ModRef:SetSharedVariable(POST .. OWN, worked and "Ready" or "Failed")
        end
        if hasStarted and #missing == 0 then return end
        if waited < LONGEST_WATCH then return ExecuteInGameThreadAfterFrames(1, Watch) end
        log("START nothing from " .. table.concat(missing, ", ") .. ". Turned off, not installed, or broken.")
    end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, Watch)
end

return Startup

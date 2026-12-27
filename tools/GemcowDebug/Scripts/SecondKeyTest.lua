--[[
    Second Key Test
    Checks that the game listens to a second key for one of its own actions, before we build our own page for them. The
    first press of the button gives Wait a second key, K. The next one takes it off again. In between, T and K should
    both open Wait, also after a restart.

    Gemcow Settings runs this file when its button is pressed (see mod.json). Everything it finds goes in the log, and
    each step is written there before it runs, so if the game crashes, the last line says where.
]]

local ACTION, SECOND_KEY = "PocketWatch", "K" -- the game's name for Wait
local FIRST, SECOND = 0, 1 -- the engine's numbers for the slots
local FRAMES_BETWEEN = 10

local function Log(text) print("[GemcowDebug] [SecondKey] " .. text .. "\n") end

local function UserSettings() return FindFirstOf("EnhancedInputLocalPlayerSubsystem"):GetUserSettings() end

-- The same as the game's own MapNewKey uses, but for either slot.
local function Args(slot, key)
    return { MappingName = FName(ACTION), Slot = slot, NewKey = { KeyName = FName(key) },
        HardwareDeviceId = FName("None"), ProfileIdString = "", bCreateMatchingSlotIfNeeded = true,
        bDeferOnSettingsChangedBroadcast = false }
end

local function KeyIn(slot)
    local mapping = {}
    UserSettings():GetActiveKeyProfile():K2_FindKeyMapping(mapping, Args(slot, "None"))
    local found = mapping.OutKeyMapping or mapping
    return found.CurrentKey and found.CurrentKey.KeyName:ToString() or "nothing"
end

local function Slots()
    local worked, words = pcall(function() return KeyIn(FIRST) .. " and " .. KeyIn(SECOND) end)
    return worked and words or "unknown (" .. tostring(words) .. ")"
end

local function HasSecond()
    local worked, key = pcall(KeyIn, SECOND)
    return worked and key == SECOND_KEY
end

local function Save()
    UserSettings():ApplySettings()
    UserSettings():SaveSettings()
end

local ADD = {
    { "Giving Wait a second key", function() UserSettings():MapPlayerKey(Args(SECOND, SECOND_KEY), {}) end },
    { "Saving it", Save },
}
local REMOVE = {
    { "Taking the second key off", function() UserSettings():UnMapPlayerKey(Args(SECOND, "None"), {}) end },
    { "Saving that", Save },
}

local function Run(steps, number)
    local step = steps[number]
    if not step then return Log("Done. Wait's keys are " .. Slots() .. ".") end
    Log("Step " .. number .. ": " .. step[1])
    local worked, problem = pcall(step[2])
    if not worked then return Log("That didn't work: " .. tostring(problem)) end
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN, function() Run(steps, number + 1) end)
end

Log("Wait's keys are " .. Slots() .. ".")
Run(HasSecond() and REMOVE or ADD, 1)

--[[
    GameLogger
    Writes what the game announces about itself. The player's controller gets told, by name, each time something
    wants the mouse, hides the hints or plays a scene. Only written when the answer changes.
]]

local Shared = require("Shared")

local GameLogger = {}

local CONTROLLER = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"

-- The ones that are given a name, and on or off. The number is which of the two comes first.
local ON_OFF = {
    SetCursorCase = 2, SetForceShowHardwareCursorCase = 1, SetHardwareCursorHiddenCase = 2,
    SetInputHintHideCase = 1, SetCinematicUIHideCase = 1, SetResidentUIHideCase = 2,
}
local OTHERS = {
    "SetWorkPawn", "BeginWorkPawnSwitch", "EndWorkPawnSwitch", "OpenCharacterWindow", "SetCanToggleCharacterWindow",
}

local last = {}
local isConnected = false

local function Connect(context)
    if isConnected or not Shared.IsReal(StaticFindObject(CONTROLLER)) then return end
    isConnected = true

    local function Hook(name, callback)
        local worked, problem = pcall(RegisterHook, CONTROLLER .. ":" .. name, function(_, first, second)
            if context.IsOn() then pcall(callback, first, second) end
        end)
        if not worked then context.Log("Can't follow " .. name .. ": " .. tostring(problem)) end
    end

    for name, place in pairs(ON_OFF) do
        Hook(name, function(first, second)
            local case, isOn = Shared.Read(place == 1 and first or second), Shared.Read(place == 1 and second or first)
            local key = name .. " " .. case
            if last[key] == isOn then return end
            last[key] = isOn
            context.Log(("GAME %s: %s %s"):format(name, case, isOn == "true" and "on" or "off"))
            context.LookSoon()
        end)
    end
    for _, name in ipairs(OTHERS) do
        Hook(name, function(first)
            context.Log("GAME " .. name .. (first and " " .. Shared.Read(first) or ""))
            context.LookSoon()
        end)
    end
end

function GameLogger.Start(context)
    Shared.OnController(function() Connect(context) end)
end

return GameLogger

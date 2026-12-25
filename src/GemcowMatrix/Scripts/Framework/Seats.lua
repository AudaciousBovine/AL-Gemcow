--[[
    Seats
    Tells you when a save loads, and when you sit down at or leave a station. Seats.Follow(callback) runs the
    callback each time.

    The engine's own ClientRestart says the same thing, but don't hook it. Hooks on the engine's functions
    (/Script/...) don't wait their turn, so a key pressed at the same moment runs the mod twice at once and can
    crash the game. Hooks on the game's blueprints do wait. This one runs each frame, and only looks at whether
    you're somewhere new.
]]

local Pieces = require("Framework.Pieces")

local Seats = {}

local CONTROLLER_CLASS = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"
local EVERY_CONTROLLER = "/Script/Engine.PlayerController"

local callbacks = {}
local isWatching = false
local lastController, lastSeat

local function Look(self)
    local controller = self:get()
    local seat = controller.Pawn
    if not Pieces.IsReal(seat) then return end
    local controllerIs, seatIs = controller:GetAddress(), seat:GetAddress()
    if controllerIs == lastController and seatIs == lastSeat then return end
    lastController, lastSeat = controllerIs, seatIs
    for _, callback in ipairs(callbacks) do pcall(callback) end
end

-- The controller only exists once a save has loaded. It's matched by name, so once is enough.
local function Watch()
    if isWatching or not Pieces.IsReal(StaticFindObject(CONTROLLER_CLASS)) then return end
    isWatching = true
    local function EachFrame(self) pcall(Look, self) end
    local worked, problem = pcall(RegisterHook, CONTROLLER_CLASS .. ":ReceiveTick", EachFrame)
    print("[GemcowMatrix] " .. (worked and "Watching for seat changes." or
        "Can't notice seat changes, so some features won't start: " .. tostring(problem)) .. "\n")
end

function Seats.Follow(callback)
    callbacks[#callbacks + 1] = callback
    if #callbacks > 1 then return end
    NotifyOnNewObject(EVERY_CONTROLLER, function()
        if not isWatching then ExecuteInGameThreadAfterFrames(1, function() pcall(Watch) end) end
    end)
    ExecuteInGameThread(function() pcall(Watch) end)
end

return Seats

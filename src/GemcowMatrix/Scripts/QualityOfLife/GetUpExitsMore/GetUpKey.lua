--[[
    GetUpKey
    Which key Get Up is set to in the game's settings.

    GetUpKey.Follow(onKey, onGetUp, attempt) is safe to call again. onKey gets the key's name in UE4SS, now and
    whenever it's changed. onGetUp runs after the game's own Get Up, which also covers a gamepad and any key that UE4SS
    can't hear. The game doesn't send that one from screens you open while standing, so the key is needed too.
]]

local Follow = require("Framework.Follow")
local GameKeys = require("Framework.GameKeys")

local GetUpKey = {}

local CONTROLLER_CLASS = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"
local GET_UP_ACTION = "/Game/AGCMC/Input/InputActions/IA_LeaveWorkPawn.IA_LeaveWorkPawn"
local GET_UP_FUNCTION = "InpActEvt_IA_LeaveWorkPawn"

GetUpKey.DEFAULT = "S" -- the game's default, used until the real setting has been read

local currentKey
local tellKey, tellGetUp, run

local function Check()
    local name = GameKeys.For(StaticFindObject(GET_UP_ACTION)) or currentKey or GetUpKey.DEFAULT
    if name == currentKey then return end
    currentKey = name
    tellKey(name)
end

local function OnGetUp()
    tellGetUp()
    run("Reading the Get Up key", Check) -- it may have been changed
end

function GetUpKey.Follow(onKey, onGetUp, attempt)
    tellKey, tellGetUp, run = onKey, onGetUp, attempt
    attempt("Reading the Get Up key", Check)
    Follow(CONTROLLER_CLASS, GET_UP_FUNCTION, OnGetUp, attempt)
end

return GetUpKey

--[[
    GetUpKey
    The game's own Get Up.

    GetUpKey.ACTION is the path of its input action, for Actions, which reads what its keys are set to.
    GetUpKey.Follow(onGetUp, attempt) is safe to call again. onGetUp runs after the game's Get Up, which also covers a
    gamepad and any key that UE4SS can't hear. The game doesn't send that one from screens you open while standing, so
    the keys are needed too.
]]

local Follow = require("Framework.Follow")

local GetUpKey = {}

local CONTROLLER_CLASS = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"
local GET_UP_FUNCTION = "InpActEvt_IA_LeaveWorkPawn"

GetUpKey.ACTION = "/Game/AGCMC/Input/InputActions/IA_LeaveWorkPawn.IA_LeaveWorkPawn"
GetUpKey.DEFAULT = "S" -- the game's default, used until the real setting has been read

function GetUpKey.Follow(onGetUp, attempt) Follow(CONTROLLER_CLASS, GET_UP_FUNCTION, onGetUp, attempt) end

return GetUpKey

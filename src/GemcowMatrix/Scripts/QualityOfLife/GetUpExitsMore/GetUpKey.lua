--[[
    GetUpKey
    Which key Get Up is set to in the game's settings.

    GetUpKey.Follow(onKey, onGetUp, attempt) is safe to call again. onKey gets the key's name in UE4SS, now and
    whenever it's changed. onGetUp runs after the game's own Get Up, which also covers a gamepad and any key that UE4SS
    can't hear. The game doesn't send that one from screens you open while standing, so the key is needed too.
]]

local Follow = require("Framework.Follow")
local IsReal = require("Framework.Pieces").IsReal

local GetUpKey = {}

local CONTROLLER_CLASS = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"
local GET_UP_ACTION = "/Game/AGCMC/Input/InputActions/IA_LeaveWorkPawn.IA_LeaveWorkPawn"
local GET_UP_FUNCTION = "InpActEvt_IA_LeaveWorkPawn"

GetUpKey.DEFAULT = "S" -- the game's default, used until the real setting has been read

-- Keys whose name in the game differs from their name in UE4SS.
local KEY_NAMES = {
    SpaceBar = "SPACE", BackSpace = "BACKSPACE", Enter = "RETURN",
    LeftShift = "LEFT_SHIFT", RightShift = "RIGHT_SHIFT",
    LeftControl = "LEFT_CONTROL", RightControl = "RIGHT_CONTROL",
    MiddleMouseButton = "MIDDLE_MOUSE_BUTTON",
    ThumbMouseButton = "XBUTTON_ONE", ThumbMouseButton2 = "XBUTTON_TWO",
}

local input -- the game's list of keys, which stays the same until the game closes
local currentKey
local tellKey, tellGetUp, run

-- Nil if it can't be read right now.
local function Read()
    if not IsReal(input) then input = FindFirstOf("EnhancedInputLocalPlayerSubsystem") end
    local action = StaticFindObject(GET_UP_ACTION)
    if not (IsReal(input) and IsReal(action)) then return nil end
    for _, key in ipairs(input:QueryKeysMappedToAction(action) or {}) do
        local isPlain, name = pcall(function() return key.KeyName:ToString() end)
        if not isPlain then name = key:get().KeyName:ToString() end
        name = KEY_NAMES[name] or name:upper()
        if Key[name] then return name end
    end
    return nil
end

local function Check()
    local name = Read() or currentKey or GetUpKey.DEFAULT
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

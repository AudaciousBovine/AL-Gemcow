--[[
    ConfirmWait
    In the Wait window, presses Confirm.
]]

local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")

local ConfirmWait = {}

function ConfirmWait.Button()
    local window = State.Player().WBP_TimeProceed
    return Pieces.IsReal(window) and window.Button_Confirm or nil
end

function ConfirmWait.Use(context)
    local wasPressed = PressOnce(ConfirmWait.Button())
    context.Log(wasPressed and "Confirmed the wait." or "The wait can't be confirmed right now.")
end

return ConfirmWait

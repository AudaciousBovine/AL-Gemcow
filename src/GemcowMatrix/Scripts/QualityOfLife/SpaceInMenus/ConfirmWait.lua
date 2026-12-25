--[[
    ConfirmWait
    In the Wait window, presses Confirm.
]]

local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")

return function(context)
    local window = State.Player().WBP_TimeProceed
    context.Log(PressOnce(window.Button_Confirm) and "Confirmed the wait." or "The wait can't be confirmed right now.")
end

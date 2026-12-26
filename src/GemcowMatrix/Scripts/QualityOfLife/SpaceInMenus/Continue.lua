--[[
    Continue
    In a conversation, presses Continue. It never picks an answer.
]]

local Conversation = require("Framework.Conversation")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")

local Continue = {}

Continue.Line = Conversation.ContinueLine

function Continue.Use(context)
    local button = Conversation.ContinueButton()
    if button and PressOnce(button) then context.Log("Pressed Continue.") end
end

return Continue

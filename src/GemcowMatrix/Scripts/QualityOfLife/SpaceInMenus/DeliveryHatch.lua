--[[
    DeliveryHatch
    At the delivery hatch, opens the list of what you can deliver for the commission you're looking at.
]]

local Found = require("Framework.Found")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")

local DeliveryHatch = {}

-- Nil if you're not looking at one that you can deliver to.
function DeliveryHatch.Button()
    local quests = Found.First("BP_QuestSubsystem_C")
    local card = Pieces.IsReal(quests) and quests.currentWBP_QuestDetail
    if not (card and Pieces.IsShowing(card)) or not card.SizeBox_Deliver:IsVisible() then return nil end
    return card.Button_Deliver
end

function DeliveryHatch.Use(context)
    local button = DeliveryHatch.Button()
    if not button then return end
    context.Log(PressOnce(button) and "Pressed Deliver." or "Deliver can't be pressed right now.")
end

return DeliveryHatch

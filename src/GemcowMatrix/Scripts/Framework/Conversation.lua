--[[
    Conversation
    The dialogue window, for keys that move it along. Neither of these ever picks an answer that matters.
    - ContinueButton() is the Continue choice, if there is one.
    - EndButton() is how to leave: the X, or the choice that ends the conversation.
]]

local Found = require("Framework.Found")
local Pieces = require("Framework.Pieces")

local Conversation = {}

-- Things a choice can do besides ending the conversation. The game's names for lists on it.
local CONSEQUENCES = { "QuestsToAdd", "QuestsToFinish", "GainedItems", "TriggerEvents", "ModifyStoryVar",
    "Requests", "RequestPresets", "NewUnlockGuests", "LockGuests" }

-- The window, or nil if nobody's talking.
function Conversation.Window()
    local dialogues = Found.First("BP_DialogueSubsystem_C")
    local window = Pieces.IsReal(dialogues) and dialogues.WBP_Dialogue
    return window and Pieces.IsShowing(window) and window or nil
end

local function Choices(window)
    local choices = {}
    window.OptionWidgets:ForEach(function(_, entry)
        local choice = entry:get()
        if Pieces.IsShowing(choice) and not choice.Locked then choices[#choices + 1] = choice end
    end)
    return choices
end

local function HasConsequences(node)
    if node.TriggerGuestFunction or node.GainCurrencyNum ~= 0 then return true end
    for _, name in ipairs(CONSEQUENCES) do
        if #node[name] > 0 then return true end
    end
    return false
end

function Conversation.ContinueButton()
    local window = Conversation.Window()
    if not window then return nil end
    for _, choice in ipairs(Choices(window)) do
        if choice.IsContinueOption then return choice.WBP_Button end
    end
    return nil
end

function Conversation.EndButton()
    local window = Conversation.Window()
    if not window then return nil end
    if Pieces.IsShowing(window.WBP_CloseButton) then return window.WBP_CloseButton end

    local choices, endings = Choices(window), {}
    for _, choice in ipairs(choices) do
        local node = choice.DialogueNode
        if Pieces.IsReal(node) and node.EndDialogue then endings[#endings + 1] = choice end
    end
    -- If it's the only choice there's nothing to decide. Otherwise it can't be one that does something else too.
    if #endings == 1 and (#choices == 1 or not HasConsequences(endings[1].DialogueNode)) then
        return endings[1].WBP_Button
    end
    return nil
end

return Conversation

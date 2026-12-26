--[[
    Conversation
    The dialogue window, for keys that move it along. Neither of these ever picks an answer that matters.
    - ContinueButton() is the Continue choice, if there is one.
    - EndButton() is how to leave: the X, or the choice that ends the conversation.
    - ContinueLine() and EndLine() are those choices themselves, and their words, for showing a key beside them. EndLine
      leaves out one that's also Continue.
]]

local Found = require("Framework.Found")
local Pieces = require("Framework.Pieces")

local Conversation = {}

-- Things a choice can do besides ending the conversation. The game's names for lists on it.
local CONSEQUENCES = { "QuestsToAdd", "QuestsToFinish", "GainedItems", "TriggerEvents", "ModifyStoryVar",
    "Requests", "RequestPresets", "NewUnlockGuests", "LockGuests", "BroadcastMessages" }

-- The window, or nil if nobody's talking.
function Conversation.Window()
    local dialogues = Found.First("BP_DialogueSubsystem_C")
    local window = Pieces.IsReal(dialogues) and dialogues.WBP_Dialogue
    return window and Pieces.IsShowing(window) and window or nil
end

-- The game hides them until it has finished typing what's being said.
local function Choices(window, withHidden)
    local choices = {}
    window.OptionWidgets:ForEach(function(_, entry)
        local choice = entry:get()
        local isThere = Pieces.IsShowing(choice) or withHidden and Pieces.IsReal(choice)
        if isThere and not choice.Locked then choices[#choices + 1] = choice end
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

local function ContinueChoice(window, withHidden)
    for _, choice in ipairs(Choices(window, withHidden)) do
        if choice.IsContinueOption then return choice end
    end
    return nil
end

-- If it's the only choice there's nothing to decide. Otherwise it can't be one that does something else too, like
-- placing a gem at a stele or picking up an ore, and there has to be only one that doesn't.
local function EndChoice(window, withHidden)
    local choices, endings = Choices(window, withHidden), {}
    for _, choice in ipairs(choices) do
        local node = choice.DialogueNode
        if Pieces.IsReal(node) and node.EndDialogue and (#choices == 1 or not HasConsequences(node)) then
            endings[#endings + 1] = choice
        end
    end
    return #endings == 1 and endings[1] or nil
end

function Conversation.ContinueButton()
    local window = Conversation.Window()
    local choice = window and ContinueChoice(window)
    return choice and choice.WBP_Button or nil
end

function Conversation.EndButton()
    local window = Conversation.Window()
    if not window then return nil end
    if Pieces.IsShowing(window.WBP_CloseButton) then return window.WBP_CloseButton end
    local choice = EndChoice(window)
    return choice and choice.WBP_Button or nil
end

-- The game shows one of the first two, depending on what the words are. Continue has nothing in those, and its word is
-- in the smaller text below them instead.
local function WordsOf(choice)
    local plain, rich, below = choice.Text_OptionSummary, choice.RichText_OptionSummary, choice.Text_OptionDescription
    local isBelow = plain.Text:ToString() == "" and not rich:IsVisible() and below.Text:ToString() ~= ""
    return isBelow and { below } or { plain, rich }
end

-- These count hidden ones too, so the key is already there when the line shows up.
function Conversation.ContinueLine()
    local window = Conversation.Window()
    local choice = window and ContinueChoice(window, true)
    if choice then return choice, WordsOf(choice) end
    return nil
end

function Conversation.EndLine()
    local window = Conversation.Window()
    local choice = window and EndChoice(window, true)
    if choice and not choice.IsContinueOption then return choice, WordsOf(choice) end
    return nil
end

return Conversation

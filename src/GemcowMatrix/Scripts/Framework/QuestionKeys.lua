--[[
    Question Keys
    The keys that answer a question, ours or the game's. Continue says yes to one that doesn't change anything. The rest
    need Quick Action held too, such as Shift + Space, so nothing is deleted or sold by accident. Dismiss says no, or
    Get Up if that has no key.

    QuestionKeys.Yes(isSafe) and QuestionKeys.No() are lists of what to press, the main one first. Each is its keys in
    order, by their names in UE4SS. A list is empty if there's no key for it.
]]

local Actions = require("Framework.Actions")
local GameKeys = require("Framework.GameKeys")

local QuestionKeys = {}

local YES, NO = "ContinueKey", { "CloseTutorial", "LeaveWorkPawn" }

function QuestionKeys.Yes(isSafe)
    local found = {}
    if isSafe then
        local keys, isTaken = Actions.KeysOfRow(YES)
        if keys and not isTaken and keys[1] ~= GameKeys.UNBOUND then found[1] = keys end
    end
    for _, keys in ipairs(Actions.AllKeysOfRow(YES)) do
        if #keys > 1 then found[#found + 1] = keys end
    end
    return found
end

function QuestionKeys.No()
    for _, row in ipairs(NO) do
        local found = Actions.AllKeysOfRow(row)
        if #found > 0 then return found end
    end
    return {}
end

return QuestionKeys

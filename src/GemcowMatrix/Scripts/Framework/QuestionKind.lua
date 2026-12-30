--[[
    Question Kind
    What sort of question one of the game's "are you sure" windows is.

    - QuestionKind.LayerOf(window) is the layer it's on.
    - QuestionKind.IsMessage(window) is whether it only tells you something. Nothing waits for its Confirm then.
    - QuestionKind.IsSafe(window) is whether Confirm doesn't change anything, so it's fine on a key by itself. Only the
      ones listed here and messages are. A new one from an update isn't, until it's been looked at.
]]

local QuestionKind = {}

local MESSAGE_LAYER = 100 -- where the game puts everything that's only a message
local VIEWPORT = "GameViewportSubsystem" -- the engine's own list of what's on the screen

-- What Confirm runs, and whose it is, since some names are used more than once.
local SAFE = {
    GoToLocation_Confirm = "BP_LocationMgr_C", -- going somewhere else
    Confirm_Event = "BP_WorkPawn_Auction_C", -- joining an auction with nothing registered
}

function QuestionKind.LayerOf(window) return FindFirstOf(VIEWPORT):GetWidgetSlot(window).ZOrder end

-- If it can't be told, it's a question, so you can always say no.
function QuestionKind.IsMessage(window)
    local worked, isMessage = pcall(function()
        return QuestionKind.LayerOf(window) == MESSAGE_LAYER and #window.Confirm:GetBindings() == 0
    end)
    return worked and isMessage
end

function QuestionKind.IsSafe(window)
    if QuestionKind.IsMessage(window) then return true end
    local worked, isSafe = pcall(function()
        local waiting = window.Confirm:GetBindings()
        for _, one in ipairs(waiting) do
            local owner = SAFE[one.FunctionName:ToString()]
            if not owner or one.Object:GetClass():GetFName():ToString() ~= owner then return false end
        end
        return #waiting > 0
    end)
    return worked and isSafe
end

return QuestionKind

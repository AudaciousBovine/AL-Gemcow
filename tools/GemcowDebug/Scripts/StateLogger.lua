--[[
    StateLogger
    Writes where you are and what you're doing, each time one of them changes. It looks a few dozen times a second,
    so it works while the game is paused and for things the game never announces, like the faceting steps.
]]

local Shared = require("Shared")

local StateLogger = {}

local FRAMES_BETWEEN_LOOKS = 3
local ENGINE_LIBRARY = "/Script/Engine.Default__GameplayStatics"
local HANDS = { [0] = "Inactive", [1] = "Idle", [2] = "PickingUp", [3] = "Holding", [4] = "Using" }

local IsReal, NameOf, IsShowing = Shared.IsReal, Shared.NameOf, Shared.IsShowing

local found = {} -- parts of the game that last as long as the save does

local function Find(class)
    if not IsReal(found[class]) then found[class] = FindFirstOf(class) end
    return IsReal(found[class]) and found[class] or nil
end

-- What it looks at, in the order it's written. Each gets the controller and what you're controlling.
-- One that doesn't exist where you are is written as "-".
local READINGS = {
    { "Place", function(_, seat) return NameOf(seat) end },
    { "Goes back to", function(_, seat) return NameOf(seat.WorkPawnReturnTo) end },
    { "Ore box is open for", function(_, seat) return seat.StorageState end, Only = "BP_OreStorage_C" },
    { "Faceting step", function(_, seat) return seat.State end, Only = "BP_FacetingTable_C" },
    { "Faceting table waits for an ore", function(_, seat)
        return NameOf(seat.WorkPawnReturnTo) == "BP_FacetingTable_C" and seat.WorkPawnReturnTo.bAwaitingOreSelection
    end, Only = "BP_OreStorage_C" },
    { "Hands", function(_, seat)
        local state = IsReal(seat.ToolHandling) and seat.ToolHandling:GetState()
        return state and (HANDS[state] or state)
    end },
    { "Tool", function(_, seat) return IsReal(seat.ToolHandling) and NameOf(seat.ToolHandling.HeldTool) end },
    { "Inspecting", function(_, seat) return NameOf(seat.InspectedOre) end, Only = "BP_ReceptionTable_C" },
    { "Paused", function(controller) return StaticFindObject(ENGINE_LIBRARY):IsGamePaused(controller) end },
    { "Pause menu", function(controller) return controller.InPauseMenu end },
    { "Mouse shown", function(controller) return controller.bShowMouseCursor end },
    { "Game takes input", function(controller) return controller.GCMCInputEnabled end },
    { "Viewing", function(controller) return controller.Viewing end },
    { "Pocket watch", function(controller) return controller.InWatch end },
    { "Waiting", function(controller) return controller.InTimeProceed end },
    { "Item menu", function(controller)
        local menu = controller.WBP_CharacterWindow
        if not (IsReal(menu) and menu:IsInViewport()) then return "closed" end
        return ("state %s, page %s%s"):format(menu.WindowState, menu.CharacterWindowField,
            menu.InDestroy and ", closing" or "")
    end },
    { "Item menu, says the game", function(controller) return controller.ViewingCharacterWindow end },
    { "Dialogue", function()
        local dialogues = Find("BP_DialogueSubsystem_C")
        return dialogues ~= nil and IsShowing(dialogues.WBP_Dialogue)
    end },
    { "Commission card", function()
        local quests = Find("BP_QuestSubsystem_C")
        return quests ~= nil and IsShowing(quests.currentWBP_QuestDetail)
    end },
}

local last = {}

local function Look(context)
    local controller = Shared.Controller()
    local seat = controller and IsReal(controller.Pawn) and controller.Pawn or nil
    local isPlaying = NameOf(controller) == "BP_GCMCPlayerController_C"
    local place = NameOf(seat)
    local hasChanged = false
    for _, reading in ipairs(READINGS) do
        local name, read = reading[1], reading[2]
        local now = "-"
        if name == "Paused" and controller or isPlaying and seat and (not reading.Only or reading.Only == place) then
            local worked, value = pcall(read, controller, seat)
            if worked and type(value) ~= "userdata" and value ~= nil then now = tostring(value) end
        end
        if name == "Place" and not isPlaying then now = "no save (" .. NameOf(controller) .. ")" end
        if now ~= last[name] then
            context.Log(("STATE %s: %s -> %s"):format(name, last[name] or "?", now))
            last[name], hasChanged = now, true
        end
    end
    if hasChanged then context.LookSoon() end
end

function StateLogger.Start(context)
    local hasFailed = false
    local function Again()
        ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, function()
            if context.IsOn() then
                local worked, problem = pcall(Look, context)
                if not worked and not hasFailed then
                    hasFailed = true
                    context.Log("Reading the state didn't work: " .. tostring(problem))
                end
            end
            Again()
        end)
    end
    Again()
end

return StateLogger

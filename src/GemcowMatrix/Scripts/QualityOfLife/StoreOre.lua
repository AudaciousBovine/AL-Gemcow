--[[
    Store Ore
    At the Workbench, one key stores the ore and another stores only the small ones, without clicking the ore
    first. Each key does just the one thing it's for. They work while you're holding a tool too, so you can keep
    chipping and store the pieces as you go.

    It opens the ore's card like a click would, then presses the game's own button on it. You don't see that
    card, only one you opened yourself. If you're in the middle of using the tool, it waits for you to let go.
]]

local Busy = require("Framework.Busy")
local Keys = require("Framework.Keys")
local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local Press = require("Framework.Press")

local StoreOre = {}

local IsReal = Pieces.IsReal
local CONTROLLER_CLASS, BENCH_CLASS = "BP_GCMCPlayerController_C", "BP_Workbench_C"
local AT_WORKBENCH = 4 -- the game's number for the kind of card
local USING_TOOL = 4 -- and for what your hands are doing

-- What each key does, and the button on the card it presses.
local STORE = { What = "Storing the ore", Button = "Button_PlaceInStorage" }
local STORE_SMALL = { What = "Storing the small ores", Button = "Button_PlaceSmallParts" }

-- The card fades in, and works out the small ores after that, so the button isn't always there right away.
local MOST_FRAMES = 90

local isStoring = false

-- The bench you're sitting at, its part that holds tools, and the controller. Nil if you're not at it, or it's
-- being used to look at an ore at Reception, which isn't yours.
local function Bench()
    local controller = FindFirstOf(CONTROLLER_CLASS)
    local bench = IsReal(controller) and controller.Pawn
    if not (bench and IsReal(bench)) or bench:GetClass():GetFName():ToString() ~= BENCH_CLASS then return nil end
    if bench.ReceptionTableState or not IsReal(bench.ToolHandling) then return nil end
    return bench, bench.ToolHandling, controller
end

-- The ore's card, if it's open.
local function OpenCard(bench, hands)
    for _, card in ipairs({ hands.OreInfoCard, bench.WBP_InfoClickOre, bench["WBP Info Click Ore"] }) do
        if OreCard.IsOpen(card) then return card end
    end
    return nil
end

-- After the button's pressed, waits for the card to go. A hidden one that stays gets closed, so it can't be
-- left open without you knowing.
local function Finish(context, wasOpen, framesLeft)
    ExecuteInGameThreadAfterFrames(1, function()
        local worked, problem = pcall(function()
            local bench, hands = Bench()
            local card = bench and not wasOpen and OpenCard(bench, hands)
            if card and framesLeft > 0 then
                OreCard.Hide(card)
                Finish(context, wasOpen, framesLeft - 1)
                return
            end
            isStoring = false
            if card then
                hands:CloseOreInfoCard()
                context.Log("The ore's card stayed open, so it was closed.")
            end
        end)
        if not worked then
            isStoring = false
            context.Log("Closing the ore's card didn't work: " .. tostring(problem))
        end
    end)
end

local function PressWhenReady(context, action, wasOpen, askedFor, framesLeft)
    ExecuteInGameThreadAfterFrames(1, function()
        local worked, problem = pcall(function()
            local bench, hands = Bench()
            if not bench then
                isStoring = false
                return
            end
            local card = OpenCard(bench, hands)
            if card and not wasOpen then OreCard.Hide(card) end
            if not card and not askedFor and hands:GetState() ~= USING_TOOL and IsReal(bench.CurrentVoxelWorldCtl) then
                hands:ShowOreInfoCard(bench.CurrentVoxelWorldCtl, AT_WORKBENCH)
                card = OpenCard(bench, hands)
                if card then OreCard.Hide(card) end
                PressWhenReady(context, action, wasOpen, true, MOST_FRAMES)
                return
            end
            if card and card.EnabledInteraction and Press(card[action.Button]) then
                context.Log(action.What .. ".")
                Finish(context, wasOpen, MOST_FRAMES)
            elseif framesLeft > 0 then
                PressWhenReady(context, action, wasOpen, askedFor, framesLeft - 1)
            else
                isStoring = false
                if card and not wasOpen then hands:CloseOreInfoCard() end
                context.Log(action.What .. " isn't possible right now.")
            end
        end)
        if not worked then
            isStoring = false
            context.Log(action.What .. " didn't work: " .. tostring(problem))
        end
    end)
end

local function Store(context, action)
    if isStoring or not context.Active() then return end
    local bench, hands, controller = Bench()
    if not bench then return end

    local reason = Busy(controller) or not IsReal(bench.CurrentVoxelWorldCtl) and "there's no ore on the bench"
    if reason then
        context.Log("Not storing anything, because " .. reason .. ".")
        return
    end
    isStoring = true
    PressWhenReady(context, action, OpenCard(bench, hands) ~= nil, false, MOST_FRAMES)
end

function StoreOre.Start(context)
    local settings = context.Active() or {}
    Keys.Listen(context, STORE.What, settings.OreKey, "SPACE", function() Store(context, STORE) end)
    Keys.Listen(context, STORE_SMALL.What, settings.SmallOresKey, "SHIFT+SPACE",
        function() Store(context, STORE_SMALL) end)
end

return StoreOre

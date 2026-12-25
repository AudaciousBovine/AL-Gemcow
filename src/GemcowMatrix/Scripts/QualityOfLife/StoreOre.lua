--[[
    Store Ore
    At the Workbench, one key stores the ore and another stores only the small ones, without clicking the ore
    first. Each key does just the one thing it's for. They work while you're holding a tool too, so you can keep
    chipping and store the pieces as you go. If you're in the middle of using the tool, it waits for you to let go.

    The whole ore is stored with the Workbench's own step, the same one the button on the ore's card runs. That step
    checks if the ore fits. Small ores need the card, since the card works out which pieces are small. So it's opened
    without you seeing it, and its button is pressed. If you have the card open already, its button is pressed for
    both.
]]

local Actions = require("Framework.Actions")
local Follow = require("Framework.Follow")
local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local Press = require("Framework.Press")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local StoreOre = {}

local IsReal = Pieces.IsReal
local BENCH_CLASS = "BP_Workbench_C"
local AT_WORKBENCH = 4 -- the game's number for the kind of card
local USING_TOOL = 4 -- and for what your hands are doing

-- What each key does, and the button on the card it presses. Step is the Workbench's own, if it works without a card.
-- Name is the tag for the button's name while it shows its key, since the game's are too long to fit beside one. Icon
-- goes after that, for a button that doesn't have its own.
local STORE = {
    What = "Storing the ore", Button = "Button_PlaceInStorage", Step = "Dispatcher_PlaceInStorage_Event",
    Name = "Keys.Store",
}
local STORE_SMALL = {
    What = "Storing the small ores", Button = "Button_PlaceSmallParts",
    Name = "Keys.StorePieces", Icon = "CompareSize",
}

-- The card works out the small ores after it opens, so the button isn't always there right away.
local MOST_FRAMES = 90
-- Storing a whole ore takes about 0.16 seconds. If it's still there after this many, it didn't fit.
local SECONDS_TO_GO = 0.3

local isStoring = false
local isHidingCard = false -- while the card that opens next is ours
local nextAction -- what you pressed while it was finding out if the ore fits
local Store

-- The bench you're sitting at, and its part that holds tools. Nil if you're not at it, or it's
-- being used to look at an ore at Reception, which isn't yours.
local function Bench()
    local controller = State.Player()
    local bench = controller and controller.Pawn
    if not (bench and IsReal(bench)) or bench:GetClass():GetFName():ToString() ~= BENCH_CLASS then return nil end
    if bench.ReceptionTableState or not IsReal(bench.ToolHandling) then return nil end
    return bench, bench.ToolHandling
end

-- The ore's card, if it's open.
local function OpenCard(bench, hands)
    for _, card in ipairs({ hands.OreInfoCard, bench.WBP_InfoClickOre, bench["WBP Info Click Ore"] }) do
        if OreCard.IsOpen(card) then return card end
    end
    return nil
end

local function Stop()
    isStoring, isHidingCard, nextAction = false, false, nil
end

-- Runs the step each frame until it gives back true, or time runs out. It gets the bench and the hands.
local function EachFrame(context, action, step, onTimeUp)
    local framesLeft = MOST_FRAMES
    local function Again()
        ExecuteInGameThreadAfterFrames(1, function()
            local worked, isDone = pcall(function()
                local bench, hands = Bench()
                return not bench or step(bench, hands)
            end)
            framesLeft = framesLeft - 1
            if worked and not isDone and framesLeft > 0 then return Again() end
            Stop()
            if not worked then
                context.Log(action.What .. " didn't work: " .. tostring(isDone))
            elseif not isDone then
                pcall(onTimeUp)
            end
        end)
    end
    Again()
end

-- With the Workbench's own step. The game takes a moment to check if it fits, so this waits to see if it went.
local function StoreDirectly(context, action)
    local ore, goneBy
    EachFrame(context, action, function(bench, hands)
        if ore then
            local onBench = bench.CurrentVoxelWorldCtl
            if IsReal(onBench) and onBench:GetAddress() == ore then
                if os.clock() < goneBy then return false end
                context.Log("The ore is still on the bench.")
                local waiting = nextAction
                if waiting then ExecuteInGameThreadAfterFrames(1, function() Store(context, waiting) end) end
                return true
            end
            context.Log("The ore was stored.")
            return true
        end
        if hands:GetState() == USING_TOOL then return false end
        ore = bench.CurrentVoxelWorldCtl:GetAddress()
        context.Log(action.What .. ".")
        goneBy = os.clock() + SECONDS_TO_GO
        bench[action.Step](bench)
        return false
    end, function() context.Log("The ore is still on the bench.") end)
end

-- With the button on the ore's card. WasOpen is whether you opened the card yourself.
local function StoreWithCard(context, action, wasOpen)
    local askedFor, isPressed = wasOpen, false
    isHidingCard = not wasOpen
    EachFrame(context, action, function(bench, hands)
        local card = OpenCard(bench, hands)
        if card and not wasOpen then OreCard.Hide(card) end
        if isPressed then return not card or wasOpen end
        if card then
            isPressed = card.EnabledInteraction and Press(card[action.Button])
            if isPressed then context.Log(action.What .. ".") end
        elseif not askedFor and hands:GetState() ~= USING_TOOL then
            askedFor = true
            hands:ShowOreInfoCard(bench.CurrentVoxelWorldCtl, AT_WORKBENCH)
        end
        return false
    end, function()
        -- One you can't see must not be left open.
        local _, hands = Bench()
        if hands and not wasOpen then hands:CloseOreInfoCard() end
        if not isPressed then context.Log(action.What .. " isn't possible right now.") end
    end)
end

function Store(context, action)
    if isStoring then
        -- The small ores may still fit when the whole one doesn't, so that press isn't lost.
        if not action.Step then nextAction = action end
        return
    end
    local bench, hands = Bench()
    if not bench then return end
    if not IsReal(bench.CurrentVoxelWorldCtl) then
        context.Log("Not storing anything, because there's no ore on the bench.")
        return
    end
    isStoring = true
    local isCardOpen = OpenCard(bench, hands) ~= nil
    -- A tutorial can limit what you can do at the bench, and the card knows about that.
    if action.Step and not isCardOpen and not bench.bTutorialLock then
        StoreDirectly(context, action)
    else
        StoreWithCard(context, action, isCardOpen)
    end
end

-- The button on the ore's card that does the same, if you have the card open.
local function CardButton(action)
    local bench, hands = Bench()
    local card = bench and not isHidingCard and OpenCard(bench, hands)
    return card and card.EnabledInteraction and card[action.Button] or nil
end

-- Runs as the game puts the card up, so it's hidden before it's ever drawn.
local function OnCardShown(_, card)
    if isHidingCard and IsReal(card:get()) then OreCard.Hide(card:get()) end
end

function StoreOre.Start(context)
    local settings = context.Active() or {}
    local function Add(action, key, default)
        Actions.Add({
            What = action.What, Key = key, Default = default, In = "Workbench", Context = context,
            Run = function() Store(context, action) end,
            Button = function() return CardButton(action) end, ButtonName = function() return Text(action.Name) end,
            ButtonIcon = action.Icon,
        })
    end
    Add(STORE, settings.OreKey, "SPACE")
    Add(STORE_SMALL, settings.SmallOresKey, "SHIFT+SPACE")

    local function Attempt(what, fn)
        local worked, problem = pcall(fn)
        if not worked then context.Log(what .. " didn't work: " .. tostring(problem)) end
    end
    local followed -- the address of the bench's class, which can change when a save loads
    State.Follow(function()
        if State.Top() ~= "Workbench" then return end
        Attempt("Following the ore's card", function()
            local bench = Bench()
            local class = bench and bench:GetClass()
            if not class or class:GetAddress() == followed then return end
            followed = class:GetAddress()
            Follow(class:GetFullName():match("^%S+%s+(.+)$"), "OnToolHandlingOreInfoCardShown", OnCardShown, Attempt)
        end)
    end)
end

return StoreOre

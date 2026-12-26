--[[
    Selected Ores
    While ores are selected in the ore box, the keys for selling and discarding work on all of them at once. Both ask
    first. With nothing selected, they work on one ore like they always do.

    Discarding does what the game's own Delete key does. If any of them are reserved, the question says so. Selling
    needs a buyer. It leaves out ores that are reserved, that the buyer won't take, or that you'd have to pay to get rid
    of. The game sells one ore at a time, so this runs that for each, one after the other.

    The game counts what's selected and has a line on the screen for it, but never connects the two. This does, each
    time the ore box opens. The bar with the keys is in SelectedOres/SelectedLine.lua.
]]

local Actions = require("Framework.Actions")
local Follow = require("Framework.Follow")
local GameKeys = require("Framework.GameKeys")
local KeptOres = require("Framework.KeptOres")
local OreBox = require("QualityOfLife.SpaceInMenus.OreBox")
local Pieces = require("Framework.Pieces")
local SelectedLine = require("QualityOfLife.SelectedOres.SelectedLine")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local SelectedOres = {}

local IsReal = Pieces.IsReal
local BOX_CLASS = "/Game/AGCMC/OreAndGem/OreStorage/BP_OreStorage.BP_OreStorage_C"
local QUESTION_CLASS = "/Game/AGCMC/UIMisc/WBPs/WBP_ConfirmWindow.WBP_ConfirmWindow_C"
local GAME_LIBRARY = "/Game/AGCMC/Misc/FunctionLibraryGCMC.Default__FunctionLibraryGCMC_C"

-- The game's own numbers.
local TO_A_BUYER = 1 -- why the ore box is open
local SELL = 1 -- a thing you can do with an ore
local BY_VALUE = 5 -- a way to sort the ore box, and the only one that it works out prices for
local QUESTION_LAYER = 3

local MOST_FRAMES = 60 -- how long one sale can take before giving up on the rest

local selected -- the name of the ore box and how many are selected in it, or nil
local asked -- the question about selling, and which ores it's for
local isSelling = false

-- By name, since once the game deletes something, its address can belong to something else.
local function IsStill(object, name) return IsReal(object) and object:GetFullName() == name end

-- What's selected ---------------------------------------------------------------

-- A list from the game, whichever way it's handed over.
local function Unwrapped(list)
    local values = {}
    for _, value in ipairs(list) do
        local worked, inside = pcall(function() return value:get() end)
        values[#values + 1] = worked and inside or value
    end
    return values
end

local function Selected(box)
    local answer = {}
    box.SelectionOverlay:GetSelectionActionTargets(box.VoxelWorldCtlCLicked, answer)
    return Unwrapped(answer.Actors or answer)
end

-- What the buyer pays for it, or nil if they won't take it. The game works this out to sort by value, so it's told
-- that's how the box is sorted, only for as long as it takes to ask.
local function PriceOf(box, ore)
    local allowed, has, quote = {}, {}, {}
    ore:CanPerformOreAction(SELL, allowed)
    if not allowed.Allowed then return nil end
    local storage = box.StorageMgr:GetViewedStorage()
    local before = storage.AutoArrangeRule
    storage.AutoArrangeRule = BY_VALUE
    local worked, problem = pcall(function() box:GetArrangeQuote(ore, 0, has, quote) end)
    storage.AutoArrangeRule = before
    if not worked then error(problem, 0) end
    return has.HasPrice and quote.Quote or nil
end

-- Which ones to sell, what they're worth together, and how many are left out for each reason.
local function SortOut(box)
    local ores, total, kept, refused = {}, 0, 0, 0
    for _, ore in ipairs(Selected(box)) do
        if KeptOres.IsKept(ore) then
            kept = kept + 1
        else
            local price = PriceOf(box, ore)
            if price and price >= 0 then
                ores[#ores + 1], total = { Ore = ore, Name = ore:GetFullName() }, total + price
            else
                refused = refused + 1
            end
        end
    end
    return ores, total, kept, refused
end

-- Selling -------------------------------------------------------------------------

local function IsWithBuyer(box) return box.StorageState == TO_A_BUYER end

local function IsAt(boxName)
    local player = State.Player()
    return player ~= nil and IsStill(player.Pawn, boxName)
end

-- The game sells the ore that's picked. With Quick Action it doesn't need the ore's window to be open, so that's set
-- for as long as it takes.
local function SellOne(box, ore)
    local wasQuick = box.InShiftQuick
    box.VoxelWorldCtlCLicked, box.ClickingVoxelWorldCtl, box.InShiftQuick = ore, ore, true
    local worked, problem = pcall(function() box:SellTheOre() end)
    box.InShiftQuick = wasQuick
    if not worked then error(problem, 0) end
end

local function IsGone(sale) return not IsStill(sale.Ore, sale.Name) or sale.Ore:IsActorBeingDestroyed() end

local function SellAll(context, box, sales)
    local boxName, sold, made, at, frames = box:GetFullName(), 0, 0, 0, 0
    isSelling = true
    local function Finish(why)
        isSelling = false
        context.Log(("Sold %d of %d selected ores for %d%s."):format(sold, #sales, made, why or ""))
        if IsStill(box, boxName) then
            box:ClearClick()
            box:SelectionReset()
        end
    end
    local function Next()
        if not (IsAt(boxName) and IsWithBuyer(box)) then
            return Finish(", because you left the buyer")
        end
        local last = sales[at]
        if last and not IsGone(last) and IsReal(box.PendingSaleOre) and frames < MOST_FRAMES then
            frames = frames + 1 -- the game is still busy with it
            return true
        end
        if last and not IsGone(last) then return Finish(", because the game didn't sell the next one") end
        at, frames = at + 1, 0
        local sale = sales[at]
        if not sale then return Finish() end
        if IsGone(sale) then return true end
        SellOne(box, sale.Ore)
        if IsGone(sale) then sold, made = sold + 1, made + box.SellValue end
        return true
    end
    local function Step()
        local goesOn = false
        if not context.Attempt("Selling the selected ores", function() goesOn = Next() end) then isSelling = false end
        if goesOn then ExecuteInGameThreadAfterFrames(1, Step) end
    end
    Step()
end

-- Asking --------------------------------------------------------------------------

-- One tag for 1 and another for more, since the words change.
local function Counted(tag, count, total)
    return Text(tag .. (count == 1 and ".One" or ".Many"), { count = count, total = total })
end

local function AskToSell(context, box)
    local ores, total, kept, refused = SortOut(box)
    local lines = { #ores > 0 and Counted("SelectedOres.Sell", #ores, math.floor(total + 0.5))
        or Text("SelectedOres.SellNone") }
    if kept > 0 then lines[#lines + 1] = Counted("SelectedOres.Kept", kept) end
    if refused > 0 then lines[#lines + 1] = Counted("SelectedOres.Refused", refused) end
    context.Log(("Selected: %d to sell for %.1f, %d reserved, %d the buyer won't take."):format(
        #ores, total, kept, refused))

    local answer = {}
    local words = FText(table.concat(lines, "\n"))
    StaticFindObject(GAME_LIBRARY):CreateConfirmWindow(words, QUESTION_LAYER, box, answer)
    if not IsReal(answer.Widget) then error("the game didn't ask", 0) end
    asked = { Question = answer.Widget:GetFullName(), Box = box, BoxName = box:GetFullName(), Ores = ores }
end

local function OnConfirmed(context, question)
    if not asked or question:GetFullName() ~= asked.Question then return end
    local mine = asked
    asked = nil
    if #mine.Ores == 0 or isSelling or not IsStill(mine.Box, mine.BoxName) then return end
    SellAll(context, mine.Box, mine.Ores)
end

-- The game just asked if you want to discard what's selected, because of our key or its own.
local function WarnAboutKept(box, isSelection)
    local question, kept = box.WBP_DiscardConfirm, 0
    if not isSelection:get() or not (IsReal(question) and question:IsInViewport()) then return end
    box.PendingDiscardOres:ForEach(function(_, ore)
        if KeptOres.IsKept(ore:get()) then kept = kept + 1 end
    end)
    if kept == 0 then return end
    local words = question.TextDescription:ToString() .. "\n" .. Counted("SelectedOres.Warning", kept)
    question.RichTextBlock_Description:SetText(FText(words))
end

-- What you can do ----------------------------------------------------------------

local MOVE = { Keys = { "LEFT_MOUSE_BUTTON" }, Words = "SelectedOres.Move" }
local ADD = { Keys = { "LEFT_CONTROL" }, Words = "SelectedOres.Add" }
-- The game's own key, which can't be changed.
local DISCARD = { Keys = { "DEL" }, Icon = "TrashCan", Colour = Pieces.RED }
local CANCEL = { Keys = { "ESCAPE" }, Words = "SelectedOres.Cancel" }

-- The key for selling can be changed, unbound or turned off.
local function PartsFor(box)
    local keys = IsWithBuyer(box) and Actions.KeysOfRow("ActionKey")
    if not keys or #keys == 0 or keys[1] == GameKeys.UNBOUND then return { MOVE, ADD, DISCARD, CANCEL } end
    return { MOVE, ADD, { Keys = keys, Icon = "Coin1" }, DISCARD, CANCEL }
end

-- One that's also picked, so its own window is open, works like any single ore.
local function IsGroup(box)
    if not selected or box:GetFullName() ~= selected.Box then return false end
    return selected.Count > 1 or not IsReal(box.VoxelWorldCtlCLicked)
end

local function Forget()
    selected = nil
    SelectedLine.Take()
end

function SelectedOres.Start(context)
    local Attempt = context.Attempt

    local function OnOpened(box)
        if not context.Active() then return end
        box.SelectionOverlay.OnSelectionCount:Add(box, FName("SelectionCountChanged"))
        context.Log("Connected the ore box's count of what's selected.")
    end
    local function OnCount(box, count)
        if not context.Active() or count:get() <= 0 or isSelling then return Forget() end
        selected = { Box = box:GetFullName(), Count = count:get() }
        SelectedLine.Show(box.WBP_Storage, selected.Count, PartsFor(box))
    end
    local function OnQuestionConfirmed(question) OnConfirmed(context, question) end
    local function OnDiscardAsked(box, isSelection)
        if context.Active() then WarnAboutKept(box, isSelection) end
    end

    local function Connect()
        Attempt("Following what's selected in the ore box", function()
            Follow(BOX_CLASS, "SelectionBegin", OnOpened, Attempt)
            Follow(BOX_CLASS, "SelectionCountChanged", OnCount, Attempt)
            Follow(BOX_CLASS, "RequestDiscardOres", OnDiscardAsked, Attempt)
            Follow(QUESTION_CLASS, "Button_Confirm", OnQuestionConfirmed, Attempt)
        end)
    end
    -- The keys for one ore ask these first. They give back whether they did something.
    local function ForSelection(run)
        return function(box)
            if not context.Active() or not (isSelling or IsGroup(box)) then return false end
            if not isSelling then run(box) end
            return true
        end
    end
    OreBox.ForSelection.Button_Sell = ForSelection(function(box) AskToSell(context, box) end)
    OreBox.ForSelection.Button_Discard = ForSelection(function(box) box:RequestDiscardOres(true) end)
    State.OnArrive(Connect)
    ExecuteInGameThread(Connect)

    SelectedOres.OnSettingsChanged = function()
        if not context.Active() then Forget() end
    end
end

return SelectedOres

--[[
    Discard Ore
    With Quick Action held, one key discards an ore: the one you've picked in the ore box, or else the one you're
    pointing at, or the one on the Workbench. It's the same as clicking the game's Discard button, so the game still
    asks first.
]]

local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local OreBox = require("QualityOfLife.SpaceInMenus.OreBox")
local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")
local Wait = require("QualityOfLife.SpaceInMenus.Wait")

local DiscardOre = {}

local IsReal = Pieces.IsReal
local BUTTON = "Button_Discard"
local IN_ORE_BOX = { What = "Discarding the ore", Button = BUTTON, AsksFirst = true }
local USING_TOOL = 4 -- the game's number for what your hands are doing

-- The bench you're at, if the ore on it is yours. At Reception it's used to look at a seller's.
local function Bench()
    local bench = State.Player().Pawn
    return not bench.ReceptionTableState and IsReal(bench.CurrentVoxelWorldCtl) and bench or nil
end

local function DiscardFromBench(context)
    local bench = Bench()
    if not bench then return context.Log("Not discarding anything, because there's no ore on the bench.") end
    -- A tutorial can limit what you can do at the bench.
    if bench.bTutorialLock or bench.ToolHandling:GetState() == USING_TOOL then return end
    local card = OreCard.OnBench(bench)
    if card then
        if not PressOnce(card[BUTTON]) then return context.Log("This ore can't be discarded.") end
    else
        bench:Dispatcher_Discard_Event() -- what the card's button runs
    end
    context.Log("Discarding the ore on the bench.")
end

local function BenchButton()
    local bench = Bench()
    local card = bench and OreCard.OnBench(bench)
    return card and card.EnabledInteraction and card[BUTTON] or nil
end

function DiscardOre.Start(context)
    local function Add(place, discard, button)
        Actions.Add({
            What = "Discarding the ore", Row = "DiscardOre", Setting = "Key", Default = "X", Quick = true, In = place,
            Context = context, Button = button,
            Run = function()
                if not Wait.IsWaiting() then discard() end
            end,
        })
    end
    Add("Ore Box", function() OreBox.Press(context, IN_ORE_BOX) end, function() return OreBox.CardButton(BUTTON) end)
    Add("Workbench", function() DiscardFromBench(context) end, BenchButton)

    ExtraKeyRows.Add({
        Name = "DiscardOre", Words = "Mod.Discard", Info = "Mod.DiscardKey.Info",
        Setting = "Features.DiscardOre.Key", Context = context,
    })
end

return DiscardOre

--[[
    Ore Details
    A key of our own that shows the details of the ore on the bench, the same as clicking it. It starts out unbound.

    The game has a key for that too, but it's always Space, which is ours for storing the ore. The game only tells the
    bench that it was pressed, so this takes the bench off the list of who gets told. That isn't saved anywhere.
    A controller's button for it goes through the same list, so it does nothing either.

    Shares the on/off switch of Action Hotkeys, since that's what the game's key gets in the way of.
]]

local Actions = require("Framework.Actions")
local ByName = require("Framework.ByName")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local GameKeys = require("Framework.GameKeys")
local HeldTool = require("Framework.HeldTool")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local OreDetails = {}

local BENCH_CLASS = "BP_Workbench_C"
local SHOWS = "RequestCurrentOreDetails" -- what the bench runs when it's told

-- Also at Reception, where the same bench is used to look at someone else's ore.
local function Bench()
    local bench, hands = HeldTool.Bench()
    if not bench or ByName.ClassOf(bench) ~= BENCH_CLASS then return nil end
    return bench, hands
end

local function IsTold(list)
    for _, one in ipairs(list:GetBindings()) do
        if one.FunctionName:ToString() == SHOWS then return true end
    end
    return false
end

function OreDetails.Start(context)
    local hasTaken = false -- since the game started

    -- A save that loads has a new bench, and the game puts that one on the list again.
    local function Update()
        local isOurs = context.Active() ~= nil
        if not isOurs and not hasTaken then return end
        local bench, hands = Bench()
        if not bench then return end
        local list = hands.OnShowOreDetails
        if IsTold(list) ~= isOurs then return end
        if isOurs then list:Remove(bench, FName(SHOWS)) else list:Add(bench, FName(SHOWS)) end
        if IsTold(list) == isOurs then error("the game's list didn't change") end
        hasTaken = true
        context.Log(isOurs and "The game's key for Ore Details is off." or "The game's key for Ore Details is back.")
    end
    local function TryUpdate() context.Attempt("Changing the game's key for Ore Details", Update) end

    Actions.Add({
        What = "Showing the ore's details", Row = "OreDetails", Setting = "OreDetailsKey", Default = GameKeys.UNBOUND,
        In = { "Workbench", "Reception" }, Context = context,
        Run = function()
            local bench = Bench()
            if bench and Pieces.IsReal(bench.CurrentVoxelWorldCtl) then bench[SHOWS](bench) end
        end,
    })
    ExtraKeyRows.Add({
        Name = "OreDetails", Words = "Mod.OreDetails", Info = "Mod.OreDetails.Info",
        Setting = "Features.ActionHotkeys.OreDetailsKey", Context = context,
    })
    State.OnArrive(TryUpdate)
    OreDetails.OnSettingsChanged = TryUpdate
end

return OreDetails

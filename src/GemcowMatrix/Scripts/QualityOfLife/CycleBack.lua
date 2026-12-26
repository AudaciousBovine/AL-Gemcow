--[[
    Cycle Back
    A key that goes back to the kind of consumable before, such as the last canister you had in the sprayer. The game
    only has one that goes forward. It starts out on that same key, so it needs Quick Action too.

    The game goes around in a loop, so going forward past all the others is the same as going back one. That way the
    game does every swap itself. With two kinds, it's one swap.
]]

local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local HeldTool = require("Framework.HeldTool")
local IsReal = require("Framework.Pieces").IsReal

local CycleBack = {}

local MOST = 12 -- more kinds than any tool takes, so a surprise can't keep it going

-- How many kinds you had to pick from, besides the one that was in the tool. The game fills these in as it cycles.
local function CountOthers(tool)
    local installed = tool.CycleInstalledType
    local seen, count = {}, 0
    if IsReal(installed) then seen[installed:GetAddress()] = true end
    tool.CycleCandidateTypes:ForEach(function(_, element)
        local kind = element:get()
        if not IsReal(kind) or seen[kind:GetAddress()] then return end
        seen[kind:GetAddress()] = true
        count = count + 1
    end)
    return count
end

local function GoBack(context)
    local tool = HeldTool.Get()
    if not tool or tool.QuickConsumableType:ToString() == "" then return end -- it doesn't take any
    tool:QuickCycleConsumable()
    local others = CountOthers(tool)
    for _ = 2, math.min(others, MOST) do tool:QuickCycleConsumable() end
    context.Log(("Went back a consumable, with %d other kinds."):format(others))
end

function CycleBack.Start(context)
    Actions.Add({
        What = "Going back a consumable", Row = "CycleBack", Setting = "Key", Default = "G",
        In = { "Workbench", "Reception" }, Hands = "Tool", Context = context,
        Run = function() GoBack(context) end,
    })
    ExtraKeyRows.Add({
        Name = "CycleBack", Words = "Mod.CycleBack", Info = "Mod.CycleBackKey.Info",
        Setting = "Features.CycleBack.Key", Context = context,
    })
end

return CycleBack

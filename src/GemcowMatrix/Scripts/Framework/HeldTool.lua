--[[
    Held Tool
    HeldTool.Get() is the tool in your hand at the bench you're sitting at, or nil.
    HeldTool.Bench() is that bench and its part that holds tools, or nil if you aren't at one that has it.
    HeldTool.Sliders(tool) is the names of the sliders it has on the screen, from left to right.
]]

local IsReal = require("Framework.Pieces").IsReal
local State = require("Framework.State.State")

local HeldTool = {}

function HeldTool.Bench()
    local controller = State.Player()
    local bench = controller and controller.Pawn
    local hands = bench and IsReal(bench) and bench.ToolHandling
    if not (hands and IsReal(hands)) then return nil end
    return bench, hands
end

function HeldTool.Get()
    local _, hands = HeldTool.Bench()
    local tool = hands and hands.HeldTool
    return tool and IsReal(tool) and tool or nil
end

function HeldTool.Sliders(tool)
    local found, names = {}, {}
    tool.DetailNameToWBPAdjustPanel:ForEach(function(name, panel)
        local slider = panel:get()
        local line = IsReal(slider) and slider:GetParent()
        if line and IsReal(line) then
            found[#found + 1] = { Name = name:get():ToString(), At = line:GetChildIndex(slider) }
        end
    end)
    table.sort(found, function(one, other) return one.At < other.At end)
    for i, slider in ipairs(found) do names[i] = slider.Name end
    return names
end

return HeldTool

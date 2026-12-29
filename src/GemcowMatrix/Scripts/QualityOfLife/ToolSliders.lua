--[[
    Tool Sliders
    Keys that move a tool's sliders one step back or forward, such as a chisel's hardness and toughness. They stop at
    the ends. The game's own two keys mean different things on different tools, so they're blocked while this is on.

    The first slider is the one on the left. Both start out on the same two keys, so the second one needs Quick Action.

    A tool without a slider we know, such as the separating saw, does what it always did with those two keys.
]]

local Actions = require("Framework.Actions")
local BlockWhileHeld = require("Framework.BlockWhileHeld")
local ByName = require("Framework.ByName")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local HeldTool = require("Framework.HeldTool")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local ToolSliders = {}

local GAME_KEYS = { "/Game/AGCMC/Input/InputActions/IA_ToolAdjust1", "/Game/AGCMC/Input/InputActions/IA_ToolAdjust2" }

local KEYS = {
    { Setting = "Back1Key", Default = "Q", Slider = 1, IsForward = false },
    { Setting = "Forward1Key", Default = "E", Slider = 1, IsForward = true },
    { Setting = "Back2Key", Default = "Q", Slider = 2, IsForward = false },
    { Setting = "Forward2Key", Default = "E", Slider = 2, IsForward = true },
}

-- Levels ------------------------------------------------------------------------

local function LevelOf(tool, slider)
    local value, level = {}, {}
    tool:GetCurrentAdjustableDetailValue(slider, value, level)
    return level.Level
end

-- The slider on the screen has one box for each level, however the tool keeps its levels.
local function HighestOf(tool, slider)
    local highest
    tool.DetailNameToWBPAdjustPanel:ForEach(function(name, panel)
        if name:get():ToString() == slider then highest = panel:get().HorizontalBox_LevelUnits:GetChildrenCount() end
    end)
    return highest
end

-- The game's own step goes around to the other end, so this has to know when it's at one.
local function IsAtEnd(tool, slider, isForward)
    local level = LevelOf(tool, slider)
    if isForward then return level >= HighestOf(tool, slider) end
    return level <= 1
end

-- What some tools do as well ------------------------------------------------------

-- The drill's own step only goes back, so this does the same checks and saves the same number, both ways.
local function StepDrill(tool, slider, isForward)
    if not tool.Holding or tool.IsPhantom or tool.Pressing then return end
    if Pieces.IsReal(tool.AsyncTask_ToolTransform) then return end
    tool:AdjustAdjustableDetail(slider, isForward)
    local setting = tool.DrillToughnessMode and "DrillToughnessSetting" or "DrillHardnessSetting"
    tool:SetItemDataDetailValue(setting, tostring(LevelOf(tool, slider)))
end

local function StepPrecision(tool, _, isForward) tool:AdjustUniversalLevel(isForward) end

local function StepSprayer(tool, slider, isForward)
    tool:AdjustAdjustableDetail(slider, isForward)
    if slider == "AngleAdjust" then tool:UpdateConeTransform() end -- the spray's shape
end

local DRILL = "BP_Tool_Chisel_HandDrill_C"
local OWN_STEP = {
    [DRILL] = StepDrill,
    BP_Tool_Chisel_Precision_C = StepPrecision,
    BP_Tool_Sprayer_C = StepSprayer,
}

--------------------------------------------------------------------------------

local function Step(context, key)
    local tool = HeldTool.Get()
    if not tool then return end
    local class = ByName.ClassOf(tool)
    -- It has one slider and two modes, so either key for the second slider switches the mode.
    if class == DRILL and key.Slider == 2 then return tool:SwitchDrillMode() end

    local sliders = HeldTool.Sliders(tool)
    local slider = sliders[key.Slider]
    if slider then
        if IsAtEnd(tool, slider, key.IsForward) then return end
        if OWN_STEP[class] then return OWN_STEP[class](tool, slider, key.IsForward) end
        return tool:AdjustAdjustableDetail(slider, key.IsForward)
    end
    if #sliders > 0 then return end -- it only has one
    if key.Slider ~= 1 then return end
    context.Log("No sliders were found on the " .. class .. ", so it gets the game's own key.")
    if key.IsForward then tool:OnToolAdjust2_Event() else tool:OnToolAdjust1_Event() end
end

function ToolSliders.Start(context)
    for _, key in ipairs(KEYS) do
        local name = "ToolSliders" .. key.Setting
        Actions.Add({
            What = "Moving a tool's slider", Row = name, Setting = key.Setting, Default = key.Default,
            In = { "Workbench", "Reception" }, Hands = "Tool", Context = context,
            Run = function() Step(context, key) end,
        })
        ExtraKeyRows.Add({
            Name = name, Words = "Mod." .. key.Setting, Info = "Mod." .. key.Setting .. ".Info",
            Setting = "Features.ToolSliders." .. key.Setting, Context = context,
        })
    end

    local function BlockGameKeys()
        if not context.Active() then return end
        context.Attempt("Blocking the game's slider keys", function()
            for _, path in ipairs(GAME_KEYS) do BlockWhileHeld(path, true) end
        end)
    end
    ExecuteInGameThread(BlockGameKeys)
    State.OnArrive(BlockGameKeys)
end

return ToolSliders

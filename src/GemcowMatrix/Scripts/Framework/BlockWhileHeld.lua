--[[
    Block While Held
    Makes the game ignore one of its keys while Quick Action or Ctrl is held. That leaves the two together free for
    something of ours, such as reserving with Quick Action and the key for Rotate Ore.

    BlockWhileHeld(path) takes the path of the game's input action to block. It's safe to call again. It follows
    whatever keys that and Quick Action are set to in the game's settings.
    BlockWhileHeld(path, true) blocks it all the time, for a key that we do something else with.

    It uses the game's own kind of rule for this, on its list of keys, so the game does the checking. That isn't saved
    anywhere, so the game is back to normal the next time it starts without this.
]]

local GameKeys = require("Framework.GameKeys")
local Pieces = require("Framework.Pieces")

local KEY_LIST = "/Game/AGCMC/Input/IMC_GCMC_I"
local CTRL = "/Game/AGCMC/Input/InputActions/IA_CtrlModifier"
local RULE_CLASS = "/Script/EnhancedInput.InputTriggerChordBlocker"
local ALWAYS_CLASS = "/Script/EnhancedInput.InputTriggerChordAction"
local REBUILD = 1 -- the game's number for reading its keys again, without letting go of the ones that are held

local rules = {} -- by the input action's path

local function IsDone(path)
    for _, rule in ipairs(rules[path] or {}) do
        if not Pieces.IsReal(rule) then return false end
    end
    return rules[path] ~= nil
end

-- What each rule is, and what it looks at. The game only listens to a key with the second kind while its action is on,
-- and one that isn't on any key never is.
local function RulesFor(list, isAlways)
    if isAlways then
        local never = StaticConstructObject(StaticFindObject("/Script/EnhancedInput.InputAction"), list)
        return ALWAYS_CLASS, { never }
    end
    local quick = GameKeys.QuickAction()
    if not (quick and Pieces.IsReal(quick)) then error("the game's Quick Action wasn't found") end
    return RULE_CLASS, { quick, Pieces.Load(CTRL) }
end

return function(path, isAlways)
    if IsDone(path) then return end
    local list, blocked = Pieces.Load(KEY_LIST), Pieces.Load(path)
    local class, actions = RulesFor(list, isAlways)
    local made = {}
    list.DefaultKeyMappings.Mappings:ForEach(function(_, element)
        local mapping = element:get()
        if mapping.Action:GetAddress() ~= blocked:GetAddress() then return end
        for _, action in ipairs(actions) do
            local rule = StaticConstructObject(StaticFindObject(class), list)
            rule.ChordAction = action
            local count = #mapping.Triggers
            mapping.Triggers[count + 1] = rule
            if #mapping.Triggers ~= count + 1 then error("the game's key list didn't take the rule") end
            made[#made + 1] = rule
        end
    end)
    if #made == 0 then error("the key wasn't found in the game's list") end
    rules[path] = made
    local input = FindFirstOf("EnhancedInputLocalPlayerSubsystem")
    if Pieces.IsReal(input) then input:RequestRebuildControlMappings({}, REBUILD) end
end

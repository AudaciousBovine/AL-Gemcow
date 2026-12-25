--[[
    Actions
    The one place that hears a key and decides what it does. One press does one thing: the action for whatever's on
    top of State's stack. That's read once, when the key goes down, so anything that opens because of a press has to
    wait for the next one.

    Actions.Add({ What = "Storing the ore", Key = "SPACE", In = "Workbench", Context = context, Run = function })
    - Key is from the mod's config, such as "SPACE", or "SHIFT+SPACE" for one that needs Shift held.
    - Default is the key to use if that one isn't a key.
    - In is the place or menu that has to be on top, by its name in Places or Menus, or a list of them.
    - Run happens on the game's thread, and gets the name of what was on top. A problem in it is written to the log
      with What.

    GameUsesIt = true is for a key the game uses for the same kind of thing. The action is then picked by the stack from
    just before the press. If the game changed anything because of it, that was the one thing, and Run doesn't happen.

    Actions.ChangeKey(action, key) is for a key that's set in the game's own settings.
    Actions.Try(action) runs it for something other than its key, such as a button on the screen.
    Actions.AreBlocked() is whether something is going on that none of our keys should interrupt.
]]

local Keys = require("Framework.Keys")
local State = require("Framework.State.State")

local Actions = {}

-- No key of ours does anything during these.
local BLOCKED_BY = { "Loading", "System", "Paused", "Cutscene", "Typing" }

local FRAMES_TO_WAIT = 2 -- the game uses some of the same keys, and it goes first

local byKey = {} -- for each key, its actions by what has to be on top

function Actions.AreBlocked()
    for _, state in ipairs(BLOCKED_BY) do
        if State.Is(state) then return true end
    end
    return false
end

local function IsSame(stack, other) return table.concat(stack, " > ") == table.concat(other, " > ") end

-- The action for that exact place or menu, or else the one for its kind.
local function ActionFor(actions, name)
    if actions[name] then return actions[name] end
    for _, kind in ipairs(State.KindsOf(name)) do
        if actions[kind] then return actions[kind] end
    end
    return nil
end

local function Fitting(actions)
    if Actions.AreBlocked() then return nil end
    local before = State.StackBefore()
    local action, top = ActionFor(actions, before[#before]), before[#before]
    if not (action and action.GameUsesIt) then
        top = State.Top()
        action = ActionFor(actions, top)
        if action and action.GameUsesIt then return nil end -- it only just got there, so the press wasn't for it
    end
    if not action or not action.Context.Active() then return nil end
    return action, top, before
end

local function Run(action, top)
    local worked, problem = pcall(action.Run, top)
    if not worked then action.Context.Log(action.What .. " didn't work: " .. tostring(problem)) end
end

local function OnPress(actions)
    local action, top, before = Fitting(actions)
    if not action then return end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        local didGameAct = action.GameUsesIt and (Actions.AreBlocked() or not IsSame(before, State.Stack()))
        if not didGameAct then Run(action, top) end
    end)
end

-- UE4SS only runs a key's callback when exactly its modifiers are held, so Space never runs with Shift + Space.
local function Listen(key, needsShift, actions)
    local function Heard()
        ExecuteInGameThread(function()
            local worked, problem = pcall(OnPress, actions)
            if not worked then print("[GemcowMatrix] Hearing a key didn't work: " .. tostring(problem) .. "\n") end
        end)
    end
    if needsShift then
        RegisterKeyBind(Key[key], { ModifierKey.SHIFT }, Heard)
    else
        RegisterKeyBind(Key[key], Heard)
    end
end

local function PlacesOf(action) return type(action.In) == "table" and action.In or { action.In } end

function Actions.Add(action)
    local key, needsShift = Keys.Read(action.Key or action.Default)
    if not key then
        action.Context.Log(tostring(action.Key) .. " isn't a key, using " .. action.Default .. " instead.")
        key, needsShift = Keys.Read(action.Default)
    end
    local name = (needsShift and "SHIFT+" or "") .. key
    if not byKey[name] then
        byKey[name] = {}
        Listen(key, needsShift, byKey[name])
    end
    for _, place in ipairs(PlacesOf(action)) do
        -- Two for the same press would mean one of them never runs, so say so instead of picking quietly.
        local other = byKey[name][place]
        if other then
            action.Context.Log(("%s and %s both use %s in the %s, so %s is off there."):format(
                other.What, action.What, name, place, action.What))
        else
            byKey[name][place] = action
        end
    end
end

-- Every action that a key could run right now.
function Actions.Here()
    local here, top = {}, State.Top()
    for _, actions in pairs(byKey) do
        local action = ActionFor(actions, top)
        if action and action.Context.Active() then here[#here + 1] = action end
    end
    return here
end

function Actions.ChangeKey(action, key)
    for _, actions in pairs(byKey) do
        for place, other in pairs(actions) do
            if other == action then actions[place] = nil end
        end
    end
    action.Key = key
    Actions.Add(action)
end

function Actions.Try(action)
    local fits = {}
    for _, place in ipairs(PlacesOf(action)) do fits[place] = action end
    local fitting, top, before = Fitting(fits)
    if fitting and IsSame(before, State.Stack()) then Run(action, top) end
end

return Actions

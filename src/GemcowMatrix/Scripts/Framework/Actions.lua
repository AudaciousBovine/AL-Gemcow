--[[
    Actions
    The one place that hears a key and decides what it does. One press does one thing: the action for whatever's on
    top of State's stack. That's read once, when the key goes down, so anything that opens because of a press has to
    wait for the next one.

    Actions.Add({ What = "Storing the ore", Key = "SPACE", In = "Workbench", Context = context, Run = function })
    - Key is from the mod's config, such as "SPACE", or "SHIFT+SPACE" for one that needs Shift held.
    - Default is the key to use if that one isn't a key.
    - In is the place or menu that has to be on top, by its name in Places or Menus.
    - Run happens on the game's thread. A problem in it is written to the log with What.
]]

local Keys = require("Framework.Keys")
local State = require("Framework.State.State")
local Typing = require("Framework.Typing")

local Actions = {}

-- No key of ours does anything during these.
local BLOCKED_BY = { "Loading", "System", "Paused", "Cutscene" }

local FRAMES_TO_WAIT = 2 -- the game uses some of the same keys, and it goes first

local byKey = {} -- for each key, its actions by what has to be on top

local function Fitting(actions)
    for _, state in ipairs(BLOCKED_BY) do
        if State.Is(state) then return nil end
    end
    local action = actions[State.Top()]
    if not action or not action.Context.Active() or Typing() then return nil end
    return action
end

local function OnPress(actions)
    local action = Fitting(actions)
    if not action then return end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        local worked, problem = pcall(action.Run)
        if not worked then action.Context.Log(action.What .. " didn't work: " .. tostring(problem)) end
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
    -- Two for the same press would mean one of them never runs, so say so instead of picking quietly.
    local other = byKey[name][action.In]
    if other then
        action.Context.Log(("%s and %s both use %s in the %s, so %s is off."):format(
            other.What, action.What, name, action.In, action.What))
        return
    end
    byKey[name][action.In] = action
end

return Actions

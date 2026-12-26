--[[
    Actions
    The one place that hears a key and decides what it does. One press does one thing: the action for whatever's on
    top of State's stack. That's read once, when the key goes down, so anything that opens because of a press has to
    wait for the next one.

    Actions.Add({ What = "Storing the ore", Setting = "Key", Default = "SPACE", In = "Workbench", Context = context,
        Run = function })
    - Setting is what the key is called in the feature's settings. Key is the key itself, if it's not from there.
    - GameKey is instead of those, for a key from the game's own settings. It's the path of the game's input action.
    - Default is the key to use if that one isn't a key.
    - Quick = true is for one that needs Quick Action held too. That's Left Shift, unless it's changed in the game's
      settings.
    - AnyHeld = true is for one that works whether or not something like Shift is held, such as while you're sprinting.
      Its key can be Shift, Ctrl or Alt itself too.
    - In is the place or menu that has to be on top, by its name in Places or Menus, or a list of them.
    - Run happens on the game's thread, and gets the name of what was on top. A problem in it is written to the log
      with What.

    GameUsesIt = true is for a key the game uses for the same kind of thing. The action is then picked by the stack from
    just before the press. If the game changed anything because of it, that was the one thing, and Run doesn't happen.

    Actions.ReadKeys() looks at the settings again, for keys that have changed.
    Actions.ChangeKey(action, key) is for a key that's set in the game's own settings.
    Actions.KeysOf(action) is every key to press for it, in order.
    Actions.LastKey() is the key that ran the last action, without Quick Action.
    Actions.IsGamePressing(button) is whether the game presses that button for the same key press by itself.
    Actions.Try(action) runs it for something other than its key, such as a button on the screen.
    Actions.AreBlocked(except) is whether something is going on that none of our keys should interrupt. Except is a
    state that doesn't count, if there is one.
]]

local GameKeys = require("Framework.GameKeys")
local Keys = require("Framework.Keys")
local State = require("Framework.State.State")

local Actions = {}

-- No key of ours does anything during these.
local BLOCKED_BY = { "Loading", "System", "Paused", "Cutscene", "Typing" }

local FRAMES_TO_WAIT = 2 -- the game uses some of the same keys, and it goes first

-- What can be held along with a key. UE4SS only runs a key's callback when exactly its modifiers are held.
local HELD = { "SHIFT", "CONTROL", "ALT" }

local all = {}
-- For each key, its Plain actions, its Quick ones, and ones for when anything else is Held, by what has to be on top.
local byKey = {}
local heard = {} -- which keys are listened to, since that can't be undone
local lastKey

function Actions.AreBlocked(except)
    for _, state in ipairs(BLOCKED_BY) do
        if state ~= except and State.Is(state) then return true end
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

local function OnPress(key, actions)
    local action, top, before = Fitting(actions)
    if not action then return end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        local didGameAct = action.GameUsesIt and (Actions.AreBlocked() or not IsSame(before, State.Stack()))
        if didGameAct then return end
        lastKey = key
        Run(action, top)
    end)
end

-- The key's plain actions, or its quick ones if Quick Action is held too. If something else is, only the ones that
-- don't mind.
local function Wanted(key, modifier)
    local both, quick = byKey[key], GameKeys.Quick()
    if not both then return nil end -- nothing uses it anymore
    if modifier then return modifier == GameKeys.Modifier(quick) and both.Quick or both.Held end
    local isQuick = not GameKeys.Modifier(quick) and GameKeys.IsDown(quick)
    return isQuick and both.Quick or both.Plain
end

local function Listen(key, modifier)
    local name = key .. (modifier or "")
    if heard[name] then return end
    heard[name] = true
    local function Heard()
        ExecuteInGameThread(function()
            local worked, problem = pcall(function()
                local actions = Wanted(key, modifier)
                if actions then OnPress(key, actions) end
            end)
            if not worked then print("[GemcowMatrix] Hearing a key didn't work: " .. tostring(problem) .. "\n") end
        end)
    end
    -- Shift, Ctrl and Alt aren't keys of their own in UE4SS. Their numbers work, but pressing one counts as holding it.
    local itself, held = GameKeys.Modifier(key), {}
    for _, each in pairs({ itself, modifier }) do held[#held + 1] = ModifierKey[each] end
    local number = itself and ModifierKey[itself] or Key[key]
    if #held > 0 then RegisterKeyBind(number, held, Heard) else RegisterKeyBind(number, Heard) end
end

local function PlacesOf(action) return type(action.In) == "table" and action.In or { action.In } end

-- What it's set to. Nil if that's from a feature that's off, or it isn't set to anything.
local function WantedKey(action)
    if action.Key then return action.Key end
    local settings = action.Setting and action.Context.Active()
    return settings and settings[action.Setting]
end

local function ReadKey(action, wanted) return Keys.Read(wanted, action.AnyHeld) end

local function Bind(action)
    local wanted = WantedKey(action) or action.Default
    local key = ReadKey(action, wanted)
    if not key then
        action.Context.Log(tostring(wanted) .. " isn't a key, using " .. action.Default .. " instead.")
        key = ReadKey(action, action.Default)
    end
    action.IsOn = key
    byKey[key] = byKey[key] or { Plain = {}, Quick = {}, Held = {} }
    Listen(key)
    if action.Quick or action.AnyHeld then
        for _, modifier in ipairs(HELD) do
            if modifier ~= GameKeys.Modifier(key) then Listen(key, modifier) end
        end
    end
    local mine = byKey[key]
    local lists = { action.Quick and mine.Quick or mine.Plain }
    if action.AnyHeld then lists = { mine.Plain, mine.Quick, mine.Held } end
    for _, place in ipairs(PlacesOf(action)) do
        for _, actions in ipairs(lists) do
            -- Two for the same press would mean one of them never runs, so say so instead of picking quietly.
            local other = actions[place]
            if other then
                action.Context.Log(("%s and %s both use %s in the %s, so %s is off there."):format(
                    other.What, action.What, key, place, action.What))
            else
                actions[place] = action
            end
        end
    end
end

function Actions.Add(action)
    all[#all + 1] = action
    Bind(action)
end

-- All of them, since changing one can make room for another.
local function BindAll()
    byKey = {}
    for _, action in ipairs(all) do Bind(action) end
end

function Actions.ReadKeys()
    for _, action in ipairs(all) do
        local wanted = WantedKey(action)
        if wanted and ReadKey(action, wanted) ~= action.IsOn then return BindAll() end
    end
end

function Actions.KeysOf(action)
    if action.Quick then return { GameKeys.Quick(), action.IsOn } end
    return { action.IsOn }
end

function Actions.LastKey() return lastKey end

function Actions.IsGamePressing(button)
    return GameKeys.PressesButtons(lastKey) and button.Button:HasKeyboardFocus()
end

-- Every action that a key could run right now.
function Actions.Here()
    local here, top = {}, State.Top()
    for _, both in pairs(byKey) do
        for _, actions in pairs(both) do
            local action = ActionFor(actions, top)
            if action and action.Context.Active() then here[#here + 1] = action end
        end
    end
    return here
end

function Actions.ChangeKey(action, key)
    local isNew = action.IsOn == nil
    action.Key = key
    if isNew then Actions.Add(action) else BindAll() end
end

function Actions.Try(action)
    local fits = {}
    for _, place in ipairs(PlacesOf(action)) do fits[place] = action end
    local fitting, top, before = Fitting(fits)
    if fitting and IsSame(before, State.Stack()) then Run(action, top) end
end

-- Keys can only be changed in the pause menu, or before a save is loaded.
local function ReadGameKeys()
    local worked, problem = pcall(function()
        GameKeys.ReadQuick()
        for _, action in ipairs(all) do
            if action.GameKey then action.Key = GameKeys.For(StaticFindObject(action.GameKey)) or action.Key end
        end
        Actions.ReadKeys()
    end)
    if not worked then print("[GemcowMatrix] Reading the game's keys didn't work: " .. tostring(problem) .. "\n") end
end
local wasInSystem = false
State.Follow(function()
    local isInSystem = State.Is("System")
    if wasInSystem and not isInSystem then ReadGameKeys() end
    wasInSystem = isInSystem
end)
State.OnArrive(ReadGameKeys)

return Actions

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
    - Row is the name of its row in KeyGroups. If a key does more than one thing in the same place, the one that's
      higher up only needs the key, the next one needs Quick Action too, and a third one needs Ctrl. See SharedKeys.
    - Quick = true is for one that uses something up, so it always needs Quick Action held too, or Ctrl if that's taken.
      Quick Action is Left Shift, unless it's changed in the game's settings.
    - AnyHeld = true is for one that works whether or not something like Shift is held, such as while you're sprinting.
      Its key can be Shift, Ctrl or Alt itself too.
    - In is the place or menu that has to be on top, by its name in Places or Menus, or a list of them.
    - Hands = "Tool" is for one that needs a tool in your hand, and "Empty" is for one that needs there not to be. One
      of each can have the same key.
    - Run happens on the game's thread, and gets the name of what was on top. A problem in it is written to the log
      with What.

    GameUsesIt = true is for a key the game uses for the same kind of thing. The action is then picked by the stack from
    just before the press. If the game changed anything because of it, that was the one thing, and Run doesn't happen.

    Actions.Start() is for once every feature has added its own. Nothing listens before that.
    Actions.ReadKeys() looks at the settings again, for keys that have changed.
    Actions.ReadGameKeys() does that for the game's keys too.
    Actions.ChangeKey(action, key) is for a key that's set in the game's own settings.
    Actions.KeysOf(action) is every key to press for it, in order. None if it's unbound or there's no room for it.
    Actions.KeysOfRow(row) is the same for a row, or nil if nothing uses it, and whether there's no room for it.
    Actions.LastKey() is the key that ran the last action, without Quick Action.
    Actions.IsGamePressing(button) is whether the game presses that button for the same key press by itself.
    Actions.Try(action) runs it for something other than its key, such as a button on the screen.
    Actions.AreBlocked(except) is whether something is going on that none of our keys should interrupt. Except is a
    state that doesn't count, if there is one.
]]

local GameKeys = require("Framework.GameKeys")
local HeldTool = require("Framework.HeldTool")
local Keys = require("Framework.Keys")
local KeyUses = require("Framework.KeyUses")
local SharedKeys = require("Framework.SharedKeys")
local State = require("Framework.State.State")

local Actions = {}

-- No key of ours does anything during these.
local BLOCKED_BY = { "Loading", "System", "Paused", "Cutscene", "Typing" }

local FRAMES_TO_WAIT = 2 -- the game uses some of the same keys, and it goes first

-- What can be held along with a key. UE4SS only runs a key's callback when exactly its modifiers are held.
local HELD = { "SHIFT", "CONTROL", "ALT" }

local all = {}
-- For each key, its actions by what has to be on top: Plain ones, ones with Quick Action or Control held, and ones for
-- when anything else is Held.
local byKey = {}
local heard = {} -- which keys are listened to, since that can't be undone
local lastKey
local uses = {} -- each row's actions, and what has to be held for them. See SharedKeys.
local hasStarted, lastRead = false, nil

function Actions.AreBlocked(except)
    for _, state in ipairs(BLOCKED_BY) do
        if state ~= except and State.Is(state) then return true end
    end
    return false
end

local function IsSame(stack, other) return table.concat(stack, " > ") == table.concat(other, " > ") end

-- The action for that exact place or menu, or else for its kind, that works with what's in your hand right now.
local function ActionFor(actions, name)
    for _, place in ipairs({ name, table.unpack(name and State.KindsOf(name) or {}) }) do
        for _, action in ipairs(actions[place] or {}) do
            if not action.Hands or action.Hands == (HeldTool.Get() and "Tool" or "Empty") then return action end
        end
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
    if modifier and modifier == GameKeys.Modifier(quick) then return both.Quick end
    if modifier then return modifier == "CONTROL" and both.Control or both.Held end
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

-- What it's set to. Nil if that's from a feature that's off, or it isn't set to anything.
local function WantedKey(action)
    if action.Key then return action.Key end
    local settings = action.Setting and action.Context.Active()
    return settings and settings[action.Setting]
end

-- Nil if its feature is off.
local function ReadKey(action)
    if not action.Context.Active() then return nil end
    local wanted = WantedKey(action) or action.Default
    local key = Keys.Read(wanted, action.AnyHeld)
    if key then return key end
    action.Context.Log(tostring(wanted) .. " isn't a key, using " .. action.Default .. " instead.")
    return Keys.Read(action.Default, action.AnyHeld)
end

local LISTS = {
    Plain = { "Plain" }, Quick = { "Quick" }, Control = { "Control" }, All = { "Plain", "Quick", "Control", "Held" },
}

local function Bind(action, key, level)
    action.Level = level
    byKey[key] = byKey[key] or { Plain = {}, Quick = {}, Control = {}, Held = {} }
    Listen(key)
    if level ~= "Plain" then
        for _, modifier in ipairs(HELD) do
            if modifier ~= GameKeys.Modifier(key) then Listen(key, modifier) end
        end
    end
    for _, place in ipairs(KeyUses.PlacesOf(action)) do
        for _, list in ipairs(LISTS[level]) do
            local actions = byKey[key][list]
            actions[place] = actions[place] or {}
            table.insert(actions[place], action)
        end
    end
end

-- All of them, since changing one can make room for another.
local function BindAll()
    for _, action in ipairs(all) do action.IsOn, action.Level = ReadKey(action), nil end
    byKey, uses = {}, KeyUses.Find(all)
    SharedKeys.Share(uses, GameKeys.Quick())
    for _, use in ipairs(uses) do
        for _, action in ipairs(use.Level and use.Actions or {}) do Bind(action, use.Key, use.Level) end
        if not use.Level and use.Key ~= GameKeys.UNBOUND and #use.Actions > 0 then
            use.Actions[1].Context.Log(("%s is off, because %s already does too much there."):format(
                use.Actions[1].What, use.Key))
        end
    end
end

-- Everything that decides which key does what.
local function Describe()
    local words = { GameKeys.Quick(), KeyUses.GameKeys() }
    for _, action in ipairs(all) do
        words[#words + 1] = action.Context.Active() and tostring(WantedKey(action)) or "-"
    end
    return table.concat(words, " ")
end

function Actions.ReadKeys()
    if not hasStarted then return end
    local now = Describe()
    if now == lastRead then return end
    lastRead = now
    BindAll()
end

function Actions.Add(action)
    all[#all + 1] = action
    Actions.ReadKeys()
end

function Actions.Start()
    hasStarted = true
    Actions.ReadKeys()
end

local function KeysFor(level, key)
    if level == "Quick" then return { GameKeys.Quick(), key } end
    if level == "Control" then return { "LEFT_CONTROL", key } end
    return level and { key } or {}
end

function Actions.KeysOf(action) return KeysFor(action.Level, action.IsOn) end

-- For a row with both kinds, it's the safe one.
function Actions.KeysOfRow(row)
    local mine
    for _, use in ipairs(uses) do
        if use.Row == row and #use.Actions > 0 and (not mine or mine.IsCareful) then mine = use end
    end
    if not mine then return nil, false end
    if mine.Key == GameKeys.UNBOUND then return { mine.Key }, false end
    return KeysFor(mine.Level, mine.Key), mine.Level == nil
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
    local isNew = action.Key == nil
    action.Key = key
    if isNew then Actions.Add(action) else Actions.ReadKeys() end
end

function Actions.Try(action)
    local fits = {}
    for _, place in ipairs(KeyUses.PlacesOf(action)) do fits[place] = { action } end
    local fitting, top, before = Fitting(fits)
    if fitting and IsSame(before, State.Stack()) then Run(action, top) end
end

function Actions.ReadGameKeys()
    local worked, problem = pcall(function()
        GameKeys.ReadQuick()
        KeyUses.ReadGameKeys()
        for _, action in ipairs(all) do
            if action.GameKey then action.Key = GameKeys.For(StaticFindObject(action.GameKey)) or action.Key end
        end
        Actions.ReadKeys()
        KeyUses.Block(uses)
    end)
    if not worked then print("[GemcowMatrix] Reading the game's keys didn't work: " .. tostring(problem) .. "\n") end
end

-- Keys can only be changed in the pause menu, or before a save is loaded.
local wasInSystem = false
State.Follow(function()
    local isInSystem = State.Is("System")
    if wasInSystem and not isInSystem then Actions.ReadGameKeys() end
    wasInSystem = isInSystem
end)
State.OnArrive(Actions.ReadGameKeys)

return Actions

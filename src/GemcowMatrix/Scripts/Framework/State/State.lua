--[[
    State
    What's happening right now. Features ask this instead of looking through the game each time.

    State.Is("Sitting")     if a state is on. Several can be on at once.
    State.IsIn("Workbench") if a place or menu is anywhere on the stack.
    State.Top()             the name of what's on top.
    State.Place()           the name of the place you're at, whatever's open over it.
    State.StackBefore()     the stack from just before anything that changed this moment.
    State.KindsOf(name)     what kind of window a name on the stack is: "Any New List", "Any Menu", or neither.
    State.Player()          the player's controller, or nil.
    State.Follow(callback)  runs it a frame after something changes, once for everything that changed together.
    State.OnArrive(callback) runs it when a save has loaded, and each time you've sat down at or left a station.

    The stack is where you are, then what's open, with whatever opened last on top. Such as World, Workbench, Toolbox.
    The rest of the functions are for Watch, which is the only file that changes anything here.
]]

local State = {}

local ALL_STATES = {
    "Loading", "System", "Paused", "Cutscene", "Dialogue", "Menu", "Sitting", "Standing", "Holding Tool",
    "Typing",
}

local places = {} -- where you are, from Places. The last one is the one you're at.
local open = {} -- what's open, in the order it opened. Each has a Key and an Entry from Menus.
local controller -- the player's
local checks = {} -- by state: for ones the game doesn't announce, a function that looks when it's asked for
local callbacks, arrivals = {}, {}
local isTelling, lastTold = false, nil

-- The game can act on a key before our code hears it. A change this many seconds ago or less is from the same press.
local SAME_PRESS = 0.05
local stackBefore, changedAt = {}, -math.huge

local function Contains(list, value)
    for _, each in ipairs(list) do
        if each == value then return true end
    end
    return false
end

local kinds = {} -- by name, for every menu that's been on the stack

-- A name that's read from the game can fail while a menu is on its way in or out.
local function NameOf(entry)
    local name = entry.Name
    if type(name) == "function" then
        local worked, answer = pcall(name, controller)
        name = worked and answer or "?"
    end
    if name and not kinds[name] then
        local special, list = entry.KindOf and entry.KindOf(name), {}
        if special then list[1] = special end
        if Contains(entry.TurnsOn, "Menu") then list[#list + 1] = "Any Menu" end
        kinds[name] = list
    end
    return name
end

function State.Is(name)
    local place = places[#places]
    if place and Contains(place.TurnsOn, name) then return true end
    for _, each in ipairs(open) do
        if Contains(each.Entry.TurnsOn, name) then return true end
    end
    return checks[name] ~= nil and checks[name](controller) == true
end

-- The names on the stack, bottom first.
function State.Stack()
    local names = {}
    for _, place in ipairs(places) do names[#names + 1] = place.Name end
    for _, each in ipairs(open) do names[#names + 1] = NameOf(each.Entry) end
    return names
end

function State.Top()
    local names = State.Stack()
    return names[#names]
end

function State.Place()
    local place = places[#places]
    return place and place.Name
end

function State.Player()
    return controller and controller:IsValid() and controller or nil
end

function State.StackBefore()
    return os.clock() - changedAt <= SAME_PRESS and stackBefore or State.Stack()
end

function State.KindsOf(name) return kinds[name] or {} end

function State.IsIn(name) return Contains(State.Stack(), name) end

-- Such as "World > Workbench > Toolbox | Menu, Sitting".
function State.Describe()
    local on = {}
    for _, name in ipairs(ALL_STATES) do
        if State.Is(name) then on[#on + 1] = name end
    end
    return table.concat(State.Stack(), " > ") .. " | " .. table.concat(on, ", ")
end

function State.Follow(callback) callbacks[#callbacks + 1] = callback end

function State.OnArrive(callback) arrivals[#arrivals + 1] = callback end

-- Waits a frame, since a menu doesn't know which one it is until just after it opens.
local function Tell()
    if isTelling then return end
    isTelling = true
    ExecuteInGameThreadAfterFrames(1, function()
        isTelling = false
        local now = State.Describe()
        if now == lastTold then return end
        lastTold = now
        for _, callback in ipairs(callbacks) do pcall(callback) end
    end)
end

-- Runs before each change.
local function Remember()
    stackBefore, changedAt = State.StackBefore(), os.clock()
end

-- For Watch -------------------------------------------------------------------

function State.CheckFor(name, check) checks[name] = check end

function State.SetPlaces(newPlaces)
    Remember()
    places = newPlaces
    Tell()
end

function State.Arrived()
    for _, callback in ipairs(arrivals) do pcall(callback) end
end

-- Key tells two of the same menu apart, so one that's still closing can't close a new one.
function State.Open(key, entry)
    for _, each in ipairs(open) do
        if each.Key == key then return end
    end
    Remember()
    open[#open + 1] = { Key = key, Entry = entry }
    Tell()
end

function State.Close(key)
    for i, each in ipairs(open) do
        if each.Key == key then
            Remember()
            table.remove(open, i)
            return Tell()
        end
    end
end

-- A save loaded or you went to the main menu, so nothing from before is still open.
function State.StartOver(newController)
    Remember()
    controller, open = newController, {}
    Tell()
end

return State

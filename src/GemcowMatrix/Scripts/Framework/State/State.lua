--[[
    State
    What's happening right now. Features ask this instead of looking through the game each time.

    State.Is("Sitting")     if a state is on. Several can be on at once.
    State.IsIn("Workbench") if a place or menu is anywhere on the stack.
    State.Top()             the name of what's on top.
    State.Player()          the player's controller, or nil.
    State.Follow(callback)  runs it a frame after something changes, once for everything that changed together.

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
local callbacks = {}
local isTelling, lastTold = false, nil

local function Contains(list, value)
    for _, each in ipairs(list) do
        if each == value then return true end
    end
    return false
end

-- A name that's read from the game can fail while a menu is on its way in or out.
local function NameOf(entry)
    if type(entry.Name) ~= "function" then return entry.Name end
    local worked, name = pcall(entry.Name, controller)
    return worked and name or "?"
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

function State.Player()
    return controller and controller:IsValid() and controller or nil
end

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

-- For Watch -------------------------------------------------------------------

function State.CheckFor(name, check) checks[name] = check end

function State.SetPlaces(newPlaces)
    places = newPlaces
    Tell()
end

-- Key tells two of the same menu apart, so one that's still closing can't close a new one.
function State.Open(key, entry)
    for _, each in ipairs(open) do
        if each.Key == key then return end
    end
    open[#open + 1] = { Key = key, Entry = entry }
    Tell()
end

function State.Close(key)
    for i, each in ipairs(open) do
        if each.Key == key then
            table.remove(open, i)
            return Tell()
        end
    end
end

-- A save loaded or you went to the main menu, so nothing from before is still open.
function State.StartOver(newController)
    controller, open = newController, {}
    Tell()
end

return State

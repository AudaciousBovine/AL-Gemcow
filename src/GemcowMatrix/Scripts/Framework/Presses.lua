--[[
    Presses
    Hears a key or mouse button, for things the engine can't tell a script about, such as Enter in a text box or a right
    click on a button. Keys are by their names in UE4SS, such as "RETURN". Each is only listened for once.

    - Presses.Of(key, held) gives back a function that says how often it's been pressed. Compare it with the last time
      you looked. Held is SHIFT, CONTROL or ALT, for one that only counts along with that. Leave it out for only the
      key.
    - Presses.Follow(key, run) runs something each time it's pressed.
    - Presses.Any(all) hears any of a list. Each is its keys in order, such as LEFT_SHIFT and X. heard:WasPressed() is
      whether one of them was pressed since it was last asked. heard.Shown is the first one it can hear, for a hint, or
      nil.
]]

local GameKeys = require("Framework.GameKeys")

local Presses = {}

local heard = {} -- by key, with what's held: its Count, and what it Runs

local function Listen(key, held)
    local name = key .. (held or "")
    if heard[name] then return heard[name] end
    local known = { Count = 0, Runs = {} }
    heard[name] = known
    local function Heard()
        ExecuteInGameThread(function()
            known.Count = known.Count + 1
            for _, run in ipairs(known.Runs) do run() end
        end)
    end
    if held then RegisterKeyBind(Key[key], { ModifierKey[held] }, Heard) else RegisterKeyBind(Key[key], Heard) end
    return known
end

function Presses.Of(key, held)
    local known = Listen(key, held)
    return function() return known.Count end
end

function Presses.Follow(key, run)
    local runs = Listen(key).Runs
    runs[#runs + 1] = run
end

local Heard = {}
Heard.__index = Heard

local function Sum(counts)
    local sum = 0
    for _, count in ipairs(counts) do sum = sum + count() end
    return sum
end

function Presses.Any(all)
    local counts, shown = {}, nil
    for _, keys in ipairs(all) do
        local key, held = keys[#keys], #keys > 1 and keys[1] or nil
        local modifier = held and GameKeys.Modifier(held)
        -- Quick Action can be set to any key, but only Shift, Ctrl and Alt can be held along with one here.
        if not held or modifier then
            counts[#counts + 1] = Presses.Of(key, modifier)
            shown = shown or keys
        end
    end
    return setmetatable({ Counts = counts, Shown = shown, Before = Sum(counts) }, Heard)
end

function Heard:WasPressed()
    local before = self.Before
    self.Before = Sum(self.Counts)
    return self.Before ~= before
end

return Presses

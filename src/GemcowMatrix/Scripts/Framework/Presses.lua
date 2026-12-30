--[[
    Presses
    Hears a key or mouse button, for things the engine can't tell a script about, such as Enter in a text box or a right
    click on a button. Keys are by their names in UE4SS, such as "RETURN". Each is only listened for once.

    - Presses.Of(key, held) gives back a function that says how often it's been pressed. Compare it with the last time
      you looked. Held is SHIFT, CONTROL or ALT, for one that only counts along with that. Leave it out for only the
      key.
    - Presses.Follow(key, run) runs something each time it's pressed.
]]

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

return Presses

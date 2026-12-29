--[[
    Presses
    Hears a key or mouse button, for things the engine can't tell a script about, such as Enter in a text box or a right
    click on a button. Keys are by their names in UE4SS, such as "RETURN". Each is only listened for once.

    - Presses.Of(key) gives back a function that says how often it's been pressed. Compare it with the last time you
      looked. Ask for it once, at the top of a file.
    - Presses.Follow(key, run) runs something each time it's pressed.
]]

local Presses = {}

local heard = {} -- by key: its Count, and what it Runs

local function Listen(key)
    if heard[key] then return heard[key] end
    local known = { Count = 0, Runs = {} }
    heard[key] = known
    RegisterKeyBind(Key[key], function()
        ExecuteInGameThread(function()
            known.Count = known.Count + 1
            for _, run in ipairs(known.Runs) do run() end
        end)
    end)
    return known
end

function Presses.Of(key)
    local known = Listen(key)
    return function() return known.Count end
end

function Presses.Follow(key, run)
    local runs = Listen(key).Runs
    runs[#runs + 1] = run
end

return Presses

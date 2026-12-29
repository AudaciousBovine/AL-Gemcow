--[[
    Presses
    Counts how often a key is pressed, for things the engine can't tell a script about, such as Enter in a text box.

    Presses.Of(key) is for one key, by its name in UE4SS, such as "RETURN". Gives back a function, and that gives back
    the count. Compare it with the last time you looked. Ask for it once, at the top of a file.
]]

local Presses = {}

local counts = {}

function Presses.Of(key)
    if not counts[key] then
        counts[key] = 0
        RegisterKeyBind(Key[key], function()
            ExecuteInGameThread(function() counts[key] = counts[key] + 1 end)
        end)
    end
    return function() return counts[key] end
end

return Presses

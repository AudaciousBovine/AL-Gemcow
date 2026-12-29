--[[
    Silence Key
    Makes the game ignore a key completely, whatever it's set to do.

    SilenceKey(key) takes the game's name for the key. It's safe to call again, and has to be each time a save loads.

    The game's lists of keys have priorities, and a key that's on one is kept from all the ones under it. So this makes
    a list that's above them all, where the key is for something that nothing listens to. That isn't saved anywhere, so
    the game is back to normal the next time it starts without this.
]]

local GameKeys = require("Framework.GameKeys")
local Pieces = require("Framework.Pieces")

local ABOVE_ALL = 1000 -- the game's own are 0 and 1

local lists = {} -- by the key

local function ListFor(key, input)
    local list = StaticConstructObject(StaticFindObject("/Script/EnhancedInput.InputMappingContext"), input)
    local nothing = StaticConstructObject(StaticFindObject("/Script/EnhancedInput.InputAction"), list)
    list:MapKey(nothing, { KeyName = FName(key) })
    return list
end

return function(key)
    local input = GameKeys.Input()
    if not input then error("the game's input wasn't found") end
    local list = lists[key]
    if list and Pieces.IsReal(list) and input:HasMappingContext(list, {}) then return end
    lists[key] = ListFor(key, input)
    input:AddMappingContext(lists[key], ABOVE_ALL, {})
end

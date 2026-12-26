--[[
    Key Uses
    What every key is used for, by us and by the game, in the order that they get it. Actions uses this to share keys.

    KeyUses.Find(actions) is the list of uses that SharedKeys takes, with the Row and Actions of each. IsOn is
    the key an action is set to, or nil if its feature is off.
    KeyUses.PlacesOf(action) is its places, as a list.
    KeyUses.ReadGameKeys() looks at what the game's own keys are set to. KeyUses.GameKeys() is those, as words.
    KeyUses.Block(uses) stops the game from doing its own thing too, when we use one of its keys with something held.
]]

local BlockWhileHeld = require("Framework.BlockWhileHeld")
local GameKeys = require("Framework.GameKeys")
local KeyGroups = require("Framework.KeyGroups")

local KeyUses = {}

local LAST = 1000 -- further down than any row on the page

local gameKeys = {} -- by the key's name in KeyGroups. The game's default is used until it's been read.

function KeyUses.PlacesOf(action) return type(action.In) == "table" and action.In or { action.In } end

local function KeyOf(theirs) return gameKeys[theirs.Name] or theirs.Default end

function KeyUses.ReadGameKeys()
    for _, theirs in ipairs(KeyGroups.Game) do
        local object = StaticFindObject(theirs.Path .. "." .. theirs.Path:match("[^/]+$"))
        gameKeys[theirs.Name] = GameKeys.For(object) or gameKeys[theirs.Name]
    end
end

function KeyUses.GameKeys()
    local keys = {}
    for _, theirs in ipairs(KeyGroups.Game) do keys[#keys + 1] = KeyOf(theirs) end
    return table.concat(keys, " ")
end

-- What each row uses its key for, in the order that they get it. A row can have two: its safe actions, and the ones
-- that use something up. Those come first, since they can't move to the key by itself.
function KeyUses.Find(actions)
    local found, byName = {}, {}
    for _, theirs in ipairs(KeyGroups.Game) do
        found[#found + 1] = {
            Key = KeyOf(theirs), Places = theirs.Places, Path = theirs.Path, IsGames = true,
            Actions = {}, Row = theirs.Name, Hands = theirs.Hands,
        }
    end
    for _, action in ipairs(actions) do
        local name = action.Row .. (action.Quick and " Quick" or "")
        local use = byName[name]
        if action.IsOn and not use then
            use = {
                Key = action.IsOn, Places = {}, Actions = {}, Row = action.Row, IsCareful = action.Quick == true,
                TakesAll = action.AnyHeld, IsGames = action.GameUsesIt, Hands = action.Hands,
            }
            byName[name], found[#found + 1] = use, use
        end
        if action.IsOn then
            use.Actions[#use.Actions + 1] = action
            for _, place in ipairs(KeyUses.PlacesOf(action)) do use.Places[#use.Places + 1] = place end
        end
    end
    for i, use in ipairs(found) do
        local place = math.min(KeyGroups.Place(use.Row), LAST)
        use.Order = (use.IsGames and 0 or LAST * 3) + place * 2 + (use.IsCareful and 0 or 1)
        use.Added = i
    end
    table.sort(found, function(one, other)
        if one.Order ~= other.Order then return one.Order < other.Order end
        return one.Added < other.Added
    end)
    return found
end

function KeyUses.Block(uses)
    for _, use in ipairs(uses) do
        for _, path in ipairs(use.Level and use.Level ~= "Plain" and use.Blocks or {}) do BlockWhileHeld(path) end
    end
end

return KeyUses

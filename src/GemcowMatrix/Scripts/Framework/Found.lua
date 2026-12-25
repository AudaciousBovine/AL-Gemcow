--[[
    Found
    Finds things in the game that stay put once a save has loaded, and remembers them, so each is only searched for
    once per save.
    - Found.First(class) is the only one of its kind, like the game's list of quests. It may not be real, if the game
      doesn't have one yet.
    - Found.Keep(name, find) is for anything harder to find. The search runs again only if what it found is gone.
]]

local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local Found = {}

local found, foundFor = {}, nil

function Found.Keep(name, find)
    local player = State.Player() -- there's a new one for each save
    local address = Pieces.IsReal(player) and player:GetAddress() or nil
    if address ~= foundFor then found, foundFor = {}, address end
    if not Pieces.IsReal(found[name]) then found[name] = find() end
    return found[name]
end

function Found.First(class) return Found.Keep(class, function() return FindFirstOf(class) end) end

return Found

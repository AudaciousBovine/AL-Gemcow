--[[
    Found
    Finds things in the game that stay put once a save has loaded, and remembers them, so each is only searched for
    once per save.
    - Found.First(class) is the only one of its kind, like the game's list of quests. It may not be real, if the game
      doesn't have one yet.
    - Found.Keep(name, find) is for anything harder to find. The search runs again only if what it found is gone.
]]

local ByName = require("Framework.ByName")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local Found = {}

-- Names are what the game calls each one. Its address can end up as something else's.
local names, foundFor = {}, nil

function Found.Keep(name, find)
    local player = State.Player() -- there's a new one for each save
    local who = Pieces.IsReal(player) and ByName.PathOf(player) .. player:GetAddress() or nil
    if who ~= foundFor then names, foundFor = {}, who end
    local before = ByName.Find(names[name])
    if before then return before end
    local found = find()
    names[name] = Pieces.IsReal(found) and ByName.PathOf(found) or nil
    return found
end

function Found.First(class) return Found.Keep(class, function() return FindFirstOf(class) end) end

return Found

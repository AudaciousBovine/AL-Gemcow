--[[
    Game Notice
    Says something in one of the game's own small notifications, until we have ours.

    GameNotice.Show(name, words) shows one. Name tells it apart from the others. If that one is still up, the game keeps
    its old words, so use another name for other words.
    GameNotice.Tell(attempt, tag) shows our own words for a tag. Attempt is the feature's own, so if it goes wrong,
    that's only logged.
]]

local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local GameNotice = {}

local PREFIX = "Gemcow" -- so it's never one of the game's own names
local NO_NUMBER, NO_FLICKER, NO_KEY = 0, false, nil

function GameNotice.Show(name, words)
    local player = State.Player()
    if not player then error("there's no player to tell", 0) end
    player:AddInform(FText(words), PREFIX .. name, NO_NUMBER, NO_FLICKER, NO_KEY)
end

function GameNotice.Tell(attempt, tag)
    attempt("Showing a notification", function() GameNotice.Show(tag, Text(tag)) end)
end

return GameNotice

--[[
    Game Notice
    Says something in one of the game's own small notifications, until we have ours.

    GameNotice.Show(name, words) shows one. Name tells it apart from the others. If that one is still up, the game keeps
    its old words, so use another name for other words.
]]

local State = require("Framework.State.State")

local GameNotice = {}

local PREFIX = "Gemcow" -- so it's never one of the game's own names
local NO_NUMBER, NO_FLICKER, NO_KEY = 0, false, nil

function GameNotice.Show(name, words)
    local player = State.Player()
    if not player then error("there's no player to tell", 0) end
    player:AddInform(FText(words), PREFIX .. name, NO_NUMBER, NO_FLICKER, NO_KEY)
end

return GameNotice

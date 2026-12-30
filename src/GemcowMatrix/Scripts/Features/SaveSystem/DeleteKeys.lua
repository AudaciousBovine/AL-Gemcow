--[[
    Delete Keys
    What deletes a save on Load Game. Right click is for the one you're pointing at. Delete, and the keys for discarding
    an ore, are for the one that's picked.

    DeleteKeys.ForPointed() and DeleteKeys.ForPicked() hear those, with the keys as they are right now. See Presses.Any
    for what they can do.
]]

local Actions = require("Framework.Actions")
local Presses = require("Framework.Presses")

local DeleteKeys = {}

local POINTED, ALWAYS, ROW = { "RIGHT_MOUSE_BUTTON" }, { "DEL" }, "DiscardOre"

function DeleteKeys.ForPointed() return Presses.Any({ POINTED }) end

function DeleteKeys.ForPicked()
    local all = Actions.AllKeysOfRow(ROW)
    all[#all + 1] = ALWAYS
    return Presses.Any(all)
end

return DeleteKeys

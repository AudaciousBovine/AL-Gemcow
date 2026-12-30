--[[
    Delete Keys
    What deletes a save on Load Game. Right click is for the one you're pointing at. Delete, and the keys for discarding
    an ore, are for the one that's picked.

    - DeleteKeys.ForPointed() and DeleteKeys.ForPicked() hear those, with the keys as they are right now.
      keys:WasPressed() is whether one of them was pressed since it was last asked.
    - keys.Shown is what to show in a hint for them, by their names in UE4SS.
]]

local Actions = require("Framework.Actions")
local GameKeys = require("Framework.GameKeys")
local Presses = require("Framework.Presses")

local DeleteKeys = {}
DeleteKeys.__index = DeleteKeys

local POINTED, ALWAYS, ROW = { "RIGHT_MOUSE_BUTTON" }, { "DEL" }, "DiscardOre"

local function Sum(counts)
    local sum = 0
    for _, count in ipairs(counts) do sum = sum + count() end
    return sum
end

-- All is a list of what to press, each in order, such as Left Shift and X.
local function Hear(all)
    local counts, shown = {}, nil
    for _, keys in ipairs(all) do
        local key, held = keys[#keys], #keys > 1 and keys[1] or nil
        local modifier = held and GameKeys.Modifier(held)
        -- Quick Action can be set to any key, but only Shift, Ctrl and Alt can be held along with one here.
        if not held or modifier then
            counts[#counts + 1] = Presses.Of(key, modifier)
            shown = shown or keys
        end
    end
    return setmetatable({ Counts = counts, Shown = shown, Before = Sum(counts) }, DeleteKeys)
end

function DeleteKeys.ForPointed() return Hear({ POINTED }) end

function DeleteKeys.ForPicked()
    local all = Actions.AllKeysOfRow(ROW)
    all[#all + 1] = ALWAYS
    return Hear(all)
end

function DeleteKeys:WasPressed()
    local before = self.Before
    self.Before = Sum(self.Counts)
    return self.Before ~= before
end

return DeleteKeys

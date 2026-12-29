--[[
    Current Save
    CurrentSave() is what's in the save that's being played, or nil. Changing something in it changes the save, once the
    game saves again.
]]

local Found = require("Framework.Found")
local IsReal = require("Framework.Pieces").IsReal

return function()
    local keeper = Found.First("GCMCSaveSafetySubsystem")
    local save = IsReal(keeper) and keeper.LiveCustomSave
    return save and IsReal(save) and save or nil
end

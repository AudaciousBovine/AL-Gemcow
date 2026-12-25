--[[
    StaySeated
    Each bench has a list of reasons you can't get up from it, which the game uses for the Toolbox. This puts a reason
    of ours on it, so Get Up doesn't stand you up while it still has something to close.

    StaySeated.New(name) makes one reason. It must never be left behind, so whoever adds it has to drop it.
    - Keep(bench) puts it on that bench's list, and gives back whether it's on there.
    - Drop() takes it off.
    - IsOn() is whether it's on one now.
]]

local IsReal = require("Framework.Pieces").IsReal

local StaySeated = {}

local MOD = "GemcowMatrix_"

function StaySeated.New(name)
    local flag = MOD .. name
    local list -- the one it's on, or nil

    local reason = {}

    function reason.IsOn() return list ~= nil end

    function reason.Drop()
        local old = list
        list = nil
        if old and IsReal(old) then old:RemoveFlag(flag) end
    end

    function reason.Keep(bench)
        local wanted = bench.Flags_ForbidLeave
        if not IsReal(wanted) then return false end
        if list and IsReal(list) and list:GetAddress() == wanted:GetAddress() then return true end
        reason.Drop()
        list = wanted
        list:AddFlag(flag)
        return true
    end

    return reason
end

return StaySeated

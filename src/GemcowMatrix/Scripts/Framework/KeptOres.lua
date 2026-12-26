--[[
    Kept Ores
    Whether an ore is being kept for something, such as one that's reserved for a commission. A feature that keeps ores
    adds its own check, so the others can ask without knowing about it.

    KeptOres.AddCheck(check) adds a function that gets an ore and gives back whether it's kept.
    KeptOres.IsKept(ore) asks all of them.
]]

local KeptOres = {}

local checks = {}

function KeptOres.AddCheck(check) checks[#checks + 1] = check end

function KeptOres.IsKept(ore)
    for _, check in ipairs(checks) do
        if check(ore) then return true end
    end
    return false
end

return KeptOres

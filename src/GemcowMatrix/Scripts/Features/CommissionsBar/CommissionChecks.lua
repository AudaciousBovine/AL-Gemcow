--[[
    Commission Checks
    Works out which of a commission's conditions an ore meets, for the Commissions Bar.

    The game only does this for gems, or gives one yes or no for a whole ore. So this reads the
    ore's own numbers and compares them. Anything you haven't identified yet comes back as Unknown,
    so the bar never gives it away.
]]

local CommissionChecks = { Yes = "Yes", No = "No", Unknown = "Unknown" }

local MINERAL_TABLE = "/Game/AGCMC/OreAndGem/DT_MineralMaterial.DT_MineralMaterial"
local IDENTIFYING = "/Script/Voxel.Default__VoxelGCMC"
local GAME_CHECKS = "/Script/GCMC.Default__RequestConditionLibrary"

-- The game's numbers for the types of mineral, and what it calls each one's material.
local TYPE_MATERIALS = {
    [0] = "Material_Rock",
    [1] = "Material_Organic",
    [2] = "Material_BaseMetal",
    [3] = "Material_NobleMetal",
    [4] = "Material_Crystal",
    [5] = "Material_NobleCrystal",
    [6] = "Material_JadeLike",
    [7] = "Material_Corundum",
    [8] = "Material_Diamond",
}

local function IsReal(object)
    return object ~= nil and object:IsValid()
end

-- The game hands these answers back through a table.
local function Ask(ore, functionName, answerName)
    local answer = {}
    ore[functionName](ore, answer)
    return answer[answerName]
end

-- Whether you've identified this mineral in the ore yet, going by the list the game's own ore info
-- uses. The ore also has a list called MineralIdentifications, but that includes ones it still hides.
local function IsIdentified(ore, name)
    local list = StaticFindObject(IDENTIFYING):GetIdentifiedMineralIdentificationInfos(ore["Output Data"], false)
    local found = false
    local function Look(_, entry)
        local ok, info = pcall(function() return entry:get() end)
        if not ok then info = entry end
        if info.MineralName:ToString() == name then found = true end
    end
    if type(list) == "table" then
        for i, entry in pairs(list) do Look(i, entry) end
    else
        list:ForEach(Look)
    end
    return found
end

-- Everything a commission can ask about, read once.
function CommissionChecks.Read(ore)
    local name = {}
    ore:GetMajorMineral(name, {}, {})
    local mineral = name.MineralName:ToString()
    local row = StaticFindObject(MINERAL_TABLE):FindRow(mineral)
    if not row then error("the mineral " .. mineral .. " wasn't found") end

    return {
        Ore = ore,
        Mineral = mineral,
        MineralName = name.MineralName,
        Row = row,
        Identified = IsIdentified(ore, mineral),
        Weight = Ask(ore, "GetNetWeight", "Value"),
        Damage = Ask(ore, "GetDamagedRatio", "Value"),
        Purity = ore:GetPurity(),
        Quality = Ask(ore, "GetMajorMaterialDominantMineralQuality", "MineralQuality"),
        Corruption = ore.FacetTarget_CorruptedRatio,
        Activated = ore:GetMajorAnomalyVariantRatio(),
    }
end

local function GameChecks()
    return StaticFindObject(GAME_CHECKS)
end

local function HeavyEnough(facts, wanted) return facts.Weight >= wanted.FloatValue end
local function GoodEnough(facts, wanted) return facts.Quality >= wanted.QualityValue end

-- By the game's number for each condition. Hidden ones depend on what the mineral is, so they
-- stay Unknown until it's identified.
local CHECKS = {
    [1] = { Hidden = true, Check = function(facts, wanted) -- this mineral
        return facts.Mineral == wanted.NameValue:ToString()
    end },
    [2] = { Check = HeavyEnough },
    [3] = { Check = function(facts, wanted) return facts.Damage <= wanted.FloatValue end },
    [4] = { Hidden = true, Check = function(facts, wanted) return facts.Purity >= wanted.FloatValue end },
    [5] = { Hidden = true, Check = GoodEnough },
    [20] = { Hidden = true, Check = function(facts, wanted) -- any of these minerals
        return GameChecks():MatchesMineralNames(wanted, facts.MineralName)
    end },
    [21] = { Check = HeavyEnough },
    [22] = { Hidden = true, Check = GoodEnough },
    [23] = { Hidden = true, Check = function(facts, wanted)
        return GameChecks():MatchesRequestColor(wanted, facts.Row.Color)
    end },
    [24] = { Hidden = true, Check = function(facts, wanted) return facts.Row.GemRank >= wanted.IntValue end },
    [27] = { Hidden = true, Check = function(facts, wanted) -- this type of mineral, like Crystal
        local material = facts.Row.OreAsMaterial
        return IsReal(material) and material:GetFName():ToString() == TYPE_MATERIALS[wanted.MineralType]
    end },
    [29] = { Check = function(facts, wanted)
        return GameChecks():MatchesOreCorruptionCondition(wanted, facts.Corruption)
    end },
    [31] = { Hidden = true, Check = function(facts) -- quickened
        return GameChecks():IsMajorMineralActivated(facts.Activated)
    end },
}

-- Yes, No or Unknown for one condition. Nothing for the rare ones it can't check, like a relic inside.
function CommissionChecks.Check(facts, wanted)
    local check = CHECKS[wanted.ConditionType]
    if not check then return nil end
    if check.Hidden and not facts.Identified then return CommissionChecks.Unknown end
    return check.Check(facts, wanted) and CommissionChecks.Yes or CommissionChecks.No
end

return CommissionChecks

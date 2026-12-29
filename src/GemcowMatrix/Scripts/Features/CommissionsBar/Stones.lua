--[[
    Stones
    The gems and ores you have, and the one you're looking at right now, for the Commissions Bar.
]]

local ByName = require("Framework.ByName")
local Found = require("Framework.Found")
local Pieces = require("Framework.Pieces")
local CommissionChecks = require("Features.CommissionsBar.CommissionChecks")
local State = require("Framework.State.State")

local Stones = {}

Stones.ORE_BOX = "BP_OreStorage_C"

local GAME_LIBRARY = "/Game/AGCMC/Misc/FunctionLibraryGCMC.Default__FunctionLibraryGCMC_C"
local MINERAL_TABLE = "/Game/AGCMC/OreAndGem/DT_MineralMaterial"
local FACETED_GEMS = 3 -- the game's number for this kind of item

-- The game's own names in an item. The long endings belong to the game and could change with an update.
local ITEM_ID = "GUID_44_CF0465C64EEA089B43C7A499DA43F817"
local ITEM_LIST = "ItemDatas_3_28F8F1D544E3D5116DBFFAA42FE6A953"
local ITEM_DETAILS = "Details_16_08FF735E42DE547762A391ADC75E158A"

-- The game's IDs are four numbers, so this makes them one piece of text.
function Stones.IdText(id)
    return table.concat({ id.A, id.B, id.C, id.D }, ",")
end

function Stones.IdOf(item) return Stones.IdText(item[ITEM_ID]) end

-- A cut's shape and a gem's weight are kept as text, in a list of names and values.
function Stones.ReadDetail(details, name)
    local found
    details:ForEach(function(key, value)
        if key:get():ToString() == name then found = value:get():ToString() end
    end)
    return found
end

-- What you have ----------------------------------------------------------------

local function OwnsGem(gemId)
    local found = false
    Found.First("BP_CharacterSubsystem_C").Items:ForEach(function(kind, list)
        if kind:get() ~= FACETED_GEMS then return end
        list:get()[ITEM_LIST]:ForEach(function(_, item)
            if Stones.IdOf(item:get()) == gemId then found = true end
        end)
    end)
    return found
end

local function OwnsOre(oreId)
    for _, ore in ipairs(FindAllOf("BP_VoxelWorldCtl_C") or {}) do
        local isYours = Pieces.IsReal(ore) and not ore.AsGood -- AsGood is for sale
        if isYours and Stones.IdText(ore.Guid) == oreId then return true end
    end
    return false
end

function Stones.Owns(id) return OwnsGem(id) or OwnsOre(id) end

-- The one you're looking at ----------------------------------------------------

-- Each mineral has a number in the game's table. A gem keeps a copy of its row, and the row's name.
local function MineralNumber(shape)
    local number = shape.MineralMaterial.MaterialIndex
    if number > 0 then return number end
    local row = Pieces.Load(MINERAL_TABLE):FindRow(shape.MineralRowName:ToString())
    return row and row.MaterialIndex or 0
end

-- The gem picked in the Gem Case, or nil.
function Stones.PickedGem(gemCase)
    local page = Pieces.IsReal(gemCase) and gemCase.Page_Inventory
    if not (page and Pieces.IsReal(page)) then return nil end
    local item = page.CurrentItemData
    local id = Stones.IdOf(item)

    -- What it's made of and how it's cut are saved with its shape.
    local store = Found.First("BP_FacetStoneSaveActor_C")
    if not Pieces.IsReal(store) then return nil end
    local shape
    store.GemMeshDatas:ForEach(function(key, value)
        if Stones.IdText(key:get()) == id then shape = value:get() end
    end)
    local weight = tonumber((Stones.ReadDetail(item[ITEM_DETAILS], "NetWeight") or ""):match("[%d.]+"))
    if not (shape and weight and Pieces.IsReal(shape.DA_Item)) then return nil end

    local tier = {}
    StaticFindObject(GAME_LIBRARY):GetTierFromItemData(item, page, tier, {})
    return {
        Name = id,
        Item = item,
        Mineral = MineralNumber(shape),
        Weight = weight,
        Quality = tier.Rarity,
        Cut = shape.DA_Item,
    }
end

-- The stone on the wheel and the cut that's picked, or nil if there isn't one ready.
function Stones.OnWheel()
    local bench = Found.First("BP_FacetingTable_C")
    local options = Pieces.IsReal(bench) and bench.WBP_Facet_SelectMethod
    if not (options and Pieces.IsReal(options)) then return nil end
    local cut = options.ReferenceFacet
    if not Pieces.IsReal(cut) or options.ReferenceMineralIndex < 0 or options.ReferenceWeight <= 0 then return nil end

    return {
        Mineral = options.ReferenceMineralIndex,
        Weight = options.ReferenceWeight,
        Quality = options.ReferenceQuality,
        Cut = cut,
        Name = table.concat({
            options.ReferenceMineralIndex, options.ReferenceWeight, options.ReferenceQuality, cut:GetFullName(),
        }, " "),
    }
end

-- The ore you've picked, or the one you're pointing at, or nil.
function Stones.InOreBox(pointedOre)
    local controller = State.Player()
    local box = Pieces.IsReal(controller) and controller.Pawn
    if not (box and Pieces.IsReal(box)) or ByName.ClassOf(box) ~= Stones.ORE_BOX then return nil end
    local ore = box.VoxelWorldCtlCLicked
    if not Pieces.IsReal(ore) then ore = pointedOre end
    if not Pieces.IsReal(ore) then return nil end
    local facts = CommissionChecks.Read(ore)
    return { Name = ("ore %s %s"):format(ore:GetAddress(), facts.Identified), Ore = facts }
end

return Stones

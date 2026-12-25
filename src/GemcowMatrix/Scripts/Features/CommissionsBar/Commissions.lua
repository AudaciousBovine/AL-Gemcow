--[[
    Commissions
    What the game knows about the commissions you've accepted, for the Commissions Bar: which ones there
    are, and the name, pictures and colours for each.
]]

local Found = require("Framework.Found")
local Pieces = require("Framework.Pieces")
local Text = require("Framework.Localization").Text

local Commissions = {}

Commissions.CARD_CLASS = "/Game/AGCMC/Narrative/Request/WBP_QuestDetail.WBP_QuestDetail_C"
Commissions.GAME_ROW_CLASS = "/Game/AGCMC/Quest/WBP_QuestUnit.WBP_QuestUnit_C" -- a row in the game's own list
Commissions.CARD_VIEW = 4 -- the game's number for how the card looks on the Deeds page
Commissions.ORE, Commissions.GEM = 0, 1 -- the game's numbers for ones that want an ore or a cut gem
local DAILY = 1 -- the game's number for a normal commission; story ones have another

local WHITE = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 }
local YELLOW = { R = 1.0, G = 0.6, B = 0.05, A = 1.0 }
local RED = { R = 1.0, G = 0.05, B = 0.15, A = 1.0 }
Commissions.GREEN = { R = 0.036, G = 0.26, B = 0.108, A = 1.0 } -- the game's green, if a row doesn't have a colour

-- What each type of commission is called, by the game's number for it.
local TYPE_NAMES = {
    [0] = "Commissions.Ore",
    [1] = "Commissions.Gem",
    [2] = "Commissions.Jewellery",
    [3] = "Commissions.Relic",
}

-- The game's numbers for the conditions that say which mineral a commission wants.
local MINERAL_CONDITIONS = {
    [1] = true,  -- this mineral, for ore
    [10] = true, -- this mineral, for gems
    [17] = true, -- this mineral, for the main stone in jewellery
    [20] = true, -- any of these minerals
    [27] = true, -- this type of mineral, like Crystal
}

-- What's been read about each commission so far. None of it changes, and the only way to read it is to make
-- the game's own row and card, which is slow.
local minerals, looks = {}, {}

-- Every commission has its own ID. Story quests don't, so they're left out.
function Commissions.IdOf(quest)
    local id = quest.CustomerRequest.RequestGUID
    if id.A == 0 and id.B == 0 and id.C == 0 and id.D == 0 then return nil end
    return id.A .. "," .. id.B .. "," .. id.C .. "," .. id.D
end

-- Every one you have, and how many of them count toward the most you can hold.
function Commissions.All()
    local list, held = {}, 0
    Found.First("BP_QuestSubsystem_C").Quests:ForEach(function(_, entry)
        local quest = entry:get()
        local id = Commissions.IdOf(quest)
        if not id then return end
        table.insert(list, { Id = id, Quest = quest })
        if quest.CustomerRequest.Origin == DAILY then held = held + 1 end
    end)
    return list, held
end

function Commissions.MostHeld()
    return math.floor(Found.First("BP_CharacterSubsystem_C"):GetCurrentAttributeValue(FName("MaxRequest")) + 0.5)
end

function Commissions.TimeColour(quest)
    local request = quest.CustomerRequest
    if request.DeadlineDay < 0 then return WHITE end
    local daysLeft = request.DeadlineDay - Found.First("BP_TimeSubsystem_C"):GetCurrentTotalDays()
    return daysLeft <= 0 and RED or daysLeft == 1 and YELLOW or WHITE
end

-- Reads which minerals it wants from the game's own card, which lists the conditions in order.
local function ReadMineral(controller, quest)
    local place
    quest.CustomerRequest.Conditions:ForEach(function(i, condition)
        if MINERAL_CONDITIONS[condition:get().ConditionType] then
            place = i - 1 -- the card counts from 0
            return true
        end
    end)
    if not place then return "" end
    local card = Pieces.Make(Commissions.CARD_CLASS, controller) -- only for reading, never shown
    card:Update(quest, Commissions.CARD_VIEW)
    local line = card.VerticalBox_Conditions:GetChildAt(place)
    return Pieces.IsReal(line) and line.Num:ToString():gsub("、", Text("Commissions.Between")) or ""
end

function Commissions.MineralWanted(controller, quest)
    local id = Commissions.IdOf(quest)
    if not id then return ReadMineral(controller, quest) end
    minerals[id] = minerals[id] or ReadMineral(controller, quest)
    return minerals[id]
end

-- The game's names are long, like "Malachite Ore Commission", so this makes "Ore: Malachite" instead.
-- A story commission that doesn't ask for a mineral keeps the game's name, since that's what tells
-- it apart.
local function ShortName(controller, quest, name)
    local request = quest.CustomerRequest
    local kind = TYPE_NAMES[request.RequestType]
    local mineral = Commissions.MineralWanted(controller, quest)
    if not kind or mineral == "" and request.Origin ~= DAILY then return name end
    if mineral == "" then return Text(kind) end
    return Text("Commissions.Row", { type = Text(kind), mineral = mineral })
end

-- The game's own row already works out the name, the picture for the type and the colour. So fill
-- one in, read those from it, and never show it.
local function ReadLook(controller, quest)
    local row = Pieces.Make(Commissions.GAME_ROW_CLASS, controller)
    row:Init(quest)
    local name = ShortName(controller, quest, row.Text_Name.Text:ToString())
    local colour = row.RequestTypeGlow.ColorAndOpacity
    if colour.R > 0.9 and colour.G > 0.9 and colour.B > 0.9 then colour = Commissions.GREEN end
    return {
        Name = name,
        Icon = row.Image_Icon.Brush.ResourceObject:GetFullName():match("^%S+%s+(.+)%.[^.]+$"),
        Colour = { R = colour.R, G = colour.G, B = colour.B, A = colour.A }, -- a copy, since the row goes away
    }
end

function Commissions.Describe(controller, quest)
    local id = Commissions.IdOf(quest)
    local look = looks[id] or ReadLook(controller, quest)
    looks[id] = look
    return look.Name, look.Icon, look.Colour
end

return Commissions

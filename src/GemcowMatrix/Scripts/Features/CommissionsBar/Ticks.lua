--[[
    Ticks
    Whether a gem or ore fits a commission, and the ticks and crosses that show it, for the Commissions
    Bar. The game adds the ones for gems to its own card. The ones for ores are ours.
]]

local ByName = require("Framework.ByName")
local Found = require("Framework.Found")
local Pieces = require("Framework.Pieces")
local CommissionChecks = require("Features.CommissionsBar.CommissionChecks")
local Commissions = require("Features.CommissionsBar.Commissions")
local Stones = require("Features.CommissionsBar.Stones")

local Ticks = {}

Ticks.PICTURE = "/Game/AGCMC/UIMisc/Texture/T_Mark_Tick"
local CROSS = "/Game/AGCMC/UIMisc/Texture/T_Mark_Cross"
local TICK_GREEN = { R = 0.25, G = 0.9, B = 0.32, A = 1.0 } -- these two are the game's own
local CROSS_RED = { R = 0.95, G = 0.32, B = 0.28, A = 1.0 }
local MARK_SPACE, CONDITION_MARK_SIZE = 50, 32 -- at the end of each condition, like the game's

Ticks.Log = function() end -- writes to the log, set when the bar starts

local lastFits = {} -- by commission: the last gem on the wheel it was checked for, and the answer

local onOres = {} -- the ones for ores that are on the bar, so they can change by themselves

-- Gems -------------------------------------------------------------------------

-- The game's commission card adds the ticks itself while Compare Commissions is open, using what's
-- in its preview. So say it's open just while the card is being filled in. Gives back whether it added them.
function Ticks.FillCard(card, quest, preview)
    local quests = Found.First("BP_QuestSubsystem_C")
    local wantsGem = quest.CustomerRequest.RequestType == Commissions.GEM
    if not preview or preview.Ore or not wantsGem or quests.bProductionReference then
        card:Update(quest, Commissions.CARD_VIEW)
        return wantsGem and quests.bProductionReference
    end
    local wanted = quests.ProductionPreview
    wanted.Type = Commissions.GEM
    wanted.MineralIndex = preview.Mineral
    wanted.NetWeight = preview.Weight
    wanted.Quality = preview.Quality
    wanted.Facet = preview.Cut
    wanted.FacetTier = preview.Cut.Tier
    wanted.FacetShape = Stones.ReadDetail(preview.Cut.DefaultDetails, "FacetShape") or ""

    quests.bProductionReference = true
    local ok, problem = pcall(function() card:Update(quest, Commissions.CARD_VIEW) end)
    quests.bProductionReference = false
    if not ok then error(problem) end
    return true
end

local PANELS = { HorizontalBox = true, VerticalBox = true, Overlay = true, SizeBox = true }

-- Counts the ticks inside a piece of the card.
local function CountTicks(piece, tick)
    local kind = ByName.ClassOf(piece)
    if kind == "Image" then
        local picture = piece.Brush.ResourceObject
        return Pieces.IsReal(picture) and picture:GetAddress() == tick:GetAddress() and 1 or 0
    end
    local count = 0
    if PANELS[kind] then
        for i = 0, piece:GetChildrenCount() - 1 do count = count + CountTicks(piece:GetChildAt(i), tick) end
    end
    return count
end

-- True if the stone or gem meets every condition.
function Ticks.GemFits(controller, quest, preview)
    if not preview or preview.Ore or quest.CustomerRequest.RequestType ~= Commissions.GEM then return false end
    if preview.Item then -- it's finished, so the game can say
        local answer = {}
        Found.First("BP_QuestSubsystem_C"):MatchItemAgainstRequest(preview.Item, quest.CustomerRequest, answer)
        return answer.Matched == true
    end
    local id = Commissions.IdOf(quest)
    local last = lastFits[id]
    if last and last.For == preview.Name then return last.Fits end -- checking makes a whole card, which is slow

    local conditions = 0
    quest.CustomerRequest.Conditions:ForEach(function() conditions = conditions + 1 end)
    local card = Pieces.Make(Commissions.CARD_CLASS, controller) -- only for reading, never shown
    Ticks.FillCard(card, quest, preview)
    local fits = conditions > 0
        and CountTicks(card.VerticalBox_Conditions, Pieces.Load(Ticks.PICTURE)) >= conditions
    lastFits[id] = { For = preview.Name, Fits = fits }
    return fits
end

-- Ores -------------------------------------------------------------------------

-- Makes room for a tick or cross at the end of each condition, the same way the game does for gems. They start out
-- invisible. Gives back the marks, in the same order as the conditions.
function Ticks.AddRoom(owner, card)
    local list = card.VerticalBox_Conditions
    local rows, marks = {}, {}
    for i = 1, list:GetChildrenCount() do rows[i] = list:GetChildAt(i - 1) end
    list:ClearChildren()
    for i, row in ipairs(rows) do
        local line = Pieces.Plain("HorizontalBox", owner)
        list:AddChildToVerticalBox(line)
        Pieces.NextInLine(line, row, 0):SetSize({ Value = 1.0, SizeRule = 1 }) -- the rest of the line
        local mark = Pieces.Picture(owner, Ticks.PICTURE, TICK_GREEN)
        mark:SetDesiredSizeOverride({ X = CONDITION_MARK_SIZE, Y = CONDITION_MARK_SIZE })
        mark:SetRenderOpacity(0)
        local space = Pieces.InBox(owner, mark, MARK_SPACE)
        mark.Slot:SetHorizontalAlignment(Pieces.MIDDLE)
        mark.Slot:SetVerticalAlignment(Pieces.MIDDLE)
        Pieces.NextInLine(line, space, 0)
        marks[i] = mark
    end
    return marks
end

function Ticks.AddForOre(owner, card, quest)
    for i, mark in ipairs(Ticks.AddRoom(owner, card)) do
        table.insert(onOres, { Id = Commissions.IdOf(quest), Condition = i, Mark = mark })
    end
end

-- One tick for the whole ore, on the commission's row.
function Ticks.AddOnRow(id, tick) table.insert(onOres, { Id = id, RowTick = tick }) end

function Ticks.Clear() onOres = {} end

-- The game's own answer for the whole ore. Not given until everything about it is identified.
function Ticks.OreFits(quest, facts)
    local unknown, unmarked, crossed = false, false, false
    quest.CustomerRequest.Conditions:ForEach(function(_, condition)
        local mark = CommissionChecks.Check(facts, condition:get())
        unknown = unknown or mark == CommissionChecks.Unknown
        unmarked = unmarked or mark == nil
        crossed = crossed or mark == CommissionChecks.No
    end)
    if unknown then return false end
    local answer = {}
    Found.First("BP_QuestSubsystem_C"):MatchOreAgainstRequest(facts.Ore, quest.CustomerRequest, answer)
    local fits = answer.Matched == true
    if fits == crossed and not (unmarked and not fits) then
        Ticks.Log(("The game says this %s %s a commission, but the ticks say otherwise.")
            :format(facts.Mineral, fits and "fits" or "doesn't fit"))
    end
    return fits
end

-- Shows how the ore does, or hides every mark if there isn't one. This only changes the marks, so the
-- bar doesn't have to be made again each time you point at something.
function Ticks.ShowForOre(facts)
    local quests = {}
    for _, commission in ipairs((Commissions.All())) do quests[commission.Id] = commission.Quest end
    for _, line in ipairs(onOres) do
        local quest = facts and quests[line.Id]
        if line.RowTick then
            line.RowTick:SetVisibility(quest and Ticks.OreFits(quest, facts) and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
        else
            local answer
            if quest then
                quest.CustomerRequest.Conditions:ForEach(function(i, condition)
                    if i == line.Condition then answer = CommissionChecks.Check(facts, condition:get()) end
                end)
            end
            if answer then
                local fits = answer == CommissionChecks.Yes
                line.Mark:SetBrushFromTexture(Pieces.Load(fits and Ticks.PICTURE or CROSS), false)
                line.Mark:SetColorAndOpacity(fits and TICK_GREEN or CROSS_RED)
            end
            line.Mark:SetRenderOpacity(answer and 1 or 0)
        end
    end
end

return Ticks

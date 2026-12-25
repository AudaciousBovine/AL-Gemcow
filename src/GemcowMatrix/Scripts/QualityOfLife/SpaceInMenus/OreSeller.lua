--[[
    OreSeller
    At Reception with an ore seller, inspects the ore you're pointing at, or puts back the one you're inspecting.
    With Shift, buys it.
]]

local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")
local Wait = require("QualityOfLife.SpaceInMenus.Wait")

local IsReal = Pieces.IsReal
local ORE_CLASS = "BP_VoxelWorldCtl_C"
local INSPECTED_CARD = 6 -- the game's number for the card of an ore you're inspecting
local USING_TOOL = 4 -- and for what your hands are doing

-- The ore under the mouse. What the game finds can be a part of it, so this looks at what it's attached to.
local function OrePointedAt(desk)
    local thing = desk.TraceTarget
    for _ = 1, 3 do
        if not (thing and IsReal(thing)) then return nil end
        if thing:GetClass():GetFName():ToString() == ORE_CLASS then return thing end
        thing = thing:GetAttachParentActor()
    end
    return nil
end

return function(context, isCareful)
    local desk = State.Player().Pawn
    local hands, inspected = desk.ToolHandling, desk.InspectedOre
    local isInspecting = IsReal(inspected)
    local ore = isInspecting and inspected or OrePointedAt(desk)

    local function Card()
        if OreCard.IsOpen(hands.OreInfoCard) then return hands.OreInfoCard end
        return OreCard.IsOpen(desk.WBP_InfoClickOre) and desk.WBP_InfoClickOre or nil
    end
    local function IsFor(card, wanted)
        local shown = card and card["Voxel World Ctl"]
        return shown and IsReal(shown) and IsReal(wanted) and shown:GetAddress() == wanted:GetAddress()
    end

    local picked = Card()
    if not ore and picked and picked.EnabledInteraction then ore = picked["Voxel World Ctl"] end
    if not (ore and IsReal(ore)) or not (isInspecting or ore.AsGood) then return end
    if isCareful and not ore.AsGood then return end

    local button = isCareful and "Button_Buy" or isInspecting and "Button_PlaceBack" or "Button_StartInspect"
    local what = isCareful and "Buying the ore" or isInspecting and "Putting the ore back" or "Inspecting the ore"
    local isNew = not (IsFor(picked, ore) and picked.EnabledInteraction)
    local step = isNew and (isInspecting and "open" or "press") or "wait"
    Wait.For(context, what, function()
        -- With Shift held, the game's own click can buy it right away.
        if isCareful and not (IsReal(ore) and ore.AsGood) then
            context.Log("Bought the ore.")
            return true
        end
        if step == "open" then
            if hands:GetState() == USING_TOOL then return false end
            hands:ShowOreInfoCard(ore, INSPECTED_CARD)
            step = "wait"
        elseif step == "press" then
            desk:OnLMBPressed_Event()
            step = "click"
            return false
        elseif step == "click" then
            desk:OnLMBReleased_Event()
            desk:OnLMBClicked_Event()
            step = "wait"
            return false
        end
        local card = Card()
        if not IsFor(card, ore) then return false end
        if isNew then OreCard.Hide(card) end
        if not card.EnabledInteraction or not PressOnce(card[button]) then return false end
        context.Log(what .. ".")
        return true
    end, function()
        if isNew and Card() then hands:CloseOreInfoCard() end
    end)
end

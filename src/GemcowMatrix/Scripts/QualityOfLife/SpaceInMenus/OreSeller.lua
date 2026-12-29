--[[
    OreSeller
    At Reception with an ore seller, inspects the ore you're pointing at. While you're inspecting one, pointing at
    another switches to it, the same as clicking it. Pointing at the same one or at nothing puts it back.
    With Quick Action, does the same as the game's own Quick Action and click, which buys the ore you're pointing at.
    If you're not pointing at one, it buys the one you've clicked.

    - OreSeller.Use(context, isCareful) does it. isCareful is whether Quick Action was held.
    - OreSeller.Button(isCareful) is the button it would press, if an ore has been clicked.

    Putting it back runs the desk's own step, the same one the button runs. Don't open the ore's card to press its
    button. The game loses track of the card it already had up, and that one never closes.
]]

local ByName = require("Framework.ByName")
local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")
local Wait = require("QualityOfLife.SpaceInMenus.Wait")

local OreSeller = {}

local IsReal = Pieces.IsReal
local ORE_CLASS = "BP_VoxelWorldCtl_C"
local USING_TOOL = 4 -- the game's number for what your hands are doing
local FRAMES_TO_BUY = 30

-- The ore under the mouse. What the game finds can be a part of it, so this looks at what it's attached to.
local function OrePointedAt(desk)
    local thing = desk.TraceTarget
    for _ = 1, 3 do
        if not (thing and IsReal(thing)) then return nil end
        if ByName.ClassOf(thing) == ORE_CLASS then return thing end
        thing = thing:GetAttachParentActor()
    end
    return nil
end

-- The card of the ore you're pointing at or have clicked.
local function CardOf(desk)
    local card = desk.ToolHandling.OreInfoCard
    if OreCard.IsOpen(card) then return card end
    return OreCard.IsOpen(desk.WBP_InfoClickOre) and desk.WBP_InfoClickOre or nil
end

-- Its buttons only work once the ore's been clicked. Pointing at one shows the card too.
local function ClickedCard(desk)
    local card = CardOf(desk)
    return card and card.EnabledInteraction and card or nil
end

local function IsFor(card, ore)
    local shown = card and card["Voxel World Ctl"]
    return shown and IsReal(shown) and IsReal(ore) and shown:GetAddress() == ore:GetAddress()
end

-- Clicks what you're pointing at. The game needs the press and the letting go on different frames, so call this once
-- a frame until it gives back true.
local function Clicker(desk)
    local isDown = false
    return function()
        if not isDown then
            desk:OnLMBPressed_Event()
            isDown = true
            return false
        end
        desk:OnLMBReleased_Event()
        desk:OnLMBClicked_Event()
        return true
    end
end

-- With a tool in your hand, a click would use it on the ore.
local function CanClick(context)
    if not State.Is("Holding Tool") then return true end
    context.Log("Not clicking the ore, because that would use the tool you're holding.")
    return false
end

local function BuyClicked(context, desk)
    local card = ClickedCard(desk)
    if card and PressOnce(card.Button_Buy) then context.Log("Buying the ore you clicked.") end
end

local function Buy(context, desk)
    local ore = OrePointedAt(desk)
    if not ore then return BuyClicked(context, desk) end
    if not ore.AsGood or not CanClick(context) then return end
    local Click, hasClicked, framesLeft = Clicker(desk), false, FRAMES_TO_BUY
    Wait.For(context, "Buying the ore", function()
        if not hasClicked then
            hasClicked = Click()
            return false
        end
        if not (IsReal(ore) and ore.AsGood) then
            context.Log("Bought the ore.")
            return true
        end
        framesLeft = framesLeft - 1
        if framesLeft <= 0 then context.Log("The game didn't sell the ore.") end
        return framesLeft <= 0
    end)
end

local function PutBack(context, desk)
    Wait.For(context, "Putting the ore back", function()
        if desk.ToolHandling:GetState() == USING_TOOL then return false end
        if IsReal(desk.InspectedOre) then
            desk:Event_Dispatcher_PlaceBack()
            context.Log("Putting the ore back.")
        end
        return true
    end)
end

local function SwitchTo(context, desk)
    if not CanClick(context) then return end
    context.Log("Switching to the ore you're pointing at.")
    Wait.For(context, "Switching ores", Clicker(desk))
end

local function Inspect(context, desk)
    local ore, picked = OrePointedAt(desk), ClickedCard(desk)
    if not ore and picked then ore = picked["Voxel World Ctl"] end
    if not (ore and IsReal(ore)) or not ore.AsGood then return end

    local isNew = not IsFor(picked, ore)
    local Click, hasClicked = Clicker(desk), not isNew
    Wait.For(context, "Inspecting the ore", function()
        if not hasClicked then
            hasClicked = Click()
            return false
        end
        local card = CardOf(desk)
        if not IsFor(card, ore) then return false end
        if isNew then OreCard.Hide(card) end
        if not card.EnabledInteraction or not PressOnce(card.Button_StartInspect) then return false end
        context.Log("Inspecting the ore.")
        return true
    end, function()
        if isNew and CardOf(desk) then desk.ToolHandling:CloseOreInfoCard() end
    end)
end

function OreSeller.Use(context, isCareful)
    local desk = State.Player().Pawn
    if isCareful then return Buy(context, desk) end
    local inspected = desk.InspectedOre
    if not IsReal(inspected) then return Inspect(context, desk) end
    local ore = OrePointedAt(desk)
    if ore and ore.AsGood and ore:GetAddress() ~= inspected:GetAddress() then return SwitchTo(context, desk) end
    PutBack(context, desk)
end

function OreSeller.Button(isCareful)
    local desk = State.Player().Pawn
    local card = ClickedCard(desk)
    if not card then return nil end
    if isCareful then return card.Button_Buy end
    if not IsReal(desk.InspectedOre) then return card.Button_StartInspect end
    -- The key puts back the one you're inspecting, so it isn't for any other ore's buttons.
    return IsFor(card, desk.InspectedOre) and card.Button_PlaceBack or nil
end

return OreSeller

--[[
    OreSeller
    At Reception with an ore seller, inspects the ore you're pointing at. While you're inspecting one, pointing at
    another switches to it, the same as clicking it. Pointing at the same one or at nothing puts it back.
    With Shift, does the same as the game's own Shift + click, which buys the ore you're pointing at.

    Putting it back runs the desk's own step, the same one the button runs. Don't open the ore's card to press its
    button. The game loses track of the card it already had up, and that one never closes.
]]

local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")
local Wait = require("QualityOfLife.SpaceInMenus.Wait")

local IsReal = Pieces.IsReal
local ORE_CLASS = "BP_VoxelWorldCtl_C"
local USING_TOOL = 4 -- the game's number for what your hands are doing
local FRAMES_TO_BUY = 30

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

local function Buy(context, desk)
    local ore = OrePointedAt(desk)
    if not ore or not ore.AsGood or not CanClick(context) then return end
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
    local hands = desk.ToolHandling
    local function Card()
        if OreCard.IsOpen(hands.OreInfoCard) then return hands.OreInfoCard end
        return OreCard.IsOpen(desk.WBP_InfoClickOre) and desk.WBP_InfoClickOre or nil
    end
    local function IsFor(card, wanted)
        local shown = card and card["Voxel World Ctl"]
        return shown and IsReal(shown) and IsReal(wanted) and shown:GetAddress() == wanted:GetAddress()
    end

    local ore, picked = OrePointedAt(desk), Card()
    if not ore and picked and picked.EnabledInteraction then ore = picked["Voxel World Ctl"] end
    if not (ore and IsReal(ore)) or not ore.AsGood then return end

    -- Pointing at an ore shows its card too, but the buttons only work once it's picked.
    local isNew = not (IsFor(picked, ore) and picked.EnabledInteraction)
    local Click, hasClicked = Clicker(desk), not isNew
    Wait.For(context, "Inspecting the ore", function()
        if not hasClicked then
            hasClicked = Click()
            return false
        end
        local card = Card()
        if not IsFor(card, ore) then return false end
        if isNew then OreCard.Hide(card) end
        if not card.EnabledInteraction or not PressOnce(card.Button_StartInspect) then return false end
        context.Log("Inspecting the ore.")
        return true
    end, function()
        if isNew and Card() then hands:CloseOreInfoCard() end
    end)
end

return function(context, isCareful)
    local desk = State.Player().Pawn
    if isCareful then return Buy(context, desk) end
    local inspected = desk.InspectedOre
    if not IsReal(inspected) then return Inspect(context, desk) end
    local ore = OrePointedAt(desk)
    if ore and ore.AsGood and ore:GetAddress() ~= inspected:GetAddress() then return SwitchTo(context, desk) end
    PutBack(context, desk)
end

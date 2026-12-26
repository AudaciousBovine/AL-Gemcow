--[[
    OreBox
    In the ore box, presses the main button for an ore: start work on it, facet it, sell it or deliver it. Which one
    depends on why the box is open. The ones that use up the ore need Quick Action.

    - OreBox.Use(context, isCareful) does it. isCareful is whether Quick Action was held.
    - OreBox.Button(isCareful) is the button it would press, if an ore is picked.
]]

local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")
local Wait = require("QualityOfLife.SpaceInMenus.Wait")

local OreBox = {}

local IsReal = Pieces.IsReal

-- The game's numbers for why the ore box is open, and the button for each. Careful ones need Quick Action.
local BUTTONS = {
    [0] = { What = "Starting work on the ore", Button = "Button_StartProcess" },
    [1] = { What = "Selling the ore", Button = "Button_Sell", Careful = true },
    [2] = { What = "Delivering the ore", Button = "Button_Deliver", Careful = true },
    [5] = { What = "Starting to facet the ore", Button = "Button_StartFacet" },
}

local function ActionFor(box, isCareful)
    local action = BUTTONS[box.StorageState]
    return action and (action.Careful or false) == isCareful and action or nil
end

local function CardOf(box)
    local card = box["WBP Storage Click Ore"]
    return OreCard.IsOpen(card) and card or nil
end

local function IsPointedAt(box, ore)
    local current = box.CastingVoxelWorldCtl
    return IsReal(ore) and IsReal(current) and current:GetAddress() == ore:GetAddress()
end

-- Holding Quick Action makes the game's clicks do things right away. This only wants to pick the ore, so it's off.
local function StopQuickClicks(box)
    if box.InShiftQuick then box:On_CancelShiftQuick_Event() end
    return not box.InShiftQuick
end

-- Works on the ore you're pointing at, or else the one you've picked.
function OreBox.Use(context, isCareful)
    local box = State.Player().Pawn
    local action = ActionFor(box, isCareful)
    if not action then return end
    -- A click does something else in these.
    if box.bQuickDiscardMode or box.InManualIgnoreArrange or box.bOreInspectionActive or box.InDrag then return end

    local card, pointedAt = CardOf(box), box.CastingVoxelWorldCtl
    local isPointing = IsReal(pointedAt)
    if not card and not isPointing then
        context.Log("No ore is picked or pointed at.")
        return
    end

    -- Pointing at an ore shows its card too, but the buttons only work once it's picked.
    local isPicked = card and card.EnabledInteraction
        and (not isPointing or card["Voxel World Ctl"]:GetAddress() == pointedAt:GetAddress())
    local isNew = isPointing and not isPicked
    local isPressed = isNew and StopQuickClicks(box)
    if isPressed then box:LMBPressed() end
    Wait.For(context, action.What, function()
        if isPressed then
            isPressed = false
            box:LMBReleased()
            -- The game sends a click after letting go.
            if StopQuickClicks(box) and IsPointedAt(box, pointedAt) then box:LMBClicked() end
            return false
        end
        card = CardOf(box)
        if not card then return false end
        if isNew then
            if card["Voxel World Ctl"]:GetAddress() ~= pointedAt:GetAddress() then return false end
            OreCard.Hide(card)
        end
        if not card.EnabledInteraction or not PressOnce(card[action.Button]) then return false end
        context.Log(action.What .. (isNew and ", the one you're pointing at." or "."))
        return true
    end, function()
        if isNew and IsReal(box) and CardOf(box) then box:ClearClick() end
    end)
end

function OreBox.Button(isCareful)
    local box = State.Player().Pawn
    local action, card = ActionFor(box, isCareful), CardOf(box)
    return action and card and card.EnabledInteraction and card[action.Button] or nil
end

return OreBox

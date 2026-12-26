--[[
    OreCard
    The game's card for an ore, the one with Store and Start Processing on it. Used by keys that press its
    buttons for you.
]]

local Pieces = require("Framework.Pieces")

local OreCard = {}

local SIDE_GAP = 8 -- beside the buttons, so it's the same as the gap under the bottom one

function OreCard.IsOpen(card)
    return Pieces.IsReal(card) and card:IsInViewport() and not card.InDestroy
end

-- The card for the ore on the Workbench, if it's open.
function OreCard.OnBench(bench)
    for _, card in ipairs({ bench.ToolHandling.OreInfoCard, bench.WBP_InfoClickOre, bench["WBP Info Click Ore"] }) do
        if OreCard.IsOpen(card) then return card end
    end
    return nil
end

-- Keeps the card see-through. The game fades either the card or what's in it, so this covers both.
function OreCard.Hide(card)
    card:SetRenderOpacity(0)
    local inside = Pieces.IsReal(card.WidgetTree) and card.WidgetTree.RootWidget
    if inside and Pieces.IsReal(inside) then inside:SetRenderOpacity(0) end
end

-- The game makes the buttons narrower than the card. This stretches them across it.
function OreCard.WidenButtons(card)
    local buttons, all = card.VerticalBox_Buttons, card.SizeBox_Interaction
    local around = buttons
    while around:GetAddress() ~= all:GetAddress() do
        around.Slot:SetHorizontalAlignment(Pieces.FILL)
        around = around:GetParent()
    end
    all.Slot:SetHorizontalAlignment(Pieces.FILL)
    all.Slot:SetPadding({ Left = SIDE_GAP, Top = 0, Right = SIDE_GAP, Bottom = 0 })
    for i = 0, buttons:GetChildrenCount() - 1 do
        buttons:GetChildAt(i).Slot:SetHorizontalAlignment(Pieces.FILL)
    end
end

-- Tells the boxes the buttons are in how wide they've ended up, for anything that goes by that. Only once the card is
-- filled in, since it grows with what's on it.
function OreCard.MeasureButtons(card)
    local inside, buttons = card.SizeBox_Interaction:GetParent(), card.VerticalBox_Buttons
    inside:ForceLayoutPrepass()
    local width = inside:GetDesiredSize().X - SIDE_GAP * 2
    for i = 0, buttons:GetChildrenCount() - 1 do
        local box = buttons:GetChildAt(i)
        if width > box.WidthOverride then box:SetWidthOverride(width) end
    end
end

return OreCard

--[[
    OreCard
    The game's card for an ore, the one with Store and Start Processing on it. Used by keys that press its
    buttons for you.
]]

local Pieces = require("Framework.Pieces")

local OreCard = {}

function OreCard.IsOpen(card)
    return Pieces.IsReal(card) and card:IsInViewport() and not card.InDestroy
end

-- Keeps the card see-through. The game fades either the card or what's in it, so this covers both.
function OreCard.Hide(card)
    card:SetRenderOpacity(0)
    local inside = Pieces.IsReal(card.WidgetTree) and card.WidgetTree.RootWidget
    if inside and Pieces.IsReal(inside) then inside:SetRenderOpacity(0) end
end

return OreCard

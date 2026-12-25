--[[
    Scrolls
    The scroll on things that are kept for a commission, for the Commissions Bar. It decides which
    colour each one gets, and this draws them.
]]

local Pieces = require("Framework.Pieces")

local Scrolls = {}

Scrolls.PICTURE = "/Game/AGCMC/UIMisc/Texture/T_Icon_Quest" -- the one the game uses for commissions
Scrolls.GOLD = { R = 1.0, G = 0.62, B = 0.2, A = 1.0 } -- kept for the commission you're looking at
Scrolls.SILVER = { R = 0.7, G = 0.75, B = 0.8, A = 1.0 } -- kept for another one

local GEM_SIZE, GEM_OVERHANG = 20, 4 -- how far it hangs over the icon's corner
local LIST_SIZE = 34
local ORE_SIZE, ORE_OVERHANG = 28, 4
local GEM_PIECES = 2 -- what the game puts on an item's icon: the icon, and the equipped mark
local LIST_PIECES = 2 -- and on a commission's icon in its own list: the frame, and the icon
local UNDER_MENUS = -1 -- a layer below everything else, so the ones on ores never cover a window

local onOres = {} -- the ones at the ore box

-- On icons ---------------------------------------------------------------------

-- Puts the scroll in the top left of an icon. The game reuses rows for other things, so a scroll
-- that's already there is recoloured, or hidden if there's no colour. Owner is the piece the icon is
-- part of, and gamePieces is how many things the game puts there itself.
local function PutOnIcon(pieces, owner, gamePieces, colour, size, overhang)
    local count = pieces:GetChildrenCount()
    local scroll = count > gamePieces and pieces:GetChildAt(count - 1) or nil
    if not colour then
        if scroll then scroll:SetVisibility(Pieces.HIDDEN) end
        return
    end
    if not scroll then
        scroll = Pieces.Picture(owner, Scrolls.PICTURE, colour)
        scroll:SetDesiredSizeOverride({ X = size, Y = size })
        local slot = pieces:AddChildToOverlay(scroll)
        slot:SetHorizontalAlignment(Pieces.LEFT)
        slot:SetVerticalAlignment(Pieces.UP)
        slot:SetPadding({ Left = -overhang, Top = -overhang, Right = 0, Bottom = 0 })
    end
    scroll:SetColorAndOpacity(colour)
    scroll:SetVisibility(Pieces.CLICK_THROUGH)
end

-- On a gem in the Gem Case, or in the menu for picking what to deliver. No colour hides it.
function Scrolls.OnGem(row, colour)
    local icon = row.WBP_GFIcon
    PutOnIcon(icon.Border:GetParent(), icon, GEM_PIECES, colour, GEM_SIZE, GEM_OVERHANG)
end

-- On a commission in the game's own list. No colour hides it.
function Scrolls.OnCommission(row, colour)
    PutOnIcon(row.Image_Icon:GetParent(), row, LIST_PIECES, colour, LIST_SIZE, 0)
end

-- On ores ----------------------------------------------------------------------

-- One by itself on the screen. The game's text piece is only used as something to hold it.
local function MakeFloating(controller, colour)
    local holder = Pieces.Make(Pieces.TEXT_CLASS, controller)
    holder.WidgetTree.RootWidget = Pieces.Picture(holder, Scrolls.PICTURE, colour)
    holder:SetVisibility(Pieces.CLICK_THROUGH)
    holder:SetRenderOpacity(0) -- until it's in the right place
    holder:AddToViewport(UNDER_MENUS)
    holder:SetDesiredSizeInViewport({ X = ORE_SIZE, Y = ORE_SIZE })
    return holder
end

-- Where the top left corner of an ore's square is on the screen, or nil if it can't be seen.
local function SquareCorner(controller, ore)
    if not ore.InStorage or ore.bHidden or not ore.StoragePlane:IsVisible() then return nil end
    local middle, reach = {}, {}
    StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
        :GetComponentBounds(ore.StoragePlane, middle, reach, {})
    middle, reach = middle.Origin or middle, reach.BoxExtent or reach
    local left, top
    for _, x in ipairs({ -1, 1 }) do
        for _, y in ipairs({ -1, 1 }) do
            for _, z in ipairs({ -1, 1 }) do
                local place = { X = middle.X + x * reach.X, Y = middle.Y + y * reach.Y, Z = middle.Z + z * reach.Z }
                local spot = {}
                if not Pieces.LayoutLibrary():ProjectWorldLocationToWidgetPosition(controller, place, spot, false) then
                    return nil
                end
                spot = spot.ScreenPosition or spot
                left, top = math.min(left or spot.X, spot.X), math.min(top or spot.Y, spot.Y)
            end
        end
    end
    return left, top
end

function Scrolls.ClearOres()
    for _, scroll in ipairs(onOres) do
        if Pieces.IsReal(scroll.Holder) then scroll.Holder:RemoveFromParent() end
    end
    onOres = {}
end

-- Puts one on each ore in the list, which has an Ore and a Colour for each. The squares move when you
-- zoom, scroll or drag, so the scrolls follow them once a frame until they're cleared.
function Scrolls.OnOres(controller, list, log)
    Scrolls.ClearOres()
    local scrolls = {}
    onOres = scrolls -- right away, so they're cleared even if a later one goes wrong
    for _, entry in ipairs(list) do
        table.insert(scrolls, { Holder = MakeFloating(controller, entry.Colour), Ore = entry.Ore })
    end

    local function Follow()
        if onOres ~= scrolls or #scrolls == 0 then return end -- they've been replaced or cleared
        local worked, problem = pcall(function()
            for _, scroll in ipairs(scrolls) do
                if not Pieces.IsReal(scroll.Holder) then
                    onOres = {}
                    return
                end
                local left, top
                if Pieces.IsReal(scroll.Ore) then left, top = SquareCorner(controller, scroll.Ore) end
                if left then
                    scroll.Holder:SetPositionInViewport({ X = left - ORE_OVERHANG, Y = top - ORE_OVERHANG }, false)
                end
                scroll.Holder:SetRenderOpacity(left and 1 or 0)
            end
        end)
        if not worked then
            log("Following the reserved ores didn't work, so they have no scrolls: " .. tostring(problem))
            pcall(Scrolls.ClearOres)
            return
        end
        ExecuteInGameThreadAfterFrames(1, Follow)
    end
    Follow()
end

return Scrolls

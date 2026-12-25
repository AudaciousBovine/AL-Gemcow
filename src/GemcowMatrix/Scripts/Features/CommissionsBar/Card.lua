--[[
    Card
    The open commission on the Commissions Bar. It's the game's own card, changed to fit inside the bar.
]]

local Pieces = require("Framework.Pieces")
local Commissions = require("Features.CommissionsBar.Commissions")
local Ticks = require("Features.CommissionsBar.Ticks")

local Card = {}

local LINE_PICTURE = "/Game/AGCMC/UIMisc/Texture/T_GFWindow_Line"
local SUBTITLE_LINE = 90
local MOST_HEIGHT = 700

-- The game's windows are a little see-through. These keep ours the same, since things stack up.
local WHITE = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 }
local HALF = { R = 1.0, G = 1.0, B = 1.0, A = 0.5 } -- what the game uses for its divider lines
local CLEAR = { R = 0.0, G = 0.0, B = 0.0, A = 0.0 }
local GREEN = Commissions.GREEN
local CLIENT_GREEN = { R = GREEN.R, G = GREEN.G, B = GREEN.B, A = 0.7 }

-- "Conditions" and "Rewards" have a black box behind them, to hide the line running through the
-- word. It shows up on a see-through panel, so use a short line on each side instead.
local function ClearSubtitle(owner, subtitle)
    local box = subtitle.WBP_GCMCText:GetParent()
    box:SetBrushColor(CLEAR)
    subtitle.WBP_GCMCLine:GetParent():SetVisibility(Pieces.HIDDEN)

    local word = box:GetParent()
    local line = word:GetParent()
    Pieces.NextInLine(line, Pieces.InBox(owner, Pieces.Picture(owner, LINE_PICTURE, HALF), SUBTITLE_LINE, 2), 0)
    Pieces.NextInLine(line, word, 4) -- adding it again moves it after the first line
    Pieces.NextInLine(line, Pieces.InBox(owner, Pieces.Picture(owner, LINE_PICTURE, HALF), SUBTITLE_LINE, 2), 4)
end

-- The game's own card, without the parts the bar already has. The owner is the bar's window.
function Card.Add(owner, list, controller, commission, preview, width, isAtOreBox)
    local card = Pieces.Make(Commissions.CARD_CLASS, controller)
    list:AddChild(card)
    local hasTicks = Ticks.FillCard(card, commission.Quest, preview)
    if isAtOreBox and commission.Quest.CustomerRequest.RequestType == Commissions.ORE then
        Ticks.AddForOre(owner, card, commission.Quest)
    elseif not hasTicks then
        Ticks.AddRoom(owner, card)
    end
    card:HideButtons(true) -- so Deliver and Abandon can't be clicked from here

    -- As tall as what's written on it.
    card.SizeBox_52:SetWidthOverride(width)
    card.SizeBox_52:ClearHeightOverride()
    card.SizeBox_52:ClearMinDesiredHeight()
    card.SizeBox_52:SetMaxDesiredHeight(MOST_HEIGHT)

    -- It's inside our window, so its own backgrounds would make it too dark. The lines at the top
    -- and bottom are part of one of them, so put those back, with the diamond in front.
    local window = card.WBP_GCMCWindow
    window["Border Brush Color"] = CLEAR
    local inside = window.Border_44:GetContent()
    for _, edge in ipairs({ Pieces.UP, Pieces.DOWN }) do
        local slot = inside:AddChildToOverlay(Pieces.InBox(owner, Pieces.Picture(owner, LINE_PICTURE, WHITE), nil, 2))
        slot:SetHorizontalAlignment(Pieces.FILL)
        slot:SetVerticalAlignment(edge)
        slot:SetPadding({ Left = 0, Top = 8, Right = 0, Bottom = 1 })
    end
    local diamond = inside:AddChildToOverlay(window.Image_Rec)
    diamond:SetHorizontalAlignment(Pieces.MIDDLE)
    diamond:SetVerticalAlignment(Pieces.UP)
    card.Border_Request:SetBrushColor(CLEAR)
    card.Border_170:SetBrushColor(CLIENT_GREEN)
    window.BackgroundBlur_37:SetVisibility(Pieces.HIDDEN)

    -- The row above already has the name, so only keep the client.
    local client = card.Text_IntEnt:GetParent()
    local title = client:GetParent()
    for i = 0, title:GetChildrenCount() - 1 do
        local child = title:GetChildAt(i)
        if child:GetAddress() ~= client:GetAddress() then child:SetVisibility(Pieces.HIDDEN) end
    end

    ClearSubtitle(owner, card.WBP_RequestSubtitle_1) -- Rewards
    ClearSubtitle(owner, card.SizeBox_Conditions:GetParent():GetChildAt(0)) -- Conditions

    -- The line above the buttons, and two labels only client offers use. They're blank here, but
    -- still take up space.
    card.WBP_GCMCLine_197:SetVisibility(Pieces.HIDDEN)
    card.Text_OfferState_0:SetVisibility(Pieces.HIDDEN)
    card.Deco_HasDeliverable_0:GetParent():SetVisibility(Pieces.HIDDEN)

    -- The frame around the text, with the same gap under it as at its sides. The game only makes it as wide as its
    -- text, so fill the bar instead, and every commission's is the same.
    local frame = card.WBP_GCMCScrollBox_126:GetParent():GetParent()
    frame.Slot:SetHorizontalAlignment(Pieces.FILL)
    frame.Slot:SetPadding({ Left = 12, Top = 15, Right = 12, Bottom = 16 })

    -- What's in it too, so the two headers are in the middle. The lines under them stay on the left.
    card.WBP_GCMCScrollBox_126.Slot:SetHorizontalAlignment(Pieces.FILL)
    card.SizeBox_Conditions.Slot:SetHorizontalAlignment(Pieces.LEFT)
    card.VerticalBox_Rewards.Slot:SetHorizontalAlignment(Pieces.LEFT)
end

return Card

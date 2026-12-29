--[[
    Difficulty Data
    What each difficulty is, read from the game's own pieces, so it's in the right language and stays right if an update
    changes the numbers. Ours are the pictures and icons.

    - DifficultyData.CARDS is one entry for each, from easiest to hardest.
    - DifficultyData.Look(card, info, name, hasFunds) is what DifficultyWindow needs for one of the game's cards.
      Info is its entry. HasFunds is for a new save, since the money you start with doesn't matter later.
    - DifficultyData.Rows(piece) is only the entries, from a card or from the difficulty on the game's Settings page.
    - DifficultyData.Picture(info, fallback) is its tarot card. Fallback is for if ours can't be loaded.
    - DifficultyData.InfoFor(value) is the entry with that number.
    - DifficultyData.On(window) is the difficulty on the game's pause window, which has its Settings page, or nothing.
    - DifficultyData.WordsOn(text) is what one of the game's pieces says.
]]

local ByName = require("Framework.ByName")
local Icons = require("Framework.Icons")
local Pieces = require("Framework.Pieces")

local DifficultyData = {}

local TAROTS = "/Game/AGCMC/UIMisc/Texture/Tarots/T_Tarot_"
-- Card is the game's name for it when you start a save, Button is its name in Settings, and Value is its number.
DifficultyData.CARDS = {
    { Value = 0, Card = "Card_Relaxed_0", Button = "Button_Relaxed_0", Picture = TAROTS .. "Gold" },
    { Value = 1, Card = "Card_Standard_0", Button = "Button_Standard_0", Picture = TAROTS .. "Silver" },
    { Value = 2, Card = "Card_Tight_0", Button = "Button_Tight_0", Picture = TAROTS .. "Copper" },
}

local ON_PAGE = "WBP_DifficultySelector_C"
local FUNDS_ICON = Icons.Path("Coin1")
-- The game's names for the rest of what's on a card, and our icons for them.
local ROWS = {
    { Piece = "DetailItem_OreBuy_0", Icon = Icons.Path("Talent_OreGoods") },
    { Piece = "DetailItem_ItemBuy_0", Icon = Icons.Path("Cash_BagMoney") },
    { Piece = "DetailItem_AssociationFee_0", Icon = Icons.Path("License") },
}

function DifficultyData.WordsOn(text) return text.Text:ToString() end
local WordsOn = DifficultyData.WordsOn

function DifficultyData.InfoFor(value)
    for _, info in ipairs(DifficultyData.CARDS) do
        if info.Value == value then return info end
    end
    error("there's no card for difficulty " .. tostring(value), 0)
end

-- It's on the page's first tab.
function DifficultyData.On(window)
    local list = window and window.VerticalBox_Gameplay
    for i = 0, list and list:GetChildrenCount() - 1 or -1 do
        local piece = list:GetChildAt(i)
        if ByName.ClassOf(piece) == ON_PAGE then return piece end
    end
    return nil
end

function DifficultyData.Rows(piece)
    local rows = {}
    for i, info in ipairs(ROWS) do
        local item = piece[info.Piece]
        rows[i] = { Label = WordsOn(item.Text), Value = WordsOn(item.Text_Num), Icon = info.Icon }
    end
    return rows
end

function DifficultyData.Picture(info, fallback)
    local worked, picture = pcall(Pieces.Load, info.Picture)
    if worked then return picture end
    print("[GemcowMatrix] Couldn't load a tarot card: " .. tostring(picture) .. "\n")
    return fallback
end

function DifficultyData.Look(card, info, name, hasFunds)
    local rows = DifficultyData.Rows(card)
    if hasFunds then
        table.insert(rows, 1, { Label = WordsOn(card.DetailItem_InitialFunds_0.Text), Icon = FUNDS_ICON,
            Value = WordsOn(card.HorizontalBox_Funds_0:GetChildAt(0).Text_Price) })
    end
    return { Value = info.Value, Name = name, Rows = rows,
        Picture = DifficultyData.Picture(info, card.TarotTexture) }
end

return DifficultyData

--[[
    Keycaps
    Shows which key presses a button, on the button itself.

    Each key's action says which button it would press right now, and maybe a shorter name or an icon for it, so
    this doesn't know about any menu by name. It looks again when something opens or closes, when a menu shows a
    different item, and when an ore's card shows its buttons. The card's buttons are made wider too, so the keys fit
    beside the words.
]]

local Actions = require("Framework.Actions")
local Follow = require("Framework.Follow")
local Keycap = require("Framework.Keycap")
local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local Keycaps = {}

local IsReal = Pieces.IsReal
local ITEM_PAGE_CLASS = "/Game/AGCMC/CharacterAndItem/Pages/WBP_CharacterPage_Inventory.WBP_CharacterPage_Inventory_C"
local ORE_CARD_CLASS = "/Game/AGCMC/OreAndGem/WBP_InfoClickOre.WBP_InfoClickOre_C"

local shown = {} -- by the button's address: the button, its key, if it could be pressed, and what was put on it

function Keycaps.Start(context)
    local function Attempt(what, fn)
        local worked, problem = pcall(fn)
        if not worked then context.Log(what .. " didn't work: " .. tostring(problem)) end
    end

    -- Every button that a key would press now, by its address.
    local function Wanted()
        local wanted = {}
        if not context.Active() or Actions.AreBlocked() then return wanted end
        for _, action in ipairs(Actions.Here()) do
            local button = action.Button and action.Button()
            if button and IsReal(button) and button:IsVisible() then
                wanted[button:GetAddress()] = {
                    Button = button, Keys = Actions.KeysOf(action), CanPress = button.Button:GetIsEnabled(),
                    Name = action.ButtonName and action.ButtonName(), Icon = action.ButtonIcon,
                }
            end
        end
        return wanted
    end

    local function Update()
        local wanted = Wanted()
        for address, old in pairs(shown) do
            local new = wanted[address]
            local isSame = new and table.concat(new.Keys) == table.concat(old.Keys)
                and new.CanPress == old.CanPress and IsReal(old.Put.Line)
            if not isSame then
                shown[address] = nil
                if IsReal(old.Button) then Keycap.Take(old.Put) end
            end
        end
        for address, new in pairs(wanted) do
            if not shown[address] then
                new.Put = Keycap.Put(new.Button, new.Keys, new.Name, new.Icon)
                shown[address] = new
            end
        end
    end

    -- A menu adds its buttons one at a time, so wait for the rest and then look once.
    local isWaiting = false
    local newCard -- an ore's card that just got its buttons
    local function LookSoon()
        if isWaiting then return end
        isWaiting = true
        ExecuteInGameThreadAfterFrames(1, function()
            isWaiting = false
            local card = newCard
            newCard = nil
            if card and context.Active() and IsReal(card) then
                Attempt("Measuring the ore's buttons", function() OreCard.MeasureButtons(card) end)
            end
            Attempt("Showing the keys", Update)
        end)
    end

    -- Before it's drawn, so you never see the narrow ones.
    local function OnCardMade(card)
        if not context.Active() then return end
        OreCard.WidenButtons(card)
        Keycap.AddIcon(card.Button_Discard, "TrashCan", Pieces.RED)
    end

    local function OnCardReady(card)
        newCard = card
        LookSoon()
    end

    local function Connect()
        for _, name in ipairs({ "AddItemFunctionButton_Public", "ItemLine_Click", "ShowItem3D" }) do
            Follow(ITEM_PAGE_CLASS, name, LookSoon, Attempt)
        end
        Pieces.Class(ORE_CARD_CLASS) -- so it's loaded, since it can't be followed until then
        -- The small ores' button comes later than the others, once the card has worked out which ones are small.
        for _, name in ipairs({ "EnableInteraction", "OnSmallDepositInfoReady" }) do
            Follow(ORE_CARD_CLASS, name, OnCardReady, Attempt)
        end
        Follow(ORE_CARD_CLASS, "Construct", OnCardMade, Attempt)
        LookSoon()
    end

    State.Follow(LookSoon)
    State.OnArrive(function() Attempt("Following the item list", Connect) end)
    ExecuteInGameThread(function() Attempt("Following the item list", Connect) end)

    Keycaps.OnSettingsChanged = LookSoon
end

return Keycaps

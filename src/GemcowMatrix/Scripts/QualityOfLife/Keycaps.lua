--[[
    Keycaps
    Shows which key presses a button, on the button itself.

    Each key's action says which button it would press right now, and maybe a shorter name or an icon for it, so
    this doesn't know about any menu by name. For a line in a conversation, it gives the line and its words instead. A
    big button comes with how many times bigger its keys should be.
    It looks again when something opens or closes, when the game changes the buttons in one of the windows below, and
    when Keycaps.Look() is called. That's right away where it can be, so you don't see a key show up after its button.
    The buttons on an ore's card are made wider too, so the keys fit beside the words.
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
local CHANGES = { -- what the game runs when it changes the buttons in each window
    { ITEM_PAGE_CLASS, "AddItemFunctionButton_Public", "ItemLine_Click", "ShowItem3D" },
    { "/Game/AGCMC/Narrative/WBP_Dialogue.WBP_Dialogue_C", "UpdateNode", "OnTypewriterFinished_Event" },
    -- One that's being made isn't in the conversation yet.
    { "/Game/AGCMC/Narrative/WBP_DlgOption.WBP_DlgOption_C", "Initialize", IsEarly = true },
    { "/Game/AGCMC/Narrative/Request/WBP_QuestDetail.WBP_QuestDetail_C", "Update" },
}
-- One that fades out too, but doesn't say so by itself.
local FACETING_CLASS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local ORE_CARD_CLASS = "/Game/AGCMC/OreAndGem/WBP_InfoClickOre.WBP_InfoClickOre_C"

local shown = {} -- by the button's address: the button, its key, if it could be pressed, and what was put on it

local closing -- the address of the faceting screen that just started to close

function Keycaps.Look() end -- until it has started

-- Whether the window it's in is fading out. The game makes a new one next time, so there's nothing to put back.
local function IsClosing(piece)
    while IsReal(piece) do
        if piece.InDestroy == true or piece:GetAddress() == closing then return true end
        piece = piece:GetOuter()
    end
    return false
end

function Keycaps.Start(context)
    local Attempt = context.Attempt

    -- Every button that a key would press now, by its address.
    local function Wanted()
        local wanted = {}
        -- Moving into a seat counts as Loading. The buttons are there already, so the keys are too.
        if not context.Active() or Actions.AreBlocked("Loading") then return wanted end
        for _, action in ipairs(Actions.Here()) do
            local line, words
            if action.Line then line, words = action.Line() end
            if line then wanted[line:GetAddress()] = { Button = line, Words = words, Keys = Actions.KeysOf(action) } end
            local button, scale
            if action.Button then button, scale = action.Button() end
            if button and IsReal(button) and button:IsVisible() then
                wanted[button:GetAddress()] = {
                    Button = button, Keys = Actions.KeysOf(action), CanPress = button.Button:GetIsEnabled(),
                    Name = action.ButtonName and action.ButtonName(), Icon = action.ButtonIcon,
                    Scale = scale,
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
                if IsReal(old.Button) and not IsClosing(old.Button) then Keycap.Take(old.Put) end
            end
        end
        closing = nil
        for address, new in pairs(wanted) do
            if not shown[address] then
                new.Put = new.Words and Keycap.PutBefore(new.Button, new.Words, new.Keys)
                    or Keycap.Put(new.Button, new.Keys, new.Name, new.Icon, new.Scale)
                shown[address] = new
            end
        end
    end

    -- Once everything has changed that's going to this frame.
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

    -- For when the buttons should be there by now. What they look like can still change this frame, so look again.
    local function Look()
        Attempt("Showing the keys", Update)
        LookSoon()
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
        for _, change in ipairs(CHANGES) do
            Attempt("Following a window's buttons", function()
                Pieces.Class(change[1]) -- so it's loaded, since it can't be followed until then
                for i = 2, #change do Follow(change[1], change[i], change.IsEarly and LookSoon or Look, Attempt) end
            end)
        end
        Pieces.Class(FACETING_CLASS)
        Follow(FACETING_CLASS, "CustomDestroy", function(screen) closing = screen:GetAddress() end, Attempt)
        Pieces.Class(ORE_CARD_CLASS)
        -- The small ores' button comes later than the others, once the card has worked out which ones are small.
        for _, name in ipairs({ "EnableInteraction", "OnSmallDepositInfoReady" }) do
            Follow(ORE_CARD_CLASS, name, OnCardReady, Attempt)
        end
        Follow(ORE_CARD_CLASS, "Construct", OnCardMade, Attempt)
        LookSoon()
    end

    State.Follow(Look)
    State.OnArrive(function() Attempt("Following the item list", Connect) end)
    ExecuteInGameThread(function() Attempt("Following the item list", Connect) end)

    Keycaps.OnSettingsChanged, Keycaps.Look = LookSoon, LookSoon
end

return Keycaps

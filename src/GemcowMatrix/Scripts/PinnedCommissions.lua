--[[
    Pinned Commissions
    Adds a pin to the corner of each commission you've accepted. The pinned one stays on
    screen while you're at the ore box, faceting table, workstation or jewellery bench.

    What's on screen is a second copy of the game's own commission card, so it looks the
    same and the game fills it in. One commission can be pinned at a time.
]]

local PinnedCommissions = {}

local CARD_CLASS = "/Game/AGCMC/Narrative/Request/WBP_QuestDetail.WBP_QuestDetail_C"
local BUTTON_CLASS = "/Game/AGCMC/UIMisc/WBPs/WBP_GCMCButton.WBP_GCMCButton_C"
local CLICK_FUNCTION = "OnButtonClickedEvent" -- the full name has a number in it that updates can change
local ICON_FOLDER = "/Game/AGCMC/UIMisc/Texture/"
local PINNED_ICON = "T_UI_Pinned"
local UNPINNED_ICON = "T_UI_Unpinned"

-- The places the pinned card shows.
local STATIONS = {
    BP_OreStorage_C = true,
    BP_FacetingTable_C = true,
    BP_Workbench_C = true,
    BP_AdornmentWorkbench_C = true,
}

local CARD_VIEW = 4 -- the game's number for how the card looks on the Deeds page
local CARD_SIZE = { X = 400, Y = 700 } -- the size the game shows it at
local EDGE_GAP = 20
local PIN_SIZE = 36

local RIGHT, TOP = 3, 1 -- the game's numbers for these alignments
local VISIBLE, HIDDEN = 0, 1

-- Sitting down and clicking are both still happening when we hear about them, so let them finish.
local FRAMES_TO_WAIT = 2

local pinnedId -- which commission is pinned, or nil
local pinnedCard -- our card on screen, or nil
local pins = {} -- every pin button we've added, and the card it's on
local hooked = {}

local function IsReal(object)
    return object ~= nil and object:IsValid()
end

local function Icon(name)
    local path = ICON_FOLDER .. name
    local icon = StaticFindObject(path .. "." .. name)
    if not IsReal(icon) then
        LoadAsset(path)
        icon = StaticFindObject(path .. "." .. name)
    end
    if not IsReal(icon) then error("the picture " .. name .. " wasn't found") end
    return icon
end

local function Make(classPath, controller)
    local class = StaticFindObject(classPath)
    if not IsReal(class) then error(classPath .. " wasn't found") end
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local widget = library:Create(controller, class, controller)
    if not IsReal(widget) then error("the game didn't make a new " .. classPath) end
    return widget
end

-- Every commission has its own ID. Story quests don't, so they can't be pinned.
local function IdOf(quest)
    local id = quest.CustomerRequest.RequestGUID
    if id.A == 0 and id.B == 0 and id.C == 0 and id.D == 0 then return nil end
    return id.A .. "," .. id.B .. "," .. id.C .. "," .. id.D
end

-- Looks through the commissions you've accepted. One that's delivered, abandoned or expired isn't there.
local function FindAccepted(id)
    local subsystem = FindFirstOf("BP_QuestSubsystem_C")
    if not (id and IsReal(subsystem)) then return nil end
    local found
    subsystem.Quests:ForEach(function(_, entry)
        local quest = entry:get()
        if IdOf(quest) == id then
            found = quest
            return true
        end
    end)
    return found
end

local function PlayerAtStation()
    local controller = FindFirstOf("BP_GCMCPlayerController_C")
    local seat = IsReal(controller) and controller.Pawn
    if seat and IsReal(seat) and STATIONS[seat:GetClass():GetFName():ToString()] then return controller end
    return nil
end

local function AddPin(card)
    local button = Make(BUTTON_CLASS, card:GetOwningPlayer())
    button.Text = FText("")
    button.TextWithButton = false -- how the game makes its own picture-only buttons
    button.Texture = Icon(UNPINNED_ICON) -- set before adding it, because the button reads these as it's drawn

    local box = StaticConstructObject(StaticFindObject("/Script/UMG.SizeBox"), card.WidgetTree)
    box:SetWidthOverride(PIN_SIZE)
    box:SetHeightOverride(PIN_SIZE)
    box:AddChild(button)

    local slot = card.WBP_GCMCWindow.Border_44:GetContent():AddChildToOverlay(box)
    slot:SetHorizontalAlignment(RIGHT)
    slot:SetVerticalAlignment(TOP)
    slot:SetPadding({ Left = 0, Top = 18, Right = 12, Bottom = 0 })

    local pin = { Card = card, Button = button, Box = box }
    table.insert(pins, pin)
    return pin
end

-- The game reuses its cards for different commissions, so this runs each time one is filled in.
local function UpdatePin(context, card)
    local address, pin = card:GetAddress(), nil
    for i = #pins, 1, -1 do
        if not (IsReal(pins[i].Card) and IsReal(pins[i].Button)) then
            table.remove(pins, i)
        elseif pins[i].Card:GetAddress() == address then
            pin = pins[i]
        end
    end

    local id = IdOf(card.Quest)
    local canPin = context.Active() ~= nil and FindAccepted(id) ~= nil
    if not canPin then
        if pin then pin.Box:SetVisibility(HIDDEN) end
        return
    end

    pin = pin or AddPin(card)
    pin.Id = id
    pin.Box:SetVisibility(VISIBLE)
    pin.Button.Icon:SetBrushFromTexture(Icon(id == pinnedId and PINNED_ICON or UNPINNED_ICON), false)
end

local function UpdateAllPins(context)
    local cards = {}
    for _, pin in ipairs(pins) do
        if IsReal(pin.Card) then table.insert(cards, pin.Card) end
    end
    for _, card in ipairs(cards) do UpdatePin(context, card) end
end

local function RemoveCard()
    if IsReal(pinnedCard) then pinnedCard:RemoveFromParent() end
    pinnedCard = nil
end

-- Puts the card on screen, or takes it off, to match what's pinned and where you are.
local function UpdateCard(context)
    local quest = context.Active() and FindAccepted(pinnedId)
    local controller = quest and PlayerAtStation()
    if not controller then
        RemoveCard()
        return
    end

    if not (IsReal(pinnedCard) and pinnedCard:IsInViewport()) then
        pinnedCard = Make(CARD_CLASS, controller)
        pinnedCard:AddToViewport(0)
        pinnedCard:SetDesiredSizeInViewport(CARD_SIZE)
        pinnedCard:SetPositionInViewport({ X = -EDGE_GAP, Y = 0 }, false)
        pinnedCard:SetAnchorsInViewport({ Minimum = { X = 1, Y = 0.5 }, Maximum = { X = 1, Y = 0.5 } })
        pinnedCard:SetAlignmentInViewport({ X = 1, Y = 0.5 })
        context.Log("Pinned card shown.")
    end
    pinnedCard:Update(quest, CARD_VIEW)
    pinnedCard:HideButtons(true) -- so Deliver and Abandon can't be clicked from here
end

function PinnedCommissions.Start(context)
    local function Attempt(what, fn)
        local ok, err = pcall(fn)
        if not ok then context.Log(what .. " didn't work: " .. tostring(err)) end
    end

    local function UpdateSoon()
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            Attempt("Showing the pinned card", function() UpdateCard(context) end)
            Attempt("Updating the pins", function() UpdateAllPins(context) end)
        end)
    end

    local function OnClick(button)
        local address = button:GetAddress()
        for _, pin in ipairs(pins) do
            if IsReal(pin.Button) and pin.Button:GetAddress() == address then
                pinnedId = pin.Id ~= pinnedId and pin.Id or nil
                context.Log(pinnedId and "Commission pinned." or "Commission unpinned.")
                UpdateSoon()
                return
            end
        end
    end

    -- Runs the callback after the function on that class. Safe to call again; it only connects once.
    local function Follow(classPath, matches, callback)
        local class = StaticFindObject(classPath)
        if not IsReal(class) then return end
        class:ForEachFunction(function(fn)
            if not matches(fn:GetFName():ToString()) then return end
            local path = fn:GetFullName():match("^%S+%s+(.+)$")
            if hooked[path] == fn:GetAddress() then return end
            RegisterHook(path, function(self)
                Attempt("Following a commission", function() callback(self:get()) end)
            end)
            hooked[path] = fn:GetAddress()
        end)
    end

    local function Connect()
        Attempt("Following the commission cards", function()
            Follow(CARD_CLASS, function(name) return name == "Update" end, function(card) UpdatePin(context, card) end)
            Follow(BUTTON_CLASS, function(name) return name:find(CLICK_FUNCTION, 1, true) end, OnClick)
        end)
        UpdateSoon()
    end

    -- The game does this when a save loads, and when you sit down at or leave a station.
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)

    PinnedCommissions.OnSettingsChanged = UpdateSoon
end

return PinnedCommissions

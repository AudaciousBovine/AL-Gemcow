--[[
    Pinned Commissions
    Adds a pin to the corner of each commission you've accepted. The pinned one stays on
    screen while you're at the ore box, faceting table, workstation or jewellery bench.

    What's on screen is a second copy of the game's own commission card, so it looks the
    same and the game fills it in. One commission can be pinned at a time.

    Its buttons are in a row along the top. Hold the hand to drag it. Each station remembers its own spot, and so
    do the cutting options, Choose Facet Cut and the Gem Case. The arrow folds the card down to
    its title bar.

    What's pinned, whether it's folded and where it goes are saved in card_spots.lua, one folder
    up. Delete that file to start fresh.
]]

local PinnedCommissions = {}

local CARD_CLASS = "/Game/AGCMC/Narrative/Request/WBP_QuestDetail.WBP_QuestDetail_C"
local BUTTON_CLASS = "/Game/AGCMC/UIMisc/WBPs/WBP_GCMCButton.WBP_GCMCButton_C"
local CUTTING_OPTIONS_CLASS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local MENU_CLASS = "/Game/AGCMC/CharacterAndItem/WBP_CharacterWindow.WBP_CharacterWindow_C"
local PRESS_FUNCTION = "OnButtonPressedEvent"
local CLICK_FUNCTION = "OnButtonClickedEvent" -- the full name has a number in it that updates can change
local ICON_FOLDER = "/Game/AGCMC/UIMisc/Texture/"
local PINNED_ICON = "T_UI_Pinned"
local UNPINNED_ICON = "T_UI_Unpinned"
local DRAG_ICON = "T_Icon_Hand"
local FOLD_ICON = "T_TriArrow" -- points up; turned over while the card is folded

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowMatrix"
local SAVE_FILE = modFolder .. "/card_spots.lua"

-- The places the pinned card shows.
local STATIONS = {
    BP_OreStorage_C = true,
    BP_FacetingTable_C = true,
    BP_Workbench_C = true,
    BP_AdornmentWorkbench_C = true,
}

-- The menus where the card stays readable, by the game's own number for each. Other menus blur it.
local GEM_CASE, CHOOSE_CUT = 7, 8

local CARD_VIEW = 4 -- the game's number for how the card looks on the Deeds page
local CARD_WIDTH, MAX_HEIGHT = 400, 737 -- the game's size, plus our row; it shrinks to fit its text
local EDGE_GAP = 20

-- On our card the buttons get a row of their own above the title.
local ROW_BUTTON = 28
local ROW_TOP, ROW_EDGE, ROW_GAP = 15, 10, 4
local ROW_BOTTOM = ROW_TOP + ROW_BUTTON + ROW_GAP -- where the title starts

-- On the game's own cards the pin goes in the corner of the title bar.
local CORNER_BUTTON, CORNER_TOP, CORNER_EDGE = 36, 18, 12
local TITLE_GAP = 32 -- keeps the title clear of the pin; long titles scroll in what's left

local LEFT, RIGHT, TOP = 1, 3, 1 -- the game's numbers for these alignments
local VISIBLE, HIDDEN = 0, 1 -- hidden things don't take up any space

-- Sitting down and clicking are both still happening when we hear about them, so let them finish.
local FRAMES_TO_WAIT = 2

local pinnedId -- which commission is pinned, or nil
local pinnedCard -- our card on screen, or nil
local cardLayer = 0 -- higher layers are drawn on top; the game keeps most screens on 0
local handButton, foldButton -- the hand and the arrow on our card
local folded = false -- whether the card is down to just its title bar
local grab -- while dragging: where on the card the mouse is holding it
local openScreen -- the cutting options, Choose Facet Cut or Gem Case while it's open, or nil
local spots = {} -- where the card was left, for each place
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

-- Adds one of the game's picture buttons to the card, that far from its left or right edge.
local function AddButton(card, icon, side, edge, top, size)
    local button = Make(BUTTON_CLASS, card:GetOwningPlayer())
    button.Text = FText("")
    button.TextWithButton = false -- how the game makes its own picture-only buttons
    button.Texture = Icon(icon) -- set before adding it, because the button reads these as it's drawn

    local box = StaticConstructObject(StaticFindObject("/Script/UMG.SizeBox"), card.WidgetTree)
    box:SetWidthOverride(size)
    box:SetHeightOverride(size)
    box:AddChild(button)

    local slot = card.WBP_GCMCWindow.Border_44:GetContent():AddChildToOverlay(box)
    slot:SetHorizontalAlignment(side)
    slot:SetVerticalAlignment(TOP)
    slot:SetPadding({ Left = edge, Top = top, Right = edge, Bottom = 0 })
    return button, box
end

local function AddPin(card)
    local button, box
    if IsReal(pinnedCard) and card:GetAddress() == pinnedCard:GetAddress() then
        local besideArrow = ROW_EDGE + ROW_BUTTON + ROW_GAP
        button, box = AddButton(card, UNPINNED_ICON, RIGHT, besideArrow, ROW_TOP, ROW_BUTTON)
    else
        button, box = AddButton(card, UNPINNED_ICON, RIGHT, CORNER_EDGE, CORNER_TOP, CORNER_BUTTON)
        card.Marquee_RequestTitle_0.Slot:SetPadding({ Left = TITLE_GAP, Top = 0, Right = TITLE_GAP, Bottom = 0 })
    end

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
    pinnedCard, handButton, foldButton, grab = nil, nil, nil, nil
end

local function LoadSaved()
    local ok, saved = pcall(dofile, SAVE_FILE)
    if not ok or type(saved) ~= "table" then return end
    pinnedId = saved.Pinned
    folded = saved.Folded == true
    spots = saved.Spots or saved -- the first version only had spots in it
end

local function Save()
    local lines = {}
    for place, spot in pairs(spots) do
        table.insert(lines, ("        %s = { X = %d, Y = %d },\n"):format(place, spot.X // 1, spot.Y // 1))
    end
    table.sort(lines)
    local file, problem = io.open(SAVE_FILE, "w")
    if not file then error(problem) end
    file:write("-- The pinned commission, and where its card was left in each place. Delete this file to start fresh.\n",
        "return {\n",
        pinnedId and ("    Pinned = %q,\n"):format(pinnedId) or "",
        ("    Folded = %s,\n"):format(folded),
        "    Spots = {\n", table.concat(lines), "    },\n}\n")
    file:close()
end

local function CurrentPlace(controller)
    return openScreen or controller.Pawn:GetClass():GetFName():ToString()
end

local function LayoutLibrary()
    return StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
end

-- How tall the card is right now, with what's written on it.
local function CardHeight()
    pinnedCard:ForceLayoutPrepass()
    local height = pinnedCard:GetDesiredSize().Y
    return height > 0 and height or MAX_HEIGHT
end

-- Moves the card's top left corner there, but never off the screen.
local function MoveCard(controller, spot)
    local size, scale = LayoutLibrary():GetViewportSize(controller), LayoutLibrary():GetViewportScale(controller)
    local mostX, mostY = size.X / scale - CARD_WIDTH, size.Y / scale - CardHeight()
    spot = spot or { X = mostX - EDGE_GAP, Y = mostY / 2 } -- where it starts: the right side
    spot = {
        X = math.max(0.0, math.min(spot.X, mostX)),
        Y = math.max(0.0, math.min(spot.Y, mostY)),
    }
    pinnedCard:SetPositionInViewport(spot, false)
    return spot
end

local function TextFrame()
    return pinnedCard.WBP_GCMCScrollBox_126:GetParent():GetParent()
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
        pinnedCard:AddToViewport(cardLayer)
        pinnedCard:SetDesiredSizeInViewport({ X = 0, Y = 0 }) -- zero means as big as it needs to be
        pinnedCard.SizeBox_52:ClearHeightOverride()
        pinnedCard.SizeBox_52:ClearMinDesiredHeight()
        pinnedCard.SizeBox_52:SetMaxDesiredHeight(MAX_HEIGHT)
        -- The frame around the text, with the same gap under it as at its sides.
        TextFrame().Slot:SetPadding({ Left = 12, Top = 15, Right = 12, Bottom = 16 })
        -- Everything moves down to make room for the row of buttons.
        pinnedCard.WBP_GCMCWindow.NamedSlot.Slot:SetPadding({ Left = 0, Top = ROW_BOTTOM, Right = 0, Bottom = 0 })
        handButton = AddButton(pinnedCard, DRAG_ICON, LEFT, ROW_EDGE, ROW_TOP, ROW_BUTTON)
        foldButton = AddButton(pinnedCard, FOLD_ICON, RIGHT, ROW_EDGE, ROW_TOP, ROW_BUTTON)
        foldButton.Icon:SetRenderTransformAngle(folded and 180 or 0)
        context.Log("Pinned card shown.")
    end
    pinnedCard:Update(quest, CARD_VIEW)
    pinnedCard:HideButtons(true) -- so Deliver and Abandon can't be clicked from here
    pinnedCard.WBP_GCMCLine_197:SetVisibility(HIDDEN) -- the line above them
    -- Two labels under the frame that only client offers use. They're blank here, but still take up space.
    pinnedCard.Text_OfferState_0:SetVisibility(HIDDEN)
    pinnedCard.Deco_HasDeliverable_0:GetParent():SetVisibility(HIDDEN)
    if folded then
        pinnedCard.HorizontalBox_TimeLimit:SetVisibility(HIDDEN)
        TextFrame():SetVisibility(HIDDEN)
    end
    if not grab then MoveCard(controller, spots[CurrentPlace(controller)]) end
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

    -- Runs once a frame, and only while the hand is held down.
    local function FollowMouse()
        local worked = pcall(function()
            if not (grab and IsReal(pinnedCard) and IsReal(handButton)) then return end
            local controller = pinnedCard:GetOwningPlayer()
            if handButton.Button:IsPressed() then
                local mouse = LayoutLibrary():GetMousePositionOnViewport(controller)
                grab.Spot = MoveCard(controller, { X = mouse.X - grab.X, Y = mouse.Y - grab.Y })
                ExecuteInGameThreadAfterFrames(1, FollowMouse)
                return
            end
            if grab.Spot then
                spots[grab.Place] = grab.Spot
                context.Log("Card spot saved for " .. grab.Place .. ".")
                Attempt("Saving the card's spot", Save)
            end
            grab = nil
        end)
        if not worked then
            grab = nil
            context.Log("Dragging the card didn't work.")
        end
    end

    local function OnPress(button)
        if grab or not (IsReal(handButton) and button:GetAddress() == handButton:GetAddress()) then return end
        local controller = pinnedCard:GetOwningPlayer()
        local mouse = LayoutLibrary():GetMousePositionOnViewport(controller)
        local place = CurrentPlace(controller)
        local corner = MoveCard(controller, spots[place])
        grab = { Place = place, X = mouse.X - corner.X, Y = mouse.Y - corner.Y }
        ExecuteInGameThreadAfterFrames(1, FollowMouse)
    end

    -- On the same layer, whatever opened last is on top. So taking the card off and putting it
    -- back brings it forward.
    local function BringForwardSoon()
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            Attempt("Bringing the card forward", function()
                RemoveCard()
                UpdateCard(context)
            end)
        end)
    end

    local screenBehind -- Choose Facet Cut opens over the cutting options, so remember to go back to them

    local function OnMenuOpened(menu)
        if menu.WindowState ~= GEM_CASE and menu.WindowState ~= CHOOSE_CUT then return end
        screenBehind = openScreen
        openScreen = menu.WindowState == GEM_CASE and "GemCase" or "ChooseFacetCut"
        -- The menu is on a higher layer than the card, so go one above it.
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            Attempt("Finding the menu's layer", function()
                if not IsReal(menu) then return end
                cardLayer = FindFirstOf("GameViewportSubsystem"):GetWidgetSlot(menu).ZOrder + 1
                context.Log("Moving the pinned card to layer " .. cardLayer .. ".")
                RemoveCard()
                UpdateCard(context)
            end)
        end)
    end

    -- Back to the normal layer, so the pause menu and everything else can cover the card again.
    local function OnMenuClosed()
        if cardLayer == 0 then return end
        cardLayer = 0
        openScreen, screenBehind = screenBehind, nil
        BringForwardSoon()
    end

    local function OnCuttingOptionsOpened()
        openScreen = "CuttingOptions"
        BringForwardSoon()
    end

    local function OnCuttingOptionsClosed()
        screenBehind = nil
        if openScreen == "CuttingOptions" then openScreen = nil end
        UpdateSoon()
    end

    local function OnClick(button)
        local address = button:GetAddress()
        if IsReal(foldButton) and foldButton:GetAddress() == address then
            folded = not folded
            Attempt("Saving the fold", Save)
            BringForwardSoon() -- makes the card again, folded or open
            return
        end
        for _, pin in ipairs(pins) do
            if IsReal(pin.Button) and pin.Button:GetAddress() == address then
                pinnedId = pin.Id ~= pinnedId and pin.Id or nil
                context.Log(pinnedId and "Commission pinned." or "Commission unpinned.")
                Attempt("Saving the pin", Save)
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
            Follow(BUTTON_CLASS, function(name) return name:find(PRESS_FUNCTION, 1, true) end, OnPress)
            Follow(CUTTING_OPTIONS_CLASS, function(name) return name == "Construct" end, OnCuttingOptionsOpened)
            Follow(CUTTING_OPTIONS_CLASS, function(name) return name == "CustomDestroy" end, OnCuttingOptionsClosed)
            Follow(MENU_CLASS, function(name) return name == "Construct" end, OnMenuOpened)
            Follow(MENU_CLASS, function(name) return name == "CustomDestroy" end, OnMenuClosed)
        end)
        openScreen, screenBehind, cardLayer = nil, nil, 0
        UpdateSoon()
    end

    LoadSaved()

    -- The game does this when a save loads, and when you sit down at or leave a station.
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)

    PinnedCommissions.OnSettingsChanged = UpdateSoon
end

return PinnedCommissions

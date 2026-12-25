--[[
    Space In Menus
    Two keys press the main button of these menus, for what you're pointing at, or else what you've selected.
    - Space: starts work on an ore in the ore box, takes out, repairs and crafts tools, opens the list of what
      you can deliver at the hatch, and presses Continue in dialogue. It never picks an answer.
      At an ore seller, it inspects an ore, then puts it back.
      Hold it to unlock an ability, a shop upgrade, a tool upgrade or a display cabinet.
    - Shift + Space: delivers, sells, buys, and enjoys an indulgence at the tea table. These need Shift so you
      can't use something up by accident.

    It only does what's listed here. It presses the game's own button, so anything greyed out stays that way.
]]

local Busy = require("Framework.Busy")
local Conversation = require("Framework.Conversation")
local Hold = require("Framework.Hold")
local Keys = require("Framework.Keys")
local OreCard = require("Framework.OreCard")
local Pieces = require("Framework.Pieces")
local Press = require("Framework.Press")
local Seats = require("Framework.Seats")

local SpaceInMenus = {}

local IsReal, IsShowing = Pieces.IsReal, Pieces.IsShowing
local CONTROLLER_CLASS, ORE_BOX_CLASS = "BP_GCMCPlayerController_C", "BP_OreStorage_C"
local DESK_CLASS, ORE_CLASS = "BP_ReceptionTable_C", "BP_VoxelWorldCtl_C"
local INSPECTED_CARD = 6 -- the game's number for the card of an ore you're inspecting
local USING_TOOL = 4 -- and for what your hands are doing
local HOW_MANY_CLASS = "WBP_InventoryNumControl_C"
local MENU_CLASS, ROW_CLASS, QUESTS_CLASS = "WBP_CharacterWindow_C", "WBP_ItemLine_C", "BP_QuestSubsystem_C"

-- The game's numbers for why the ore box is open, and the button for each. Careful ones need Shift.
local ORE_BOX_BUTTONS = {
    [0] = { What = "Starting work on the ore", Button = "Button_StartProcess" },
    [1] = { What = "Selling the ore", Button = "Button_Sell", Careful = true },
    [2] = { What = "Delivering the ore", Button = "Button_Deliver", Careful = true },
    [5] = { What = "Starting to facet the ore", Button = "Button_StartFacet" },
}

-- And for the menus with a list of items. Crafting can have a second button, for making several, so it uses the first.
local ITEM_MENUS = {
    [1] = { What = "Taking out the tool" },
    [2] = { What = "Buying the item", Careful = true },
    [3] = { What = "Repairing the tool" },
    [5] = { What = "Crafting the item", UseFirst = true },
    [9] = { What = "Selling the item", Careful = true },
    [10] = { What = "Enjoying the indulgence", Careful = true },
    [13] = { What = "Delivering the item", Careful = true },
}

-- The ones you hold down to unlock: an ability, a shop upgrade and a tool upgrade.
-- Each with the name of what counts how long it's been held.
local HOLD_CLASSES = {
    WBP_Talent_C = "LearnHoldProgress",
    WBP_HouseUpgradeFieldUnit_C = "UpgradeHoldProgress",
    WBP_ToolUpgradeUnit_C = "UpgradeHoldProgress",
}
local HOLD_KEY = "SpaceBar" -- the game's name for it
local SECONDS_TO_HOLD = 1
local LINE_MATERIAL = "/Game/AGCMC/OreAndGem/FacetTable/Assets/MI_UIProgress_Upgrade"
local LINE_HEIGHT, LINE_EDGES = 3, { Left = 3, Top = 0, Right = 3, Bottom = 3 } -- the same as the game's
local CANT_SEE_SPACE = "The game couldn't see Space being held here. It should next time."
local FRAMES_BETWEEN_TRIES, FRAMES_TO_PREPARE = 5, 600
local CABINET_UNLOCK_STEP = "BndEvt__BP_DisplayCabinetCtl_CabinetRuntime_K2Node_ComponentBoundEvent_1"
    .. "_DisplayCabinetSimpleEvent__DelegateSignature"
local CABINET_CLASS = "^BP_DisplayCabinetCtl" -- how every cabinet's name starts

local MOST_FRAMES = 90 -- how long to wait for a button to show up
local FRAMES_TO_FILL_IN = 3 -- for the menu to show the item that was just picked

local isBusy = false

-- Runs the check each frame until it gives back true, or time runs out. Only one of these runs at a time.
local function Wait(context, what, check, onTimeUp)
    isBusy = true
    local framesLeft = MOST_FRAMES
    local function Again()
        ExecuteInGameThreadAfterFrames(1, function()
            local worked, result = pcall(check)
            framesLeft = framesLeft - 1
            if worked and not result and framesLeft > 0 then return Again() end
            isBusy = false
            if not worked then
                context.Log(what .. " didn't work: " .. tostring(result))
            elseif not result then
                context.Log(what .. " isn't possible right now.")
                if onTimeUp then pcall(onTimeUp) end
            end
        end)
    end
    Again()
end

-- The game presses the button you last clicked when you press Space, so pressing it too would do it twice.
local function PressOnce(button)
    if IsReal(button) and button.Button:HasKeyboardFocus() then return true end
    return Press(button)
end

-- Ore box ------------------------------------------------------------------------

local function IsPointedAt(box, ore)
    local current = box.CastingVoxelWorldCtl
    return IsReal(ore) and IsReal(current) and current:GetAddress() == ore:GetAddress()
end

-- Holding Shift makes the game's clicks do things right away. This only wants to pick the ore, so it's turned off.
local function StopQuickClicks(box)
    if box.InShiftQuick then box:On_CancelShiftQuick_Event() end
    return not box.InShiftQuick
end

local function UseOreBox(context, box, isCareful)
    local action = ORE_BOX_BUTTONS[box.StorageState]
    if not action or (action.Careful or false) ~= isCareful then return end
    -- A click does something else in these.
    if box.bQuickDiscardMode or box.InManualIgnoreArrange or box.bOreInspectionActive or box.InDrag then return end

    local function Card()
        local card = box["WBP Storage Click Ore"]
        return OreCard.IsOpen(card) and card or nil
    end

    local card, pointedAt = Card(), box.CastingVoxelWorldCtl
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
    Wait(context, action.What, function()
        if isPressed then
            isPressed = false
            box:LMBReleased()
            -- The game sends a click after letting go.
            if StopQuickClicks(box) and IsPointedAt(box, pointedAt) then box:LMBClicked() end
            return false
        end
        card = Card()
        if not card then return false end
        if isNew then
            if card["Voxel World Ctl"]:GetAddress() ~= pointedAt:GetAddress() then return false end
            OreCard.Hide(card)
        end
        if not card.EnabledInteraction or not PressOnce(card[action.Button]) then return false end
        context.Log(action.What .. (isNew and ", the one you're pointing at." or "."))
        return true
    end, function()
        if isNew and IsReal(box) and Card() then box:ClearClick() end
    end)
end

-- Ore seller --------------------------------------------------------------------------

-- The ore under the mouse. What the game finds can be a part of it, so this looks at what it's attached to.
local function OrePointedAt(desk)
    local thing = desk.TraceTarget
    for _ = 1, 3 do
        if not (thing and IsReal(thing)) then return nil end
        if thing:GetClass():GetFName():ToString() == ORE_CLASS then return thing end
        thing = thing:GetAttachParentActor()
    end
    return nil
end

-- Space inspects a seller's ore, or puts back the one you're inspecting. The careful key buys it. Gives back
-- whether there was an ore to do that with.
local function UseOreSeller(context, desk, isCareful)
    local hands, inspected = desk.ToolHandling, desk.InspectedOre
    local isInspecting = IsReal(inspected)
    local ore = isInspecting and inspected or OrePointedAt(desk)

    local function Card()
        if OreCard.IsOpen(hands.OreInfoCard) then return hands.OreInfoCard end
        return OreCard.IsOpen(desk.WBP_InfoClickOre) and desk.WBP_InfoClickOre or nil
    end
    local function IsFor(card, wanted)
        local shown = card and card["Voxel World Ctl"]
        return shown and IsReal(shown) and IsReal(wanted) and shown:GetAddress() == wanted:GetAddress()
    end

    local picked = Card()
    if not ore and picked and picked.EnabledInteraction then ore = picked["Voxel World Ctl"] end
    if not (ore and IsReal(ore)) or not (isInspecting or ore.AsGood) then return false end
    if isCareful and not ore.AsGood then return false end

    local button = isCareful and "Button_Buy" or isInspecting and "Button_PlaceBack" or "Button_StartInspect"
    local what = isCareful and "Buying the ore" or isInspecting and "Putting the ore back" or "Inspecting the ore"
    local isNew = not (IsFor(picked, ore) and picked.EnabledInteraction)
    local step = isNew and (isInspecting and "open" or "press") or "wait"
    Wait(context, what, function()
        -- With Shift held, the game's own click can buy it right away.
        if isCareful and not (IsReal(ore) and ore.AsGood) then
            context.Log("Bought the ore.")
            return true
        end
        if step == "open" then
            if hands:GetState() == USING_TOOL then return false end
            hands:ShowOreInfoCard(ore, INSPECTED_CARD)
            step = "wait"
        elseif step == "press" then
            desk:OnLMBPressed_Event()
            step = "click"
            return false
        elseif step == "click" then
            desk:OnLMBReleased_Event()
            desk:OnLMBClicked_Event()
            step = "wait"
            return false
        end
        local card = Card()
        if not IsFor(card, ore) then return false end
        if isNew then OreCard.Hide(card) end
        if not card.EnabledInteraction or not PressOnce(card[button]) then return false end
        context.Log(what .. ".")
        return true
    end, function()
        if isNew and Card() then hands:CloseOreInfoCard() end
    end)
    return true
end

-- Menus with a list of items -------------------------------------------------------

local function OpenItemMenu()
    for _, menu in ipairs(FindAllOf(MENU_CLASS) or {}) do
        if IsReal(menu) and menu:IsInViewport() and not menu.InDestroy then return menu end
    end
    return nil
end

local function RowPointedAt()
    for _, row in ipairs(FindAllOf(ROW_CLASS) or {}) do
        if IsReal(row) and IsReal(row.WBP_Button) and row.WBP_Button.Button:IsHovered() then return row end
    end
    return nil
end

-- The buttons under the item's details, only the ones you can see.
local function ItemButtons(page)
    local buttons, box = {}, page.VerticalBox_ItemButtons
    for i = 0, box:GetChildrenCount() - 1 do
        local holder = box:GetChildAt(i) -- the game puts each button inside another piece
        local button = IsReal(holder) and holder:IsVisible() and holder.WBP_Button
        if button and IsReal(button) and button:IsVisible() then buttons[#buttons + 1] = button end
    end
    return buttons
end

-- The window that asks how many to buy, sell or craft.
local function HowManyWindow()
    for _, window in ipairs(FindAllOf(HOW_MANY_CLASS) or {}) do
        if IsShowing(window) then return window end
    end
    return nil
end

local function UseItemMenu(context, menu, isCareful)
    local action, page = ITEM_MENUS[menu.WindowState], menu.Page_Inventory
    if not action or (action.Careful or false) ~= isCareful or not IsReal(page) then return end
    local what = action.What

    local howMany = HowManyWindow()
    if howMany then
        if PressOnce(howMany.Button_Num_Confirm) then context.Log(what .. ", confirmed how many.") end
        return
    end

    local row = RowPointedAt()
    local framesToWait = 0
    if row and row.SpawnIndex ~= page.ItemLineIndex_Selected then
        PressOnce(row.WBP_Button)
        framesToWait = FRAMES_TO_FILL_IN
    end
    local hasLogged = false
    Wait(context, what, function()
        framesToWait = framesToWait - 1
        if framesToWait > 0 then return false end
        local buttons = ItemButtons(page)
        if #buttons == 1 or (#buttons > 1 and action.UseFirst) then
            if not PressOnce(buttons[1]) then return false end
            context.Log(what .. ".")
            return true
        end
        -- More than one means it can't be sure which is right, so it presses none of them.
        if #buttons > 1 and not hasLogged then
            hasLogged = true
            for _, button in ipairs(buttons) do context.Log("A button here: " .. button.Text:ToString()) end
        end
        return false
    end)
end

-- Delivery hatch ---------------------------------------------------------------------

local function UseHatch(context, controller)
    local quests = FindFirstOf(QUESTS_CLASS)
    local card = IsReal(quests) and quests.currentWBP_QuestDetail
    if not controller.bShowMouseCursor or not (card and IsShowing(card)) then return end
    if not card.SizeBox_Deliver:IsVisible() then return end
    context.Log(PressOnce(card.Button_Deliver) and "Pressed Deliver." or "Deliver can't be pressed right now.")
end

-- Hold to unlock ----------------------------------------------------------------------

-- The line that fills along the bottom of the button. The game keeps setting its own back to empty when the mouse
-- isn't holding it, so this puts one just like it in the same place. Gives back the line and what fills it.
local cabinetLines = {} -- for each unlock window, by its address
local function CabinetLine(window)
    local known = cabinetLines[window:GetAddress()]
    if known and IsReal(known.Line) and IsReal(known.Material) then return known.Line, known.Material end
    local onButton = window.HoldProgressImage:GetParent():GetParent()
    local line = Pieces.Plain("Image", window)
    line:SetBrushFromMaterial(Pieces.Load(LINE_MATERIAL))
    local material = line:GetDynamicMaterial()
    material:SetScalarParameterValue(FName("UpperBound"), 0) -- empty
    line:SetVisibility(Pieces.CLICK_THROUGH)
    Pieces.Layer(onButton, Pieces.InBox(window, line, nil, LINE_HEIGHT), Pieces.FILL, Pieces.DOWN, LINE_EDGES)
    cabinetLines[window:GetAddress()] = { Line = line, Material = material }
    return line, material
end

-- A new line takes a moment to show up, so it's made when you sit down at a locked cabinet, not on your first press.
-- The cabinet's window opens a little after that, so this tries for a while.
local function PrepareCabinet(framesLeft)
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_TRIES, function()
        local worked, isDone = pcall(function()
            local controller = FindFirstOf(CONTROLLER_CLASS)
            local seat = IsReal(controller) and controller.Pawn
            if not (seat and IsReal(seat)) or not seat:GetClass():GetFName():ToString():find(CABINET_CLASS) then
                return true
            end
            if seat.Unlocked or not IsReal(seat.CabinetRuntime) then return true end
            local window = seat.CabinetRuntime.UnlockWidget
            if not (IsReal(window) and IsReal(window.HoldProgressImage)) then return false end
            CabinetLine(window)
            return true
        end)
        if worked and not isDone and framesLeft > 0 then PrepareCabinet(framesLeft - FRAMES_BETWEEN_TRIES) end
    end)
end

-- The cabinet's button is asked in a way Lua can't answer, so this fills its bar and then runs the same step the
-- game does when it's full. That step takes the payment.
local function HoldCabinet(context, owner)
    local cabinet = owner.CabinetRuntime
    if not IsReal(cabinet) then
        context.Log("This cabinet has no unlock step.")
        return
    end
    if not cabinet.Affordable then
        context.Log("The cabinet can't be unlocked yet.")
        return
    end
    local line, material
    local drew, problemDrawing = pcall(function() line, material = CabinetLine(cabinet.UnlockWidget) end)
    if not drew then context.Log("Drawing the line didn't work: " .. tostring(problemDrawing)) end
    local function ShowProgress(amount)
        if not (drew and IsReal(line) and IsReal(material)) then return end
        material:SetScalarParameterValue(FName("UpperBound"), amount)
    end
    local isHolding = Hold.Key(HOLD_KEY, function(seconds)
        if owner.Unlocked then return true end
        ShowProgress(math.min(seconds / SECONDS_TO_HOLD, 1))
        if seconds < SECONDS_TO_HOLD then return false end
        if cabinet.Affordable then
            context.Log("Unlocking the cabinet.")
            owner[CABINET_UNLOCK_STEP](owner)
        end
        return true
    end, function(seconds, problem)
        ShowProgress(0)
        context.Log(("Held for %.1f seconds at the cabinet.%s"):format(seconds, problem and " " .. problem or ""))
    end)
    context.Log(isHolding and "Holding to unlock the cabinet." or CANT_SEE_SPACE)
end

-- Gives back whether there was one to hold.
local function HoldToUnlock(context, seat)
    -- A locked cabinet has just the one button, so you don't have to point at it.
    if IsReal(seat) and seat:GetClass():GetFName():ToString():find(CABINET_CLASS) and not seat.Unlocked then
        HoldCabinet(context, seat)
        return true
    end
    for class, progress in pairs(HOLD_CLASSES) do
        for _, unit in ipairs(FindAllOf(class) or {}) do
            local button = IsReal(unit) and IsReal(unit.WBP_GCMCButton) and unit.WBP_GCMCButton.Button
            if button and IsReal(button) and button:IsHovered() then
                local isHolding = Hold.Button(button, HOLD_KEY, function(seconds)
                    context.Log(("Held for %.1f seconds; the game counted %s."):format(seconds,
                        IsReal(unit) and tostring(unit[progress]) or "nothing"))
                end)
                context.Log(isHolding and "Holding to unlock." or CANT_SEE_SPACE)
                return true
            end
        end
    end
    return false
end

-- Dialogue ----------------------------------------------------------------------------

-- Gives back whether there was a Continue to press.
local function PressContinue(context)
    local button = Conversation.ContinueButton()
    if not button or not PressOnce(button) then return false end
    context.Log("Pressed Continue.")
    return true
end

local function OnKey(context, isCareful)
    if isBusy or not context.Active() then return end
    local controller = FindFirstOf(CONTROLLER_CLASS)
    if not IsReal(controller) then return end

    if not isCareful and not Busy(controller, true) and HoldToUnlock(context, controller.Pawn) then return end
    local menu = OpenItemMenu()
    if menu then
        if ITEM_MENUS[menu.WindowState] then
            local reason = Busy(controller, true)
            if reason then
                context.Log("Not doing anything in the menu, because " .. reason .. ".")
                return
            end
            UseItemMenu(context, menu, isCareful)
        end
        return
    end
    if Busy(controller) then return end
    if not isCareful and PressContinue(context) then return end

    local seat = controller.Pawn
    local class = IsReal(seat) and seat:GetClass():GetFName():ToString()
    if class == DESK_CLASS and UseOreSeller(context, seat, isCareful) then return end
    if class == ORE_BOX_CLASS then
        UseOreBox(context, seat, isCareful)
    elseif not isCareful then
        UseHatch(context, controller)
    end
end

function SpaceInMenus.Start(context)
    local settings = context.Active() or {}
    local function Listen(name, default, isCareful)
        Keys.Listen(context, "Space in menus", name, default, function()
            -- A frame after Store Ore, so one press can't take an ore out and store it again.
            ExecuteInGameThreadAfterFrames(1, function()
                local worked, problem = pcall(OnKey, context, isCareful)
                if not worked then context.Log("Space in menus didn't work: " .. tostring(problem)) end
            end)
        end)
    end
    Seats.Follow(function()
        if context.Active() then PrepareCabinet(FRAMES_TO_PREPARE) end
    end)
    Listen(settings.Key, "SPACE", false)
    Listen(settings.CarefulKey, "SHIFT+SPACE", true)
end

return SpaceInMenus

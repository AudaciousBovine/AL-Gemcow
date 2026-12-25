--[[
    Get Up Exits More
    When a screen on the Get Up list is open, Get Up closes it by running
    the game's own Escape action.

    At a bench, the game stands you up even while the radio, calendar or waiting
    time is open. It already avoids that for the toolbox, using the bench's own
    "can't get up" list. This adds an entry to that list while one of the three is
    open, so Get Up only closes the screen. See "Staying seated" below.

    Faceting is different, because its steps are seats and not menus. There, Get Up,
    Escape and the leave button go back one step: from the options to the ore box, and
    from the ore box to the table. See "Going back while faceting" below.
    The game never told Escape what to do on those two, so it opened the pause menu. This
    fills that in, by signing both up with the game. See "What Escape does" below.

    In dialogue, it leaves the conversation if you're allowed to.

    There are two ways in, and no timers:
      1. The game's Get Up action.
      2. The key Get Up is set to in the game's settings, because the game
         doesn't send the action from screens you open while standing.
]]

local Conversation = require("Framework.Conversation")
local Press = require("Framework.Press")
local Seats = require("Framework.Seats")

local GetUpExitsMore = {}

local CONTROLLER_CLASS = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"
local CHARACTER_CLASS = "BP_GCMCCharacter_C"
local TABLE_NAME = "BP_FacetingTable_C"
local ESC_LIBRARY = "/Script/GCMC.Default__EscInteractionLibrary"
local TABLE_CLASS = "/Game/AGCMC/WorkPawns/BP_FacetingTable.BP_FacetingTable_C"
local OPTIONS_CLASS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local GET_UP_ACTION = "/Game/AGCMC/Input/InputActions/IA_LeaveWorkPawn.IA_LeaveWorkPawn"

-- The full name ends in a number that can change with game updates, so only the start is matched.
local GET_UP_FUNCTION = "InpActEvt_IA_LeaveWorkPawn"
local LEAVE_CLICK = "BndEvt__UI_WorkPawn_WBP_Button_" -- the on-screen leave button

local DEFAULT_KEY = "S" -- the game's default, used until the real setting has been read

-- Keys whose name in the game differs from their name in UE4SS.
local KEY_NAMES = {
    SpaceBar = "SPACE", BackSpace = "BACKSPACE", Enter = "RETURN",
    LeftShift = "LEFT_SHIFT", RightShift = "RIGHT_SHIFT",
    LeftControl = "LEFT_CONTROL", RightControl = "RIGHT_CONTROL",
    MiddleMouseButton = "MIDDLE_MOUSE_BUTTON",
    ThumbMouseButton = "XBUTTON_ONE", ThumbMouseButton2 = "XBUTTON_TWO",
}

local TEXT_BOXES = { "EditableText", "EditableTextBox", "MultiLineEditableText", "MultiLineEditableTextBox" }

-- Both ways in can hear the same press. A second one this soon after closing a screen is ignored,
-- or it would act like a second Escape and open the pause menu.
local SAME_PRESS_SECONDS = 0.4

-- The three screens the game forgets about at a bench.
local SEAT_SCREENS = {
    WBP_Radio_C = "/Game/AGCMC/THESHOP/MiscInteractives/Radio/WBP_Radio.WBP_Radio_C",
    WBP_Log_C = "/Game/AGCMC/WorkPawns/Bed/WBP_Log.WBP_Log_C",
    WBP_TimeProceed_C = "/Game/AGCMC/TimeAndEnvironment/Assets/WBP_TimeProceed.WBP_TimeProceed_C",
}
local SEAT_ENTRY = "GemcowMatrix_GetUpExitsMore"

-- The key can reach the script before the game has dealt with it. Waiting this many frames lets
-- the game go first, while the screen is still open, so it keeps you seated where it normally would.
local FRAMES_TO_WAIT = 2

local lastClose = -math.huge
local hooked = {}
local seatList -- the bench list our entry is on, or nil
local shownButtons = {} -- the seat screens whose leave button we showed
local escapeScreen -- the screen we signed up for Escape, or nil
local currentKey
local listeningTo = {}

local function Try(fn)
    local ok, result = pcall(fn)
    if ok then return result end
    return nil
end

-- Finds a function on one of the game's classes by the start of its name.
local function FindFunction(class, nameStart)
    if not (class and class:IsValid()) then return nil end
    local found
    class:ForEachFunction(function(fn)
        if fn:GetFName():ToString():sub(1, #nameStart) == nameStart then found = fn end
    end)
    return found
end

-- Runs the callback whenever that function runs. Safe to call again; it only connects once.
local function Follow(class, nameStart, callback)
    local fn = FindFunction(class, nameStart)
    if not fn then return end
    local path = fn:GetFullName():match("^%S+%s+(.+)$")
    if hooked[path] == fn:GetAddress() then return end
    RegisterHook(path, callback)
    hooked[path] = fn:GetAddress()
end

local function IsTyping()
    for _, class in ipairs(TEXT_BOXES) do
        for _, box in ipairs(FindAllOf(class) or {}) do
            if Try(function() return box:HasKeyboardFocus() or box:HasFocusedDescendants() end) then
                return true
            end
        end
    end
    return false
end

local function Matches(screen, widget)
    return (screen.State == nil or screen.State == Try(function() return widget.WindowState end))
        and (screen.Page == nil or screen.Page == Try(function() return widget.CharacterWindowField end))
end

-- Looks only for the windows named on the list.
local function FindListedScreen(screens)
    local open = {}
    for _, screen in ipairs(screens) do
        if screen.Allow and screen.Window then
            if not open[screen.Window] then
                open[screen.Window] = {}
                for _, widget in ipairs(FindAllOf(screen.Window) or {}) do
                    if Try(function() return widget:IsValid() and widget:IsInViewport() end) then
                        table.insert(open[screen.Window], widget)
                    end
                end
            end
            for _, widget in ipairs(open[screen.Window]) do
                if Matches(screen, widget) then return widget, screen end
            end
        end
    end
    return nil
end

-- Staying seated ---------------------------------------------------------------
-- Our entry must never be left behind, so it is cleared when:
--   the screen closes, Get Up is pressed with nothing open that needs it, one of them
--   opens again, you sit down or leave a bench, faceting moves on to another step, or
--   the settings are reloaded.

local function ClearSeat()
    local screen = escapeScreen
    escapeScreen = nil
    if screen and screen:IsValid() then
        StaticFindObject(ESC_LIBRARY):UnregisterEscWindow(FindFirstOf("BP_GCMCPlayerController_C"), screen)
    end

    local list = seatList
    seatList = nil
    if list and list:IsValid() then list:RemoveFlag(SEAT_ENTRY) end
end

-- Sitting down swaps what you control from your character to the bench itself.
-- Returns that bench, or nil when standing.
local function CurrentBench()
    local controller = FindFirstOf("BP_GCMCPlayerController_C")
    local pawn = controller and controller:IsValid() and controller.Pawn
    if not (pawn and pawn:IsValid()) then return nil end
    if pawn:GetClass():GetFName():ToString() == CHARACTER_CLASS then return nil end
    return pawn
end

local function AddToLeaveList(bench)
    local list = bench.Flags_ForbidLeave
    if not (list and list:IsValid()) then return false end
    seatList = list
    list:AddFlag(SEAT_ENTRY)
    return true
end

local function KeepSeated(context, window)
    ClearSeat()
    local settings = context.Active()
    if not settings then return end

    local allowed = false
    for _, screen in ipairs(settings.Screens or {}) do
        if screen.Window == window and screen.Allow then allowed = true end
    end
    if not allowed then return end

    local bench = CurrentBench()
    if bench and AddToLeaveList(bench) then
        context.Log("Staying seated while " .. window .. " is open.")
    end
end

local function SeatScreenOpen()
    for window in pairs(SEAT_SCREENS) do
        for _, widget in ipairs(FindAllOf(window) or {}) do
            if Try(function() return widget:IsValid() and widget:IsInViewport() end) then return true end
        end
    end
    return false
end

-- Going back while faceting ----------------------------------------------------
-- Start Faceting seats you at the ore box, which remembers the table to return to.
-- Getting up normally counts as cancelling and stands you up. Cancelling first and then
-- leaving takes you back to the table, the same way picking an ore does.
-- On the options screen, going back presses the game's own Choose Another Raw Stone.

local STONE_SELECTED = 2 -- the table's state while the options screen is up

local function ClassName(object)
    return object:GetClass():GetFName():ToString()
end

-- Returns the ore box and the table waiting for an ore, or nil if you're not picking one.
local function OrePick()
    local box = CurrentBench()
    local facetingTable = box and box.WorkPawnReturnTo
    if not (facetingTable and facetingTable:IsValid()) then return nil end
    if ClassName(facetingTable) ~= TABLE_NAME or not facetingTable.bAwaitingOreSelection then return nil end
    return box, facetingTable
end

-- Returns the table if you're sitting at it with an ore chosen, or nil.
local function OptionsTable()
    local bench = CurrentBench()
    if not bench or ClassName(bench) ~= TABLE_NAME or bench.State ~= STONE_SELECTED then return nil end
    return bench
end

local function StepAllowed(context, step)
    local settings = context.Active()
    for _, screen in ipairs(settings and settings.Screens or {}) do
        if screen.Station == step and screen.Allow then return true end
    end
    return false
end

local function IsOnScreen(window)
    for _, widget in ipairs(FindAllOf(window) or {}) do
        if Try(function() return widget:IsValid() and widget:IsInViewport() end) then return true end
    end
    return false
end

-- What Escape does: the game keeps a list of open screens, each with a function Escape runs.
-- The two faceting steps aren't on that list, so sign them up.
local OnGetUp -- defined further down

-- The game hides the leave button while you're on the "can't get up" list, and refuses its click.
-- Here it still has a job, so clicking it goes back a step, and whenever the game hides it, it's shown again.
local function ShowLeaveButton(seatScreen)
    shownButtons[seatScreen:GetAddress()] = seatScreen
    seatScreen:ShowOrHide_Button(true)
end

-- Showing a button while its seat is being left can stop the game removing it, so once you've
-- moved to another seat or stood up, remove any that are still on screen.
local function RemoveOldLeaveButtons(context)
    local bench = CurrentBench()
    local current = bench and bench.UI_WorkPawn
    local currentAddress = current and current:IsValid() and current:GetAddress()
    for address, seatScreen in pairs(shownButtons) do
        if address ~= currentAddress then
            shownButtons[address] = nil
            if seatScreen:IsValid() and seatScreen:IsInViewport() then
                seatScreen:RemoveFromParent()
                context.Log("Removed the leave button from the seat you left.")
            end
        end
    end
end

local function FollowLeaveButton(context)
    local bench = CurrentBench()
    local seatScreen = bench and bench.UI_WorkPawn
    if not (seatScreen and seatScreen:IsValid()) then return nil end

    Follow(seatScreen:GetClass(), LEAVE_CLICK, function()
        local worked, problem = pcall(OnGetUp, context)
        if not worked then context.Log("The leave button didn't work: " .. tostring(problem)) end
    end)
    Follow(seatScreen:GetClass(), "ShowOrHide_Button", function(hidden, show)
        local worked, problem = pcall(function()
            if show:get() or not seatList or not (OrePick() or OptionsTable()) then return end
            context.Log("The game hid the leave button, so showing it again.")
            ShowLeaveButton(hidden:get())
        end)
        if not worked then context.Log("Showing the leave button didn't work: " .. tostring(problem)) end
    end)
    return seatScreen
end

local function SignUpForEscape(context)
    if escapeScreen or not seatList then return end
    local seatScreen = FollowLeaveButton(context)
    if seatScreen and seatScreen:IsInViewport() then ShowLeaveButton(seatScreen) end

    local screen, owner, action
    local box = OrePick()
    local optionsTable = not box and OptionsTable()
    if box then
        screen = box.UI_WorkPawn
        local click = screen and screen:IsValid() and FindFunction(screen:GetClass(), LEAVE_CLICK)
        owner, action = screen, click and click:GetFName():ToString()
    elseif optionsTable then
        screen = optionsTable.WBP_Facet_SelectMethod
        owner, action = optionsTable, "On_ClickButton_SelectOtherOre_Event"
    end
    -- The table keeps its last options screen until the new one appears, so check it's really showing.
    if not (screen and screen:IsValid() and screen:IsInViewport() and action) then
        context.Log("The screen isn't up yet, so Escape wasn't set.")
        return
    end

    local library = StaticFindObject(ESC_LIBRARY)
    local controller = FindFirstOf("BP_GCMCPlayerController_C")
    library:RegisterEscWindow(controller, screen, { Object = owner, FunctionName = FName(action) })
    escapeScreen = screen
    local list = Try(function() return library:DescribeEscStack(controller):ToString() end)
    context.Log("Escape now runs " .. action .. ". Escape list: " .. tostring(list))
end

-- Screens are still being put up when their triggers run, so give them a moment.
local function Soon(context, action)
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        local worked, problem = pcall(action, context)
        if not worked then context.Log("Setting up a screen didn't work: " .. tostring(problem)) end
    end)
end

local function KeepSeatedWhileFaceting(context)
    local bench = StepAllowed(context, "OrePick") and OrePick()
        or StepAllowed(context, "FacetOptions") and OptionsTable()
    if not bench then return end
    ClearSeat()
    FollowLeaveButton(context) -- before joining the list, so it catches the game hiding the button
    if not AddToLeaveList(bench) then return end
    context.Log("Staying seated while faceting.")
    Soon(context, SignUpForEscape)
end

-- The table moved to another step. Only the options screen needs our entry there.
local function OnTableStep(context)
    local bench = CurrentBench()
    if not bench or ClassName(bench) ~= TABLE_NAME then return end
    if bench.State == STONE_SELECTED then KeepSeatedWhileFaceting(context) else ClearSeat() end
end

-- True while the commissions panel is open to compare against the ore you're about to facet.
local function IsComparing()
    local quests = FindFirstOf("BP_QuestSubsystem_C")
    return Try(function() return quests:IsValid() and quests.bProductionReference end) == true
end

-- Returns true if it took you back a step.
local function GoBack(context)
    if os.clock() - lastClose < SAME_PRESS_SECONDS then return false end

    -- Comparing commissions is a panel over the options, so only close the panel.
    if IsComparing() then
        if not StepAllowed(context, "CompareCommissions") then return false end
        lastClose = os.clock()
        context.Log("Closing Compare commissions.")
        StaticFindObject(ESC_LIBRARY):RouteEsc(FindFirstOf("BP_GCMCPlayerController_C"))
        return true
    end

    local box, waitingTable = OrePick()
    if box and not StepAllowed(context, "OrePick") then box = nil end
    -- Choosing a cut opens the shared window over the options. That isn't a step back.
    local optionsTable = not box and StepAllowed(context, "FacetOptions")
        and not IsOnScreen("WBP_CharacterWindow_C") and OptionsTable() or nil
    if not box and not optionsTable then return false end

    lastClose = os.clock()
    ClearSeat()

    if box then
        context.Log("Going back to the faceting table.")
        waitingTable:CancelPendingOreSelection(box, {})
        box:LeaveWorkPawn(false)
    else
        context.Log("Going back to the ore box.")
        optionsTable:On_ClickButton_SelectOtherOre_Event()
    end
    return true
end

-- Closing screens --------------------------------------------------------------

-- A menu that's closing doesn't count.
local function IsMenuOpen()
    for _, menu in ipairs(FindAllOf("WBP_CharacterWindow_C") or {}) do
        if Try(function() return menu:IsValid() and menu:IsInViewport() and not menu.InDestroy end) then return true end
    end
    return false
end

-- Returns true if you're in a conversation, whether or not it could be left.
local function LeaveConversation(context)
    local window = StepAllowed(context, "Dialogue") and Conversation.Window()
    if not window then return false end
    -- Something else is open on top of it, so that goes first.
    if window.bResumeAfterRequestPanel or IsMenuOpen() then
        context.Log("Not leaving the conversation, because something is open over it.")
        return false
    end
    local button = Conversation.EndButton()
    if button and Press(button) then
        lastClose = os.clock()
        context.Log("Left the conversation.")
    else
        context.Log("This conversation can't be left right now.")
    end
    return true
end

OnGetUp = function(context)
    if os.clock() - lastClose < SAME_PRESS_SECONDS then return end
    if LeaveConversation(context) or GoBack(context) then return end
    if seatList and not SeatScreenOpen() and not OrePick() and not OptionsTable() then
        ClearSeat()
        context.Log("Cleared a leftover seat entry.")
    end

    local settings = context.Active()
    if not settings then return end

    local widget, screen = FindListedScreen(settings.Screens or {})
    if not widget then return end
    if IsTyping() then
        context.Log("Get Up ignored while typing.")
        return
    end

    local library = StaticFindObject(ESC_LIBRARY)
    if not (library and library:IsValid()) then
        context.Log("The game's Escape action wasn't found. A game update may have moved it.")
        return
    end

    lastClose = os.clock()
    context.Log("Closing " .. screen.Name .. ".")
    library:RouteEsc(widget)
end

-- Reads which key Get Up is set to in the game. Returns nil if it can't be read right now.
local function ReadGetUpKey()
    local input = FindFirstOf("EnhancedInputLocalPlayerSubsystem")
    local action = StaticFindObject(GET_UP_ACTION)
    if not (input and input:IsValid() and action and action:IsValid()) then return nil end

    for _, key in ipairs(input:QueryKeysMappedToAction(action) or {}) do
        local name = Try(function() return key.KeyName:ToString() end)
            or Try(function() return key:get().KeyName:ToString() end)
        name = name and (KEY_NAMES[name] or name:upper())
        if name and Key[name] then return name end
    end
    return nil
end

function GetUpExitsMore.Start(context)
    local function Attempt(what, fn)
        local ok, err = pcall(fn)
        if not ok then context.Log(what .. " didn't work: " .. tostring(err)) end
    end

    local function GetUp()
        Attempt("Closing a screen", function() OnGetUp(context) end)
    end

    local function ListenForKey()
        local name = ReadGetUpKey() or currentKey or DEFAULT_KEY
        if name == currentKey then return end
        currentKey = name
        context.Log("Get Up key is " .. name .. ".")
        if listeningTo[name] then return end
        listeningTo[name] = true
        RegisterKeyBind(Key[name], function()
            if name == currentKey then ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, GetUp) end
        end)
    end

    local function FollowSeatScreens()
        for window, path in pairs(SEAT_SCREENS) do
            Follow(StaticFindObject(path), "Construct", function()
                Attempt("Staying seated", function() KeepSeated(context, window) end)
            end)
            Follow(StaticFindObject(path), "Destruct", function() Attempt("Clearing the seat", ClearSeat) end)
        end
    end

    local function Connect()
        Attempt("Clearing the seat", ClearSeat)
        Attempt("Removing old leave buttons", function() RemoveOldLeaveButtons(context) end)
        Attempt("Staying seated", function() KeepSeatedWhileFaceting(context) end)
        Attempt("Following Get Up", function()
            Follow(StaticFindObject(TABLE_CLASS), "SetFacetState", function()
                Attempt("Following the faceting table", function() OnTableStep(context) end)
            end)
            Follow(StaticFindObject(OPTIONS_CLASS), "Construct", function() Soon(context, SignUpForEscape) end)
            Follow(StaticFindObject(TABLE_CLASS), "OnOreSelected_Event", function() Attempt("Clearing the seat", ClearSeat) end)
            Follow(StaticFindObject(CONTROLLER_CLASS), GET_UP_FUNCTION, function()
                GetUp()
                Attempt("Reading the Get Up key", ListenForKey) -- picks up a changed key
            end)
        end)
        Attempt("Following the bench screens", FollowSeatScreens)
        Attempt("Reading the Get Up key", ListenForKey)
    end

    -- The player's controls only exist once a save is loaded, so connect each time the player takes control.
    -- That also happens when you sit down at or leave a bench, which clears the seat.
    Seats.Follow(Connect)
    ExecuteInGameThread(Connect)
end

GetUpExitsMore.OnSettingsChanged = ClearSeat

return GetUpExitsMore

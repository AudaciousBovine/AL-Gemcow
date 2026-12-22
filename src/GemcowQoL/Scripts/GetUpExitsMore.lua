--[[
    Get Up Exits More
    When a screen on the Get Up list is open, Get Up closes it by running
    the game's own Escape action.

    At a bench, the game stands you up even while the radio, calendar or waiting
    time is open. It already avoids that for the toolbox, using the bench's own
    "can't get up" list. This adds an entry to that list while one of the three is
    open, so Get Up only closes the screen. See "Staying seated" below.

    There are two ways in, and no timers:
      1. The game's Get Up action.
      2. The key Get Up is set to in the game's settings, because the game
         doesn't send the action from screens you open while standing.
]]

local GetUpExitsMore = {}

local CONTROLLER_CLASS = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"
local CHARACTER_CLASS = "BP_GCMCCharacter_C"
local GET_UP_ACTION = "/Game/AGCMC/Input/InputActions/IA_LeaveWorkPawn.IA_LeaveWorkPawn"

-- The full name ends in a number that can change with game updates, so only the start is matched.
local GET_UP_FUNCTION = "InpActEvt_IA_LeaveWorkPawn"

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
local SEAT_ENTRY = "GemcowQoL_GetUpExitsMore"

-- The key can reach the script before the game has dealt with it. Waiting this many frames lets
-- the game go first, while the screen is still open, so it keeps you seated where it normally would.
local FRAMES_AFTER_KEY = 2

local lastClose = -math.huge
local hooked = {}
local seatList -- the bench list our entry is on, or nil
local currentKey
local listeningTo = {}

local function Try(fn)
    local ok, result = pcall(fn)
    if ok then return result end
    return nil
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
        if screen.Allow then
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
--   the screen closes, Get Up is pressed with none of the three open, one of them
--   opens again, you sit down or leave a bench, or the settings are reloaded.

local function ClearSeat()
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
    if not bench then return end
    local list = bench.Flags_ForbidLeave
    if not (list and list:IsValid()) then return end

    list:AddFlag(SEAT_ENTRY)
    seatList = list
    context.Log("Staying seated while " .. window .. " is open.")
end

local function SeatScreenOpen()
    for window in pairs(SEAT_SCREENS) do
        for _, widget in ipairs(FindAllOf(window) or {}) do
            if Try(function() return widget:IsValid() and widget:IsInViewport() end) then return true end
        end
    end
    return false
end

-- Closing screens --------------------------------------------------------------

local function OnGetUp(context)
    if os.clock() - lastClose < SAME_PRESS_SECONDS then return end
    if seatList and not SeatScreenOpen() then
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

    local library = StaticFindObject("/Script/GCMC.Default__EscInteractionLibrary")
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

-- Finds a function on one of the game's classes by the start of its name.
local function FindFunction(classPath, nameStart)
    local class = StaticFindObject(classPath)
    if not (class and class:IsValid()) then return nil end
    local found
    class:ForEachFunction(function(fn)
        if fn:GetFName():ToString():sub(1, #nameStart) == nameStart then found = fn end
    end)
    return found
end

-- Runs the callback whenever that function runs. Safe to call again; it only connects once.
local function Follow(classPath, nameStart, callback)
    local fn = FindFunction(classPath, nameStart)
    local id = classPath .. ":" .. nameStart
    if not fn or hooked[id] == fn:GetAddress() then return end
    RegisterHook(fn:GetFullName():match("^%S+%s+(.+)$"), callback)
    hooked[id] = fn:GetAddress()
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
            if name == currentKey then ExecuteInGameThreadAfterFrames(FRAMES_AFTER_KEY, GetUp) end
        end)
    end

    local function FollowSeatScreens()
        for window, path in pairs(SEAT_SCREENS) do
            Follow(path, "Construct", function()
                Attempt("Staying seated", function() KeepSeated(context, window) end)
            end)
            Follow(path, "Destruct", function() Attempt("Clearing the seat", ClearSeat) end)
        end
    end

    local function Connect()
        Attempt("Clearing the seat", ClearSeat)
        Attempt("Following Get Up", function()
            Follow(CONTROLLER_CLASS, GET_UP_FUNCTION, function()
                GetUp()
                Attempt("Reading the Get Up key", ListenForKey) -- picks up a changed key
            end)
        end)
        Attempt("Following the bench screens", FollowSeatScreens)
        Attempt("Reading the Get Up key", ListenForKey)
    end

    -- The player's controls only exist once a save is loaded, so connect each time the player takes control.
    -- That also happens when you sit down at or leave a bench, which clears the seat.
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)
end

GetUpExitsMore.OnSettingsChanged = ClearSeat

return GetUpExitsMore

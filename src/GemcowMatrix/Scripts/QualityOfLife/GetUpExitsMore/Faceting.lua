--[[
    Faceting
    The steps of faceting are seats and not menus. Here, Get Up, Escape and the leave button go back one step: from
    the options to the ore box, and from the ore box to the table.

    Start Faceting seats you at the ore box, which remembers the table to return to. Getting up normally counts as
    cancelling and stands you up. Cancelling first and then leaving takes you back to the table, the same way picking
    an ore does. On the options screen, going back presses the game's own Choose Another Raw Stone.

    - Faceting.Start(settings) has IsAllowed(name) for the Get Up list, GetUp() for the leave button, Log and Attempt.
    - Faceting.Arrive() is for when you're somewhere new.
    - Faceting.GoBack() goes back a step if there is one, and gives back whether it did.
    - Faceting.StopKeeping() lets the game's Get Up stand you up again.
]]

local ByName = require("Framework.ByName")
local EscapeAndLeave = require("QualityOfLife.GetUpExitsMore.EscapeAndLeave")
local Follow = require("Framework.Follow")
local IsReal = require("Framework.Pieces").IsReal
local State = require("Framework.State.State")
local StaySeated = require("QualityOfLife.GetUpExitsMore.StaySeated")

local Faceting = {}

local TABLE_CLASS = "/Game/AGCMC/WorkPawns/BP_FacetingTable.BP_FacetingTable_C"
local OPTIONS_CLASS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local TABLE_NAME = "BP_FacetingTable_C"
local STONE_SELECTED = 2 -- the table's state while the options screen is up
local BACK_TO_ORE_BOX = "On_ClickButton_SelectOtherOre_Event"

local PICKING, OPTIONS = "Picking an Ore to Facet", "Faceting Options" -- their names on the Get Up list

local FRAMES_TO_WAIT = 2 -- the game is still putting the screens up when we hear about them

local uses -- what Start was given
local seat = StaySeated.New("Faceting")

local function Seat()
    local controller = State.Player()
    local pawn = controller and controller.Pawn
    return pawn and IsReal(pawn) and pawn or nil
end

local function IsTable(thing) return IsReal(thing) and ByName.ClassOf(thing) == TABLE_NAME end

-- The table keeps its last options screen until the new one appears, so it can be there without showing.
local function IsShowing(screen) return IsReal(screen) and screen:IsInViewport() end

-- The ore box and the table that's waiting for an ore, or nil if you're not picking one.
local function OrePick()
    local box = Seat()
    local facetingTable = box and box.WorkPawnReturnTo
    if not (facetingTable and IsTable(facetingTable)) or not facetingTable.bAwaitingOreSelection then return nil end
    return box, facetingTable
end

-- The table if you're sitting at it with an ore chosen, or nil.
local function OptionsTable()
    local bench = Seat()
    return bench and IsTable(bench) and bench.State == STONE_SELECTED and bench or nil
end

function Faceting.StopKeeping()
    EscapeAndLeave.Cancel()
    seat.Drop()
end

-- Staying seated ---------------------------------------------------------------

local function OnLeaveClicked() uses.GetUp() end

local function OnButtonChanged(seatScreen, isShown)
    if isShown:get() or not seat.IsOn() or not (OrePick() or OptionsTable()) then return end
    uses.Log("The game hid the leave button, so showing it again.")
    EscapeAndLeave.ShowButton(seatScreen)
end

-- The screen of the seat you're in, with its leave button followed, or nil.
local function SeatScreen()
    local bench = Seat()
    local seatScreen = bench and bench.UI_WorkPawn
    if not (seatScreen and IsReal(seatScreen)) then return nil end
    EscapeAndLeave.FollowButton(seatScreen, OnLeaveClicked, OnButtonChanged, uses.Attempt)
    return seatScreen
end

local function SetUpScreen()
    if not seat.IsOn() then return end
    local seatScreen = SeatScreen()
    if seatScreen and seatScreen:IsInViewport() then EscapeAndLeave.ShowButton(seatScreen) end

    local box, optionsTable = OrePick(), OptionsTable()
    local screen, owner, functionName
    if box then
        screen, owner = seatScreen, seatScreen
        functionName = seatScreen and EscapeAndLeave.ClickName(seatScreen)
    elseif optionsTable and IsShowing(optionsTable.WBP_Facet_SelectMethod) then
        screen, owner, functionName = optionsTable.WBP_Facet_SelectMethod, optionsTable, BACK_TO_ORE_BOX
    elseif optionsTable then -- still zooming in, and nothing should pause that
        screen, owner = seatScreen, seatScreen
        functionName = seatScreen and EscapeAndLeave.NothingName(seatScreen)
    end
    if not (screen and IsReal(screen) and screen:IsInViewport() and functionName) then
        uses.Log("The screen isn't up yet, so Escape wasn't set.")
        return
    end
    EscapeAndLeave.SignUp(screen, owner, functionName, uses.Log)
end

local function SetUpScreenSoon()
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function() uses.Attempt("Setting up a screen", SetUpScreen) end)
end

local function KeepSeated()
    Faceting.StopKeeping()
    local bench = uses.IsAllowed(PICKING) and OrePick() or uses.IsAllowed(OPTIONS) and OptionsTable()
    if not bench then return end
    SeatScreen() -- before joining the list, so it catches the game hiding the button
    if not seat.Keep(bench) then return end
    uses.Log("Staying seated while faceting.")
    SetUpScreenSoon()
end

-- The table moved to another step. Only the options screen needs you to stay seated there.
local function OnTableStep()
    local bench = Seat()
    if not (bench and IsTable(bench)) then return end
    if bench.State == STONE_SELECTED then KeepSeated() else Faceting.StopKeeping() end
end

-- For everything else ------------------------------------------------------------

function Faceting.GoBack()
    local box, waitingTable = OrePick()
    if box and not uses.IsAllowed(PICKING) then box = nil end
    local optionsTable = not box and uses.IsAllowed(OPTIONS) and OptionsTable()
    Faceting.StopKeeping()
    if box then
        uses.Log("Going back to the faceting table.")
        waitingTable:CancelPendingOreSelection(box, {})
        box:LeaveWorkPawn(false)
    elseif optionsTable then
        uses.Log("Going back to the ore box.")
        optionsTable[BACK_TO_ORE_BOX](optionsTable)
    end
    return (box or optionsTable) and true or false
end

function Faceting.Arrive()
    Faceting.StopKeeping()
    local bench = Seat()
    EscapeAndLeave.RemoveOldButtons(bench and State.Is("Sitting") and bench.UI_WorkPawn or nil, uses.Log)
    KeepSeated()
    Follow(TABLE_CLASS, "SetFacetState", OnTableStep, uses.Attempt)
    Follow(TABLE_CLASS, "OnOreSelected_Event", Faceting.StopKeeping, uses.Attempt)
    Follow(OPTIONS_CLASS, "Construct", SetUpScreenSoon, uses.Attempt)
end

function Faceting.Start(settings) uses = settings end

return Faceting

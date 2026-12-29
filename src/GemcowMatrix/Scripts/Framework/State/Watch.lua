--[[
    Watch
    Listens to the game and tells State what changed. It's the only file that does, and it doesn't change anything
    in the game. What to listen for is in Places and Menus.

    Only the game's blueprints are followed. Following the engine's own functions can crash a mod that has keys.
]]

local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local Menus = require("Framework.State.Menus")
local Pieces = require("Framework.Pieces")
local Places = require("Framework.State.Places")
local State = require("Framework.State.State")

local Watch = {}

local CONTROLLER = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"
local ANY_CONTROLLER = "/Script/Engine.PlayerController"
local LOADING_SCREEN = "WBP_LoadingScreen_C"
local ENGINE_LIBRARY = "/Script/Engine.Default__GameplayStatics"
local FACETING_TABLE = "/Game/AGCMC/WorkPawns/BP_FacetingTable.BP_FacetingTable_C"
local FACETING_OPTIONS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local STONE_SELECTED = 2 -- the table's state from when you've picked an ore
local TOOL_CURSOR = "WorkBenchToolCursor" -- the mouse is hidden with this name while there's a tool in your hand

local LOADING, CUTSCENE = { TurnsOn = { "Loading" } }, { TurnsOn = { "Cutscene" } }
local HOLDING_TOOL = { TurnsOn = { "Holding Tool" } }
local MOVING, SLEEPING, ZOOMING = "Moving", "Sleeping", "Zooming" -- the keys for the times that count as Loading

local MOST_SEATS = 4 -- how many seats deep to look, so it can't go around forever
local FRAMES_BETWEEN_LOOKS = 3 -- while a silent window is open
local MOST_ZOOM = 300 -- in frames, so it can't count as Loading forever if the options never show up
local LOOKS_TO_APPEAR = 20 -- how long a silent window gets to show up after it's made

local log
local moves = 0
local connected = {} -- the functions being followed since the last save loaded

local function Attempt(what, fn)
    local worked, problem = pcall(fn)
    if not worked then log(what .. " didn't work: " .. tostring(problem)) end
end

local function After(frames, what, fn)
    ExecuteInGameThreadAfterFrames(frames, function() Attempt(what, fn) end)
end

-- Where you are -----------------------------------------------------------------

-- Some seats remember the one to go back to, such as the ore box opened from the Workbench.
local function ReadPlaces(controller)
    local places, seat = {}, controller.Pawn
    while Pieces.IsReal(seat) and #places < MOST_SEATS do
        local place = Places.Of(ByName.ClassOf(seat))
        table.insert(places, 1, place)
        if place == Places.WORLD or place == Places.MAIN_MENU then break end
        seat = seat.WorkPawnReturnTo
    end
    -- Any other seat is somewhere in the World.
    if places[1] ~= Places.WORLD and places[1] ~= Places.MAIN_MENU then table.insert(places, 1, Places.WORLD) end
    State.SetPlaces(places)
    return places[#places]
end

-- Silent windows ----------------------------------------------------------------

-- Tells State when the window shows up and when it's gone, then stops looking.
local function LookUntilGone(window, entry)
    local key, looks, wasOpen = window:GetAddress(), 0, false
    local function Look()
        looks = looks + 1
        local isOpen = Pieces.IsReal(window) and window:IsInViewport()
        if isOpen and not wasOpen then State.Open(key, entry) end
        if wasOpen and not isOpen then return State.Close(key) end
        wasOpen = isOpen
        if isOpen or looks < LOOKS_TO_APPEAR then After(FRAMES_BETWEEN_LOOKS, "Looking at a window", Look) end
    end
    Look()
end

-- What the game says --------------------------------------------------------------

local function OnMouse(_, isWanted, name)
    name = name:get():ToString()
    if Places.IsMouseName(name) then return end
    if not isWanted:get() then return State.Close(name) end
    -- One that isn't on the list gets a ? so it shows up in the log.
    State.Open(name, Menus.OfMouseName(name) or { Name = "?" .. name, TurnsOn = { "Menu" } })
end

local function OnCutscene(_, name, isOn)
    local key = "Cutscene " .. name:get():ToString()
    if isOn:get() then State.Open(key, CUTSCENE) else State.Close(key) end
end

-- The game hides its hints and such by name. It does that for sleep from when it begins until you're up again.
local function OnHidden(_, isHidden, name)
    if name:get():ToString() ~= "Sleep" then return end
    if isHidden:get() then State.Open(SLEEPING, LOADING) else State.Close(SLEEPING) end
end

local function OnMouseHidden(_, isHidden, name)
    if name:get():ToString() ~= TOOL_CURSOR then return end
    if isHidden:get() then State.Open(TOOL_CURSOR, HOLDING_TOOL) else State.Close(TOOL_CURSOR) end
end

local function OnMoveBegins()
    moves = moves + 1
    State.Open(MOVING, LOADING)
end

-- You're in the new seat a moment after the game says so.
local function OnMoveEnds(controller)
    local thisMove = moves
    After(1, "Reading where you are", function()
        if Pieces.IsReal(controller) then ReadPlaces(controller) end
        if thisMove == moves then State.Close(MOVING) end
        Watch.Connect() -- some menus only load once you're at their station
        State.Arrived()
    end)
end

-- The view zooms in on the stone for about a second before the faceting options show up.
local zooms = 0

local function OnZoomEnds() State.Close(ZOOMING) end

local function OnFacetingStep(facetingTable)
    if facetingTable.State ~= STONE_SELECTED or State.IsIn("Faceting Options") then return OnZoomEnds() end
    zooms = zooms + 1
    local thisZoom = zooms
    State.Open(ZOOMING, LOADING)
    After(MOST_ZOOM, "Ending the zoom", function()
        if thisZoom == zooms then OnZoomEnds() end
    end)
end

local SIGNALS = {
    { Class = CONTROLLER, Function = "SetCursorCase", Run = OnMouse },
    { Class = CONTROLLER, Function = "SetCinematicUIHideCase", Run = OnCutscene },
    { Class = CONTROLLER, Function = "SetResidentUIHideCase", Run = OnHidden },
    { Class = CONTROLLER, Function = "SetHardwareCursorHiddenCase", Run = OnMouseHidden },
    { Class = CONTROLLER, Function = "BeginWorkPawnSwitch", Run = OnMoveBegins },
    { Class = CONTROLLER, Function = "EndWorkPawnSwitch", Run = OnMoveEnds },
    { Class = FACETING_TABLE, Function = "SetFacetState", Run = OnFacetingStep },
    { Class = FACETING_OPTIONS, Function = "Construct", Run = OnZoomEnds },
}

local function FollowBoth(menu)
    -- When the same window says both, the old one can close after the new one opens. So remember which is open.
    local isSameWindow = menu.Opens.Class == menu.Closes.Class
    local current
    local function OnOpens(object)
        if current then State.Close(current) end
        current = menu.Name .. (isSameWindow and object:GetAddress() or "")
        State.Open(current, menu)
    end
    local function OnCloses(object)
        State.Close(menu.Name .. (isSameWindow and object:GetAddress() or ""))
    end
    SIGNALS[#SIGNALS + 1] = { Class = menu.Opens.Class, Function = menu.Opens.Function, Run = OnOpens }
    SIGNALS[#SIGNALS + 1] = { Class = menu.Closes.Class, Function = menu.Closes.Function, Run = OnCloses }
end

for _, menu in ipairs(Menus.BY_FUNCTION) do
    if menu.Closes then
        FollowBoth(menu)
    else
        local function OnOpens(window) LookUntilGone(window, menu) end
        SIGNALS[#SIGNALS + 1] = { Class = menu.Opens.Class, Function = menu.Opens.Function, Run = OnOpens }
    end
end

-- Starting up ---------------------------------------------------------------------

function Watch.Connect()
    for _, signal in ipairs(SIGNALS) do
        if not connected[signal] and Pieces.IsReal(StaticFindObject(signal.Class)) then
            connected[signal] = true
            Attempt("Following " .. signal.Function, function()
                Follow(signal.Class, signal.Function, signal.Run, Attempt)
            end)
        end
    end
end

-- The loading screen is already up by now, so it's looked for once per save.
local function WatchLoadingScreen()
    for _, screen in ipairs(FindAllOf(LOADING_SCREEN) or {}) do
        if Pieces.IsReal(screen) and screen:IsInViewport() then LookUntilGone(screen, LOADING) end
    end
end

-- There's a new controller for each save, and for the main menu. It gets its seat a little later.
local function OnController(controller)
    if not Pieces.IsReal(controller) or controller:GetFName():ToString():find("^Default__") then return end
    if not Pieces.IsReal(controller.Pawn) then
        return After(1, "Waiting for a save", function() OnController(controller) end)
    end
    State.StartOver(controller)
    connected = {}
    Watch.Connect()
    if ReadPlaces(controller) == Places.MAIN_MENU then return end
    WatchLoadingScreen()
    State.Arrived()
end

-- The pause menu announces itself, but doesn't use the engine's pause. Bezel only uses that one.
local function IsEnginePaused(controller)
    return Pieces.IsReal(controller) and StaticFindObject(ENGINE_LIBRARY):IsGamePaused(controller)
end

-- Items has a box for renaming jewellery. It's part of the page, so it can't be noticed opening like a window.
local function IsRenaming(controller)
    local window = Pieces.IsReal(controller) and controller.WBP_CharacterWindow
    if not (window and Pieces.IsReal(window)) or not window:IsInViewport() then return false end
    local page = window.Page_Inventory
    local box = Pieces.IsReal(page) and page.EditableTextBox_ItemName_1
    return box and Pieces.IsReal(box) and box:HasKeyboardFocus()
end

function Watch.Start(logger)
    log = logger
    State.CheckFor("Paused", IsEnginePaused)
    State.CheckFor("Typing", IsRenaming)
    State.SetPlaces({ Places.MAIN_MENU }) -- the game always starts there, and it's made before we can notice it
    NotifyOnNewObject(ANY_CONTROLLER, function(controller)
        After(1, "Noticing a save", function() OnController(controller) end)
    end)
    for _, menu in ipairs(Menus.SILENT) do
        NotifyOnNewObject(menu.Class, function(window)
            After(1, "Noticing " .. menu.Name, function()
                if Pieces.IsReal(window) then LookUntilGone(window, menu) end
            end)
        end)
    end
end

return Watch

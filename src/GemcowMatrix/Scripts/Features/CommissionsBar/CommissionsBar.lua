--[[
    Commissions Bar
    A bar that lists every commission you've accepted, for the ore box, faceting table, workstation and jewellery
    bench. The number is how many you're holding out of the most you can hold. Story commissions are listed too, but
    not counted.

    The arrow opens the list. Clicking a commission opens it under its name, using the game's own commission card. The
    arrow then closes the open commission first, and the list after that.

    The button beside the arrow opens a row of the orders the list can be in: by time left, by type, by mineral, or the
    way the game has them. Its picture and tooltip say which one it's on. Right-clicking it flips the order, and the
    arrow points the other way.

    The - button shrinks it to a small button with a scroll on it. Clicking that brings the bar back the way it was.

    This file decides when the bar is there and what's saved. The parts it shares its table with:
    - BarPieces: what's on it.
    - BarSpot: where it goes, and dragging it.
    - BarMenus: the menus it's over, and the gem or ore the ticks are for.
    - ReserveButtons: keeping a gem or ore for a commission.

    What's open, what's reserved and where the bar goes are saved in commissions_bar.lua, in the mod's folder. Delete
    that file to start fresh. What's reserved is only saved when the game saves.
]]

local FOLDER = "Features.CommissionsBar."
local BarMenus = require(FOLDER .. "BarMenus")
local BarPieces = require(FOLDER .. "BarPieces")
local BarSpot = require(FOLDER .. "BarSpot")
local CommissionOrder = require(FOLDER .. "CommissionOrder")
local Commissions = require(FOLDER .. "Commissions")
local Dragging = require("Framework.Dragging")
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local Reservations = require(FOLDER .. "Reservations")
local ReserveButtons = require(FOLDER .. "ReserveButtons")
local State = require("Framework.State.State")
local Stones = require(FOLDER .. "Stones")
local Ticks = require(FOLDER .. "Ticks")

local CommissionsBar = {}

local QUESTS_CLASS = "/Game/AGCMC/Quest/BP_QuestSubsystem.BP_QuestSubsystem_C"

-- The full names have a number in them that updates can change.
local PRESS_FUNCTION, CLICK_FUNCTION = "OnButtonPressedEvent", "OnButtonClickedEvent"

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\]") or "Mods/GemcowMatrix"
local SAVE_FILE = modFolder .. "/commissions_bar.lua"

local IsReal = Pieces.IsReal

-- The places the bar shows, by State's names, and what they're called where the bar's spots are saved.
local STATIONS = {
    ["Ore Box"] = Stones.ORE_BOX,
    ["Faceting Table"] = "BP_FacetingTable_C",
    ["Workbench"] = "BP_Workbench_C",
    ["Jewelry Station"] = "BP_AdornmentWorkbench_C",
}

local DELIVERING_ORE = 2 -- the game's number for the ore box while you pick an ore to deliver
local FRAMES_TO_WAIT = 2 -- sitting down and clicking are both still happening when we hear about them
local FADE_IN, FADE_OUT = 0.2, 0.15 -- in seconds, the same as the game's own menus

-- What this file and its parts share. The functions are further down.
local bar = {
    Window = nil, -- the bar on the screen, or nil
    Place = nil, -- which place it was made for
    DragButton = nil, -- the part you can drag it by
    WasDragged = false, -- whether the last press moved it, so letting go doesn't count as a click
    Clicks = {}, -- what each of our buttons does, by address
    Kept = {}, -- the parts that stay on the bar while they're hidden, so opening it again is quick
    ListOpen = false,
    IsSmall = false, -- shrunk to a small button
    SmallSize = 0, -- how big that button is
    OpenId = nil, -- the commission that's open, or nil
    Layer = 0, -- higher layers are drawn on top; the game keeps most screens on 0
    Screen = nil, -- the cutting options, Choose Facet Cut or Gem Case while it's open, or nil
    GemCase = nil, -- the Gem Case's window while it's open, or nil
    LastPreview = nil, -- the stone and cut, or the ore, that the ticks were last made for
}

-- While the bar is shrunk, nothing on it counts as open.
function bar.IsListShown() return bar.ListOpen and not bar.IsSmall end

-- For something that changes what's on the bar.
function bar.Changed(change)
    return function()
        change()
        bar.Rebuild()
    end
end

-- Where you are ------------------------------------------------------------------

-- The player, if you're somewhere the bar shows.
function bar.PlayerAtStation() return STATIONS[State.Place()] and State.Player() or nil end

function bar.CurrentPlace() return bar.Screen or STATIONS[State.Place()] end

-- The ore box is also where you pick an ore to deliver. The game shows that commission itself then, so the bar stays
-- away.
function bar.IsDeliveringOre(controller)
    return State.Place() == "Ore Box" and controller.Pawn.StorageState == DELIVERING_ORE
end

-- Showing it -------------------------------------------------------------------------

-- Runs once a frame, and only until the fade is finished.
local function Fade(window, goal, whenDone)
    local start, began = window:GetRenderOpacity(), os.clock()
    local seconds = math.abs(goal - start) * (goal > start and FADE_IN or FADE_OUT)
    local function Step()
        if not IsReal(window) then return end
        local done = seconds > 0 and math.min((os.clock() - began) / seconds, 1) or 1
        window:SetRenderOpacity(start + (goal - start) * done)
        if done < 1 then
            ExecuteInGameThreadAfterFrames(1, function() pcall(Step) end)
        elseif whenDone then
            whenDone()
        end
    end
    Step()
end

local function RemoveBar(fadeOut)
    local old = bar.Window
    bar.Window, bar.Place, bar.DragButton, bar.Clicks, bar.Kept = nil, nil, nil, {}, {}
    Ticks.Clear()
    if not IsReal(old) then return end
    if not fadeOut then return old:RemoveFromParent() end
    old:SetVisibility(Pieces.CLICK_THROUGH) -- it's on its way out, so it shouldn't catch clicks
    Fade(old, 0, function() old:RemoveFromParent() end)
end

-- Makes the bar again from scratch, so it always matches what you have and what's open. It fades when it comes or
-- goes, but not when you're just clicking on it. Changing place only fades if each place has its own spot.
local function BuildBar()
    local controller = bar.Settings() and bar.PlayerAtStation()
    if not controller or bar.IsDeliveringOre(controller) then return RemoveBar(true) end
    local place = bar.CurrentPlace()
    local isStaying = IsReal(bar.Window) and (bar.Place == place or BarSpot.IsShared())
    local opacity = isStaying and bar.Window:GetRenderOpacity() or 0
    RemoveBar(not isStaying)

    bar.Place, bar.LastPreview = place, nil
    if bar.IsSmall then
        BarPieces.MakeSmall(controller)
    else
        local worked, preview = pcall(BarMenus.Preview)
        if not worked then
            bar.Log("Reading the gem or ore didn't work, so there are no ticks: " .. tostring(preview))
            preview = nil
        end
        local _, screenHeight = Dragging.ScreenSize(controller)
        BarPieces.Fill(controller, screenHeight, preview)
    end
    bar.Window:SetRenderOpacity(opacity)
    bar.Window:AddToViewport(bar.Layer)
    BarSpot.Move(controller)
    if opacity < 1 then Fade(bar.Window, 1) end
end

-- Opens or closes the list and the cards on the bar that's already there. Gives back false if the bar has to be made
-- again instead, because it was never open or something on it has changed.
local function ShowParts()
    local kept = bar.Kept
    if bar.IsSmall or not (IsReal(bar.Window) and IsReal(kept.List)) then return false end
    local controller = bar.PlayerAtStation()
    if not controller or bar.CurrentPlace() ~= bar.Place then return false end
    if bar.IsDeliveringOre(controller) then return false end
    if BarPieces.ListKey((Commissions.All())) ~= kept.Key then return false end
    local preview = BarMenus.Preview()
    local isOreBox = bar.Place == Stones.ORE_BOX
    if not isOreBox and (preview and preview.Name) ~= bar.LastPreview then return false end

    local visibility = bar.ListOpen and Pieces.ONLY_INSIDE or Pieces.HIDDEN
    kept.List:SetVisibility(visibility)
    kept.Sorting:SetVisibility(visibility)
    if IsReal(kept.Choices) then kept.Choices:SetVisibility(Pieces.HIDDEN) end
    kept.Arrow.Icon:SetRenderTransformAngle(bar.ListOpen and 0 or 180)
    BarPieces.ShowCard(controller, preview)
    if isOreBox then -- its marks don't change while the list is closed
        bar.LastPreview = preview and preview.Name
        Ticks.ShowForOre(preview and preview.Ore)
    end
    BarSpot.Move(controller)
    return true
end

-- Saving -----------------------------------------------------------------------------

local function LoadSaved()
    local ok, saved = pcall(dofile, SAVE_FILE)
    if not ok or type(saved) ~= "table" then return end
    bar.ListOpen, bar.IsSmall, bar.OpenId = saved.ListOpen == true, saved.Minimized == true, saved.OpenCommission
    CommissionOrder.Load(saved)
    Reservations.Load(saved)
    BarSpot.Load(saved)
end

local function Save()
    local file, problem = io.open(SAVE_FILE, "w")
    if not file then error(problem) end
    file:write("-- What's open on the commissions bar, what's reserved, and where it was left in each place.\n",
        "-- Delete this file to start fresh.\n",
        "return {\n",
        ("    ListOpen = %s,\n"):format(bar.ListOpen),
        ("    Minimized = %s,\n"):format(bar.IsSmall),
        CommissionOrder.Saved(),
        bar.OpenId and ("    OpenCommission = %q,\n"):format(bar.OpenId) or "",
        Reservations.Saved(),
        BarSpot.Saved(),
        "}\n")
    file:close()
end

-- Starting ---------------------------------------------------------------------------

function CommissionsBar.Start(context)
    local function Attempt(what, fn)
        local ok, err = pcall(fn)
        if not ok then context.Log(what .. " didn't work: " .. tostring(err)) end
        return ok
    end
    local function SaveBar() Attempt("Saving the commissions bar", Save) end

    bar.Log, bar.Settings, Ticks.Log = context.Log, context.Active, context.Log

    function bar.Build()
        if not Attempt("Making the commissions bar", BuildBar) then
            Attempt("Removing the commissions bar", RemoveBar)
        end
        ReserveButtons.UpdateAll(Attempt)
    end

    function bar.BuildSoon() ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, bar.Build) end

    -- Makes the bar again.
    function bar.Rebuild()
        SaveBar()
        bar.BuildSoon()
    end

    -- Only shows or hides its parts, if nothing else has changed.
    function bar.Refresh()
        SaveBar()
        ExecuteInGameThreadAfterFrames(1, function()
            local isDone = false
            Attempt("Opening the commissions bar", function() isDone = ShowParts() end)
            if isDone then ReserveButtons.UpdateAll(Attempt) else bar.Build() end
        end)
    end

    -- For when only what's reserved has changed.
    function bar.RefreshReserved()
        SaveBar()
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            if not (IsReal(bar.Window) and bar.Kept.Spaces) then return bar.Build() end
            Attempt("Showing what's reserved", BarPieces.ShowReserved)
            ReserveButtons.UpdateAll(Attempt)
        end)
    end

    local function OnPress(button)
        if not IsReal(bar.DragButton) or button:GetAddress() ~= bar.DragButton:GetAddress() then return end
        BarSpot.Drag(SaveBar, Attempt)
    end

    local function OnClick(button)
        local address = button:GetAddress()
        local click = bar.Clicks[address] or ReserveButtons.ClickFor(address)
        if click then click() end
    end

    -- The quests are saved and loaded along with everything else in the game.
    local function OnGameSaved()
        Reservations.OnGameSaved()
        SaveBar()
        context.Log("The game saved, so what's reserved is kept.")
    end

    local function OnGameLoaded()
        Reservations.OnGameLoaded()
        bar.BuildSoon()
        context.Log("A save was loaded, so what's reserved is back to the last save.")
    end

    local function Connect()
        Attempt("Following the game", function()
            Follow(QUESTS_CLASS, "SaveGame", OnGameSaved, Attempt)
            Follow(QUESTS_CLASS, "LoadGame", OnGameLoaded, Attempt)
            Follow(Pieces.BUTTON_CLASS, CLICK_FUNCTION, OnClick, Attempt)
            Follow(Pieces.BUTTON_CLASS, PRESS_FUNCTION, OnPress, Attempt)
            BarMenus.Connect()
        end)
        bar.BuildSoon()
    end

    -- The game's buttons only hear left clicks, so this checks if the mouse is on the sort button.
    local function OnRightClick()
        Attempt("Flipping the order", function()
            local sort = bar.Kept.SortButton
            if not (IsReal(sort) and sort.Button:IsHovered()) then return end
            CommissionOrder.Flip()
            bar.Rebuild()
        end)
    end

    BarPieces.Start(bar)
    BarSpot.Start(bar)
    BarMenus.Start(bar, Attempt)
    ReserveButtons.Start(bar)
    LoadSaved()
    RegisterKeyBind(Key.RIGHT_MOUSE_BUTTON, function()
        if bar.Kept.SortButton then ExecuteInGameThread(OnRightClick) end
    end)

    -- The game does this when a save loads, and when you sit down at or leave a station.
    State.OnArrive(Connect)
    ExecuteInGameThread(Connect)

    CommissionsBar.OnSettingsChanged = bar.BuildSoon
end

return CommissionsBar

--[[
    BarMenus
    What the commissions bar does about everything else on the screen: which menu it's over, the gem or ore its ticks
    are for, and when to change them.

    With a stone ready to cut, or a gem picked in the Gem Case, an open gem commission gets the same ticks and crosses
    as the game's Compare Commissions. A closed one gets a tick if everything fits. At the ore box, an open ore
    commission gets them for the ore you're pointing at, or else the one you've picked. An ore behind the Reserve
    button doesn't count. Anything you haven't identified yet gets a cross, so it doesn't give away what the ore is.

    The game blurs everything behind the Gem Case and Choose Facet Cut, so the bar goes in front of those while they're
    open. Everything else can cover it. State says what's open. The game announces a menu just before it's done opening
    it, so by OpenCharacterWindow it's on State's stack, and the bar can go in front before the next frame is drawn.

    - BarMenus.Start(bar, attempt) gets the table that CommissionsBar shares with its parts.
    - BarMenus.Connect() follows the game, and forgets what was open. It's for when you're somewhere new.
    - BarMenus.Preview() is the gem or ore the ticks are for, or nil.
]]

local Commissions = require("Features.CommissionsBar.Commissions")
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local ReserveButtons = require("Features.CommissionsBar.ReserveButtons")
local State = require("Framework.State.State")
local Stones = require("Features.CommissionsBar.Stones")
local Ticks = require("Features.CommissionsBar.Ticks")

local BarMenus = {}

local IsReal = Pieces.IsReal

local CUTTING_OPTIONS_CLASS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local ITEM_PAGE_CLASS = "/Game/AGCMC/CharacterAndItem/Pages/WBP_CharacterPage_Inventory.WBP_CharacterPage_Inventory_C"
local ORE_BOX_CLASS = "/Game/AGCMC/OreAndGem/OreStorage/BP_OreStorage.BP_OreStorage_C"
local CONTROLLER_CLASS = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"

-- The game's own numbers for these menus.
local GEM_CASE, DELIVER = 7, 13

-- The menus the bar shows over, by State's names, and what they're called where the bar's spots are saved.
local SCREENS = {
    ["Faceting Options"] = "CuttingOptions", ["Choose Facet Cut"] = "ChooseFacetCut", ["Gem Case"] = "GemCase",
}
local IN_FRONT = { ChooseFacetCut = true, GemCase = true }

local FRAMES_TO_WAIT = 2 -- what we hear about is still happening, so let it finish
local MOST_WAIT = 1 -- in seconds, how long to wait for a closed menu to finish fading

local bar, Attempt
local hadMenu = false -- whether any menu was open the last time we looked
local inFront -- the menu the bar is in front of, or nil
local menuCount = 0 -- goes up with each one, so an old one can tell it's been replaced
local pointedOre -- the ore under the mouse at the ore box, or nil
local checkingOre = false

function BarMenus.Preview()
    if bar.Screen == "GemCase" then return Stones.PickedGem(bar.GemCase) end
    if bar.Screen == "CuttingOptions" or bar.Screen == "ChooseFacetCut" then return Stones.OnWheel() end
    return Stones.InOreBox(not ReserveButtons.IsOnOreButton() and pointedOre or nil)
end

-- Menus --------------------------------------------------------------------------

-- The menu is on a higher layer than the bar, so go one above it.
local function GoAbove(menu)
    Attempt("Finding the menu's layer", function()
        bar.Layer = FindFirstOf("GameViewportSubsystem"):GetWidgetSlot(menu).ZOrder + 1
        bar.Build()
    end)
end

-- Back to the normal layer, so the pause menu and everything else can cover the bar again. A closed menu takes a
-- moment to fade away, and would cover the bar while it does, so wait until it's gone. Runs once a frame, and only
-- until then.
local function LowerWhenGone(menu)
    local count, began = menuCount, os.clock()
    local function Check()
        if menuCount ~= count then return end -- another one has opened since, or you've changed station
        if IsReal(menu) and menu:IsInViewport() and os.clock() - began < MOST_WAIT then
            ExecuteInGameThreadAfterFrames(1, function() Attempt("Waiting for the menu to close", Check) end)
            return
        end
        bar.Layer = 0
        bar.Build()
    end
    Check()
end

-- Which of the menus the bar shows over is open. The last one if there are two, since Choose Facet Cut opens over the
-- options.
local function OpenScreen()
    local screen
    for _, name in ipairs(State.Stack()) do screen = SCREENS[name] or screen end
    return screen
end

local function OnScreenOpened(screen)
    if not IN_FRONT[screen] then return end
    local menu = State.Player().WBP_CharacterWindow
    inFront, menuCount = menu, menuCount + 1
    bar.GemCase = screen == "GemCase" and menu or nil
    if menu:IsInViewport() then GoAbove(menu) end
    -- The gem's numbers arrive a moment later, so make the bar again then.
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        if inFront == menu and IsReal(menu) then GoAbove(menu) end
    end)
end

local function Look()
    local screen, hasMenu = OpenScreen(), State.Is("Menu")
    local didClose = hadMenu and not hasMenu -- a commission may have been abandoned in Deeds, for one
    local isNew = screen ~= bar.Screen
    hadMenu, bar.Screen = hasMenu, screen
    if isNew then
        local old = inFront
        inFront, bar.GemCase = nil, nil
        ReserveButtons.ForgetGemRows()
        OnScreenOpened(screen)
        if old and not inFront then LowerWhenGone(old) end
    end
    -- On the same layer, whatever was added last is on top. So making the bar again also puts it in front.
    if (isNew and not inFront) or didClose then bar.BuildSoon() end
end

local function OnChange() Attempt("Looking at the menus", Look) end

-- The gem or ore -------------------------------------------------------------------

-- The stone's numbers arrive a moment after the screen opens, and change with the cut. In the Gem Case they change
-- with the gem you pick.
local function OnPreviewChanged()
    if bar.IsSmall or not IsReal(bar.Window) then return end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        Attempt("Checking the gem", function()
            local preview = BarMenus.Preview()
            if (preview and preview.Name) ~= bar.LastPreview then bar.Build() else ReserveButtons.UpdateForGem() end
        end)
    end)
end

-- Moving from one ore to the next stops pointing at the first, then points at the second. So wait for both, and only
-- change the marks if it ended up on a different ore.
local function OnOreChanged()
    if checkingOre or not (bar.IsListShown() and IsReal(bar.Window)) then return end
    checkingOre = true
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        checkingOre = false
        if not IsReal(bar.Window) or bar.Place ~= Stones.ORE_BOX then return end
        -- The button first, since the marks depend on whether the mouse is on it.
        Attempt("Updating the ore's Reserve button", ReserveButtons.UpdateForOre)
        local worked = Attempt("Checking the ore", function()
            local preview = BarMenus.Preview()
            if (preview and preview.Name) == bar.LastPreview then return end
            bar.LastPreview = preview and preview.Name
            Ticks.ShowForOre(preview and preview.Ore)
        end)
        if not worked then
            bar.LastPreview = nil
            Attempt("Hiding the ore's marks", function() Ticks.ShowForOre(nil) end)
        end
    end)
end

local function OnOrePointedAt(_, ore)
    pointedOre = ore:get()
    OnOreChanged()
end

local function OnOreLeft()
    pointedOre = nil
    OnOreChanged()
end

-- Rows in the game's own lists -------------------------------------------------------

local function OnRowFilled(page, row)
    if page.WindowState == DELIVER then ReserveButtons.MarkDelivery(row:get()) end
    if page.WindowState == GEM_CASE then ReserveButtons.AddGemRow(row:get()) end
end

local function OnListRowFilled(row, quest) ReserveButtons.MarkInGameList(row, quest:get()) end

-- Starting ---------------------------------------------------------------------------

local function OnOreBoxOpened() bar.BuildSoon() end -- to deliver or not

local FOLLOWS = {
    { CUTTING_OPTIONS_CLASS, "Update", OnPreviewChanged },
    { CUTTING_OPTIONS_CLASS, "UpdateEstimate", OnPreviewChanged },
    { ITEM_PAGE_CLASS, "ItemLine_Click", OnPreviewChanged },
    { ITEM_PAGE_CLASS, "ShowItem3D", OnPreviewChanged },
    { ITEM_PAGE_CLASS, "BindVirtualRow", OnRowFilled },
    { Commissions.GAME_ROW_CLASS, "Init", OnListRowFilled },
    { ORE_BOX_CLASS, "ShowHoverInfo", OnOrePointedAt },
    { ORE_BOX_CLASS, "HideHoverInfo", OnOreLeft },
    { ORE_BOX_CLASS, "LMBReleased", OnOreChanged }, -- this is when it's picked
    { ORE_BOX_CLASS, "ClearClick", OnOreChanged },
    { ORE_BOX_CLASS, "InteractParentEvent", OnOreBoxOpened },
    { ORE_BOX_CLASS, "SetStoragePlaneStyle_DeliverRequest", OnOreBoxOpened },
    { CONTROLLER_CLASS, "OpenCharacterWindow", OnChange },
}

function BarMenus.Connect()
    local gameRow = Commissions.GAME_ROW_CLASS
    Attempt("Loading the game's list row", function()
        if not IsReal(StaticFindObject(gameRow)) then LoadAsset(gameRow:match("^[^.]+")) end
    end)
    for _, follow in ipairs(FOLLOWS) do Follow(follow[1], follow[2], follow[3], Attempt) end
    bar.Screen, bar.Layer, bar.GemCase = nil, 0, nil
    ReserveButtons.ForgetGemRows()
    hadMenu, inFront, menuCount = false, nil, menuCount + 1
    pointedOre = nil
end

function BarMenus.Start(shared, attempt)
    bar, Attempt = shared, attempt
    State.Follow(OnChange)
end

return BarMenus

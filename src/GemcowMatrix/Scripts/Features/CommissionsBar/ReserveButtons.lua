--[[
    ReserveButtons
    Keeping a gem or ore for a commission, for the Commissions Bar. In the Gem Case, a gem that fits the open
    commission gets a Reserve button. At the ore box, the ore you've picked does. Storage Action, the game's key for
    turning an ore, does the same with Quick Action held. At the ore box, that's for the one you've picked, or else the
    one you're pointing at. The game doesn't turn the ore while Quick Action or Ctrl is held.

    Whatever's kept gets a scroll: gold for the open commission, or the one you're delivering, and silver for another.
    It's only a marker, so it can still be sold or used.

    ReserveButtons.Start(bar) gets the table that CommissionsBar shares with its parts.
]]

local Actions = require("Framework.Actions")
local BlockWhileHeld = require("Framework.BlockWhileHeld")
local CommissionChecks = require("Features.CommissionsBar.CommissionChecks")
local Commissions = require("Features.CommissionsBar.Commissions")
local Found = require("Framework.Found")
local Keycaps = require("QualityOfLife.Keycaps")
local KeptOres = require("Framework.KeptOres")
local Pieces = require("Framework.Pieces")
local Reservations = require("Features.CommissionsBar.Reservations")
local Scrolls = require("Features.CommissionsBar.Scrolls")
local State = require("Framework.State.State")
local Stones = require("Features.CommissionsBar.Stones")
local Text = require("Framework.Localization").Text
local Ticks = require("Features.CommissionsBar.Ticks")

local ReserveButtons = {}

local IsReal = Pieces.IsReal

local ROTATE_ORE = "/Game/AGCMC/Input/InputActions/IA_RotateOre"
local NO_ID = "0,0,0,0"

local bar
local reserveButton -- ours, under the gem's info in the Gem Case
local oreButton -- ours, under the picked ore's info at the ore box
local gemRows = {} -- the rows in the Gem Case's list

-- A reservation only counts while you still have the gem or ore.
function ReserveButtons.IsReserved(commissionId)
    local id = Reservations.Of(commissionId)
    return id ~= nil and Stones.Owns(id)
end

-- Keeps it for that commission, or lets it go if it was already.
local function Toggle(commissionId, id)
    if Reservations.Of(commissionId) == id then
        Reservations.LetGo(commissionId)
    else
        Reservations.Keep(commissionId, id)
    end
    bar.RefreshReserved()
end

-- The commission that's open on the bar, if you can see it.
local function OpenCommission()
    if not (IsReal(bar.Window) and bar.IsListShown() and bar.OpenId) then return nil end
    for _, commission in ipairs((Commissions.All())) do
        if commission.Id == bar.OpenId then return commission end
    end
    return nil
end

local function ReserveText(isKept) return Text(isKept and "Commissions.Unreserve" or "Commissions.Reserve") end

-- Puts Reserve under the gem's info, where tools have Take Out. The game clears that spot whenever
-- it shows another item, so this puts it back each time.
function ReserveButtons.UpdateForGem()
    if reserveButton and IsReal(reserveButton.Row) then reserveButton.Row:RemoveFromParent() end
    reserveButton = nil
    local gem = bar.Screen == "GemCase" and bar.IsListShown() and bar.OpenId and Stones.PickedGem(bar.GemCase)
    if not gem then return end

    local page = bar.GemCase.Page_Inventory
    local controller = page:GetOwningPlayer()
    for _, commission in ipairs((Commissions.All())) do
        if commission.Id == bar.OpenId and Ticks.GemFits(controller, commission.Quest, gem) then
            local isKept = Reservations.Of(bar.OpenId) == gem.Name
            local made = {}
            page:AddItemFunctionButton_Public(FText(ReserveText(isKept)), false, false, made)
            local buttons = page.VerticalBox_ItemButtons
            reserveButton = {
                Row = buttons:GetChildAt(buttons:GetChildrenCount() - 1),
                Button = made.WBP_Button,
                Address = made.WBP_Button:GetAddress(),
                Click = function() Toggle(commission.Id, gem.Name) end,
            }
            Keycaps.Look()
        end
    end
end

-- Puts Reserve above Discard for the ore you've picked, if it fits the open commission.
function ReserveButtons.UpdateForOre()
    local info, ore, quest, isKept
    if IsReal(bar.Window) and bar.Place == Stones.ORE_BOX and bar.IsListShown() and bar.OpenId then
        local box = bar.Window:GetOwningPlayer().Pawn
        ore, info = box.VoxelWorldCtlCLicked, box["WBP Storage Click Ore"]
        if not (IsReal(ore) and IsReal(info)) then ore = nil end
        for _, commission in ipairs((Commissions.All())) do
            if ore and commission.Id == bar.OpenId then quest = commission.Quest end
        end
    end
    if quest and quest.CustomerRequest.RequestType == Commissions.ORE and Stones.IdText(ore.Guid) ~= NO_ID then
        isKept = Reservations.Of(bar.OpenId) == Stones.IdText(ore.Guid)
        if not isKept and not Ticks.OreFits(quest, CommissionChecks.Read(ore)) then quest = nil end
    else
        quest = nil
    end

    -- The game makes the info again for each ore, so only leave ours if it's still the right one. After a click, only
    -- its words change. Taking it away would leave the mouse on whatever ore is behind it.
    local wanted = quest and table.concat({ bar.OpenId, Stones.IdText(ore.Guid), info:GetAddress() }, " ")
    if oreButton and wanted == oreButton.For and IsReal(oreButton.Box) then
        if oreButton.IsKept ~= isKept then
            oreButton.Button.Text = FText(ReserveText(isKept)) -- so the game keeps it if it draws the button again
            Pieces.ChangeText(oreButton.Button.WBP_GCMCText_1, ReserveText(isKept))
            oreButton.IsKept = isKept
        end
        return
    end
    if oreButton and IsReal(oreButton.Box) then oreButton.Box:RemoveFromParent() end
    oreButton = nil
    if not wanted then return end

    local commissionId, oreId = bar.OpenId, Stones.IdText(ore.Guid)
    local discard = info.Button_Discard:GetParent() -- so ours is the same size
    local button = Pieces.Make(Pieces.BUTTON_CLASS, bar.Window:GetOwningPlayer())
    button.Text = FText(ReserveText(isKept))
    button.EnableIcon = false
    local box = Pieces.Plain("SizeBox", info)
    box:SetWidthOverride(discard.WidthOverride)
    box:SetHeightOverride(discard.HeightOverride)
    box:SetContent(button)
    button.Slot:SetPadding({ Left = 2, Top = 2, Right = 2, Bottom = 2 })

    -- New things can only go at the end, so then put Discard and everything after it back behind ours.
    local buttons = info.VerticalBox_Buttons
    local after, across = {}, discard.Slot.HorizontalAlignment -- Keycaps may have made them wider
    for i = 0, buttons:GetChildrenCount() - 1 do
        local child = buttons:GetChildAt(i)
        if #after > 0 or child:GetAddress() == discard:GetAddress() then table.insert(after, child) end
    end
    table.insert(after, 1, box)
    for _, child in ipairs(after) do buttons:AddChildToVerticalBox(child):SetHorizontalAlignment(across) end
    oreButton = {
        For = wanted,
        Box = box,
        Button = button,
        IsKept = isKept,
        Address = button:GetAddress(),
        Click = function() Toggle(commissionId, oreId) end,
    }
    Keycaps.Look()
end

-- The key --------------------------------------------------------------------------

-- The gem that's picked in the Gem Case. The game always has one picked, so pointing at one doesn't count. Gives back
-- its ID, and whether it fits.
local function GemFor(quest)
    local gem = Stones.PickedGem(bar.GemCase)
    if not gem then return nil end
    return gem.Name, Ticks.GemFits(State.Player(), quest, gem)
end

-- The same for the ore you've picked in the ore box, or else the one you're pointing at. Not while you're moving one.
local function OreFor(quest)
    local box = State.Player().Pawn
    if box.InDrag or box.bOreInspectionActive then return nil end
    local ore = box.VoxelWorldCtlCLicked
    if not IsReal(ore) then ore = box.CastingVoxelWorldCtl end
    if not IsReal(ore) then return nil end
    local wantsOre = quest.CustomerRequest.RequestType == Commissions.ORE
    return Stones.IdText(ore.Guid), wantsOre and Ticks.OreFits(quest, CommissionChecks.Read(ore))
end

local function OnKey(place)
    local commission = OpenCommission()
    if not commission then return bar.Log("Not reserving anything, because no commission is open on the bar.") end
    local id, fits
    if place == "Gem Case" then id, fits = GemFor(commission.Quest) else id, fits = OreFor(commission.Quest) end
    if not id or id == NO_ID then return bar.Log("Nothing to reserve is picked or pointed at.") end
    local isKept = Reservations.Of(commission.Id) == id
    if not fits and not isKept then return bar.Log("That doesn't fit the open commission.") end
    bar.Log(isKept and "Taking off a reservation with the key." or "Reserving with the key.")
    Toggle(commission.Id, id)
end

local function IsKept(ore)
    if not bar.Settings() then return false end
    local id = Stones.IdText(ore.Guid)
    for _, commission in ipairs((Commissions.All())) do
        if Reservations.Of(commission.Id) == id then return true end
    end
    return false
end

function ReserveButtons.Start(shared)
    bar = shared
    KeptOres.AddCheck(IsKept)
    Actions.Add({
        What = "Reserving", Row = "RotateOre", GameKey = ROTATE_ORE .. ".IA_RotateOre", Default = "R", Quick = true,
        In = { "Ore Box", "Gem Case" }, Context = { Active = bar.Settings, Log = bar.Log }, Run = OnKey,
        Button = function()
            local ours = reserveButton or oreButton
            return ours and ours.Button
        end,
    })
    local function KeepFromTurning()
        if not bar.Settings() then return end
        bar.Attempt("Keeping Quick Action from turning the ore", function() BlockWhileHeld(ROTATE_ORE) end)
    end
    ExecuteInGameThread(KeepFromTurning)
    State.OnArrive(KeepFromTurning)
end

-- Scrolls --------------------------------------------------------------------------

-- Which colour of scroll this gem gets, if any: gold for the commission you're looking at.
local function MarkColour(gemId, currentId)
    for _, commission in ipairs((Commissions.All())) do
        if Reservations.Of(commission.Id) == gemId then
            return commission.Id == currentId and Scrolls.GOLD or Scrolls.SILVER
        end
    end
end

-- Gold for the open commission, or the one you're delivering, and silver for another. Only at the ore box.
local function UpdateOreScrolls()
    Scrolls.ClearOres()
    local controller = bar.Settings() and bar.PlayerAtStation()
    if not controller or bar.CurrentPlace() ~= Stones.ORE_BOX then return end
    local currentId = bar.IsListShown() and bar.OpenId
    if bar.IsDeliveringOre(controller) then
        currentId = Commissions.IdOf(Found.First("BP_QuestSubsystem_C").CurrentSelectedQuest)
    end
    local colours = {} -- by ore
    for _, commission in ipairs((Commissions.All())) do
        local id = Reservations.Of(commission.Id)
        if id then colours[id] = commission.Id == currentId and Scrolls.GOLD or Scrolls.SILVER end
    end
    if not next(colours) then return end

    local list = {}
    for _, ore in ipairs(FindAllOf("BP_VoxelWorldCtl_C") or {}) do
        local colour = IsReal(ore) and not ore.AsGood and colours[Stones.IdText(ore.Guid)] -- AsGood is for sale
        if colour then table.insert(list, { Ore = ore, Colour = colour }) end
    end
    Scrolls.OnOres(controller, list, bar.Log)
end

local function MarkGem(row)
    local colour
    if IsReal(bar.Window) then colour = MarkColour(Stones.IdOf(row.ItemData), bar.IsListShown() and bar.OpenId) end
    Scrolls.OnGem(row, colour)
end

function ReserveButtons.MarkDelivery(row)
    local colour
    if bar.Settings() then
        local current = Commissions.IdOf(Found.First("BP_QuestSubsystem_C").CurrentSelectedQuest)
        colour = MarkColour(Stones.IdOf(row.ItemData), current)
    end
    Scrolls.OnGem(row, colour)
end

-- On a commission in the game's own list, if something is kept for it.
function ReserveButtons.MarkInGameList(row, quest)
    local id = bar.Settings() and Commissions.IdOf(quest)
    Scrolls.OnCommission(row, id and ReserveButtons.IsReserved(id) and Scrolls.GOLD or nil)
end

local function UpdateMarks()
    for _, row in pairs(gemRows) do
        if IsReal(row) then MarkGem(row) end
    end
end

-- The game fills in a row whenever it scrolls into view.
function ReserveButtons.AddGemRow(row)
    gemRows[row:GetAddress()] = row
    MarkGem(row)
end

function ReserveButtons.ForgetGemRows() gemRows = {} end

-- What clicking that button does, if it's one of ours.
function ReserveButtons.ClickFor(address)
    for _, button in ipairs({ reserveButton or false, oreButton or false }) do
        if button and button.Address == address then return button.Click end
    end
    return nil
end

function ReserveButtons.UpdateAll(attempt)
    attempt("Updating the Reserve button", ReserveButtons.UpdateForGem)
    attempt("Updating the ore's Reserve button", ReserveButtons.UpdateForOre)
    attempt("Marking reserved gems", UpdateMarks)
    attempt("Marking reserved ores", UpdateOreScrolls)
end

return ReserveButtons

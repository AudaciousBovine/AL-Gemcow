--[[
    ReserveButtons
    Keeping a gem or ore for a commission, for the Commissions Bar. In the Gem Case, a gem that fits the open
    commission gets a Reserve button. At the ore box, the ore you've picked does.

    Whatever's kept gets a scroll: gold for the open commission, or the one you're delivering, and silver for another.
    It's only a marker, so it can still be sold or used.

    ReserveButtons.Start(bar) gets the table that CommissionsBar shares with its parts.
]]

local CommissionChecks = require("Features.CommissionsBar.CommissionChecks")
local Commissions = require("Features.CommissionsBar.Commissions")
local Found = require("Framework.Found")
local Pieces = require("Framework.Pieces")
local Reservations = require("Features.CommissionsBar.Reservations")
local Scrolls = require("Features.CommissionsBar.Scrolls")
local Stones = require("Features.CommissionsBar.Stones")
local Text = require("Framework.Localization").Text
local Ticks = require("Features.CommissionsBar.Ticks")

local ReserveButtons = {}

local IsReal = Pieces.IsReal

local bar
local reserveButton -- ours, under the gem's info in the Gem Case
local oreButton -- ours, under the picked ore's info at the ore box
local gemRows = {} -- the rows in the Gem Case's list

function ReserveButtons.Start(shared) bar = shared end

-- A reservation only counts while you still have the gem or ore.
function ReserveButtons.IsReserved(commissionId)
    local id = Reservations.Of(commissionId)
    return id ~= nil and Stones.Owns(id)
end

local function Reserving(change)
    return function()
        change()
        bar.RefreshReserved()
    end
end

-- Whether the mouse is on the ore's Reserve button. There can be another ore behind it, which doesn't count.
function ReserveButtons.IsOnOreButton()
    return oreButton ~= nil and IsReal(oreButton.Button) and oreButton.Button.Button:IsHovered()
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
                Address = made.WBP_Button:GetAddress(),
                Click = Reserving(function()
                    if isKept then Reservations.LetGo(commission.Id) else Reservations.Keep(commission.Id, gem.Name) end
                end),
            }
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
    if quest and quest.CustomerRequest.RequestType == Commissions.ORE and Stones.IdText(ore.Guid) ~= "0,0,0,0" then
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
        Click = Reserving(function()
            local isNowKept = Reservations.Of(commissionId) == oreId
            if isNowKept then Reservations.LetGo(commissionId) else Reservations.Keep(commissionId, oreId) end
        end),
    }
end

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

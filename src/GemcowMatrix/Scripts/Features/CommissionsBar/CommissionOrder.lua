--[[
    Commission Order
    Which order the Commissions Bar lists things in, and which way around.
]]

local Text = require("Framework.Localization").Text

local CommissionOrder = {}

-- What each order goes by, and its picture. The first is what it starts with.
local ORDERS = {
    { Name = "Time",    Icon = "T_Icon_SandTime",    By = { "Due" } },
    { Name = "Type",    Icon = "T_Icon_DiamondRing", By = { "Type", "Due" } },
    { Name = "Mineral", Icon = "T_Icon_Crystal",     By = { "Mineral", "Due" } },
    { Name = "Default", Icon = "T_Icon_Quest",       By = {} }, -- the way the game has them
}
local NO_MINERAL = "\255" -- comes after every other word
local NO_DEADLINE = math.huge

local order = 1
local descending = false
local choosing = false -- whether the row of orders to pick from is open

-- Every order there is, with its Icon and Tooltip, whether it's the one that's Picked, and Pick to change to it.
function CommissionOrder.Choices()
    local choices = {}
    for i, choice in ipairs(ORDERS) do
        choices[i] = {
            Icon = choice.Icon,
            Tooltip = Text("Commissions.Sort." .. choice.Name),
            Picked = i == order,
            Pick = function() order, choosing = i, false end,
        }
    end
    return choices
end

function CommissionOrder.ToggleChoices() choosing = not choosing end

function CommissionOrder.HideChoices() choosing = false end

function CommissionOrder.IsChoosing() return choosing end

function CommissionOrder.Flip() descending = not descending end

function CommissionOrder.IsDescending() return descending end

function CommissionOrder.Icon() return ORDERS[order].Icon end

function CommissionOrder.Tooltip()
    return Text("Commissions.Sort." .. ORDERS[order].Name) .. "\n"
        .. Text(descending and "Commissions.Sort.Descending" or "Commissions.Sort.Ascending")
end

function CommissionOrder.Load(saved)
    descending = saved.Descending == true
    for i, choice in ipairs(ORDERS) do if choice.Name == saved.Order then order = i end end
end

-- The lines for the save file.
function CommissionOrder.Saved()
    return ("    Order = %q,\n    Descending = %s,\n"):format(ORDERS[order].Name, descending)
end

-- Flipping only flips the main thing it goes by, and ones with no deadline or no mineral stay last.
-- Ones that come out even stay the way the game has them.
local function GoesFirst(a, b)
    local by = ORDERS[order].By
    for i, what in ipairs(by) do
        local one, other = a[what], b[what]
        if one ~= other then
            local hasNone = one == NO_MINERAL or other == NO_MINERAL or one == NO_DEADLINE or other == NO_DEADLINE
            if descending and i == 1 and not hasNone then return one > other end
            return one < other
        end
    end
    if descending and #by == 0 then return a.Place > b.Place end
    return a.Place < b.Place
end

-- MineralOf(quest) is the name of the mineral it wants, or nothing. It's slow, so it's only used if it's needed.
function CommissionOrder.Sort(list, mineralOf)
    for place, commission in ipairs(list) do
        local request = commission.Quest.CustomerRequest
        commission.Place = place
        commission.Due = request.DeadlineDay < 0 and NO_DEADLINE or request.DeadlineDay
        commission.Type = request.RequestType
        if ORDERS[order].Name == "Mineral" then
            local mineral = mineralOf(commission.Quest)
            commission.Mineral = mineral ~= "" and mineral:lower() or NO_MINERAL
        end
    end
    table.sort(list, GoesFirst)
end

return CommissionOrder

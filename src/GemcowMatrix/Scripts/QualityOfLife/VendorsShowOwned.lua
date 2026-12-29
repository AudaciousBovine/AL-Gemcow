--[[
    Vendors Show Owned
    Adds how many of each item you own beside the quantity, e.g. "3 (1)", when
    buying from the tea and tool vendors and when crafting.

    It runs when the game fills in a row of the list, and only changes text.
]]

local ByName = require("Framework.ByName")
local Found = require("Framework.Found")
local Localization = require("Framework.Localization")
local State = require("Framework.State.State")

local VendorsShowOwned = {}

local PAGE_CLASS = "/Game/AGCMC/CharacterAndItem/Pages/WBP_CharacterPage_Inventory.WBP_CharacterPage_Inventory_C"
local ROW_FUNCTION = PAGE_CLASS .. ":BindVirtualRow"

-- The game's own names. The long endings belong to the game and could change with an update.
local ITEM_FIELD = "Data_17_B034672D4F65A1A6CEF7DFB95097F2B0"
local HEADING_WIDGET = "WBP_GCMCText_1"

-- On the Craft Item screen the rows are blueprints, so count the item each one makes.
local CRAFT_STATE = 5

local gameHeading, ourHeading -- the game's "Quantity", and what we changed it to

local hookedAddress

local function SetText(textWidget, text)
    local library = StaticFindObject("/Script/Engine.Default__KismetTextLibrary")
    textWidget.TextBlock:SetText(library:Conv_StringToText(text))
end

local function GetText(textWidget)
    return textWidget.TextBlock:GetText():ToString()
end

local function IsAllowed(settings, state)
    for _, screen in ipairs(settings.Screens or {}) do
        if screen.Allow and screen.State == state then return true end
    end
    return false
end

local function CountOwned(item)
    local subsystem = Found.First("BP_CharacterSubsystem_C")
    if not (subsystem and subsystem:IsValid()) then return nil end
    local result = {}
    subsystem:GetNumOfItem(item, result)
    return tonumber(result.Num)
end

-- The list is shared with your own inventory, so the heading is also put back where it doesn't belong.
local function UpdateHeading(page, show)
    local treePath = ByName.PathOf(page.WidgetTree)
    local heading = StaticFindObject(treePath .. "." .. HEADING_WIDGET)
    if not (heading and heading:IsValid()) then return end

    local text = GetText(heading)
    if show and text ~= ourHeading then
        gameHeading, ourHeading = text, Localization.Text("Vendors.Owned", { heading = text })
        SetText(heading, ourHeading)
    elseif not show and ourHeading and text == ourHeading then
        SetText(heading, gameHeading)
    end
end

local function UpdateRow(row, state)
    local item = row.ItemData[ITEM_FIELD]
    if state == CRAFT_STATE and item and item:IsValid() then item = item.CraftTool end
    if not (item and item:IsValid()) then return end
    local owned = CountOwned(item)
    if not owned then error("the game's count couldn't be read") end

    local quantity = GetText(row.Text_Num):gsub("%s*%(%d+%)$", "")
    SetText(row.Text_Num, string.format("%s (%d)", quantity, owned))
end

function VendorsShowOwned.Start(context)
    local logged = {} -- each message once, not once per row
    local function LogOnce(text)
        if logged[text] then return end
        logged[text] = true
        context.Log(text)
    end

    local function Attempt(what, fn)
        local ok, err = pcall(fn)
        if not ok then LogOnce(what .. " didn't work: " .. tostring(err)) end
        return ok
    end

    local function OnRow(pageParam, rowParam)
        local page, row = pageParam:get(), rowParam:get()
        if not (page:IsValid() and row:IsValid()) then return end

        local settings = context.Active()
        local show = settings ~= nil and IsAllowed(settings, page.WindowState)
        Attempt("Changing the Quantity heading", function() UpdateHeading(page, show) end)
        if show and Attempt("Showing the owned count", function() UpdateRow(row, page.WindowState) end) then
            LogOnce("Showing owned counts.")
        end
    end

    local function Connect()
        local fn = StaticFindObject(ROW_FUNCTION)
        if not (fn and fn:IsValid()) or fn:GetAddress() == hookedAddress then return end
        RegisterHook(ROW_FUNCTION, function(page, row)
            Attempt("Reading a row", function() OnRow(page, row) end)
        end)
        hookedAddress = fn:GetAddress()
    end

    -- The list only exists once a save is loaded, so connect each time the player takes control.
    State.OnArrive(function() Attempt("Following the item list", Connect) end)
    ExecuteInGameThread(function() Attempt("Following the item list", Connect) end)
end

return VendorsShowOwned

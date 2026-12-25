--[[
    ItemMenus
    In the menus with a list of items, such as the Toolbox, presses the main button for an item. They're all the same
    window. Menus is the list of them, by name, and what the button does. The Careful ones use something up or spend
    money, so they need Shift.
]]

local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")
local Wait = require("QualityOfLife.SpaceInMenus.Wait")

local ItemMenus = {}

local IsReal = Pieces.IsReal
local ROW_CLASS = "WBP_ItemLine_C"
local FRAMES_TO_FILL_IN = 3 -- for the menu to show the item that was just picked

ItemMenus.Menus = {
    Toolbox = { What = "Taking out the tool" },
    Repair = { What = "Repairing the tool" },
    ["Craft Item"] = { What = "Crafting the item", UseFirst = true }, -- the second makes several
    Buy = { What = "Buying the item", Careful = true },
    Sell = { What = "Selling the item", Careful = true },
    ["Tea Table"] = { What = "Enjoying the indulgence", Careful = true },
    Deliver = { What = "Delivering the item", Careful = true },
}

local function RowPointedAt()
    for _, row in ipairs(FindAllOf(ROW_CLASS) or {}) do
        if IsReal(row) and IsReal(row.WBP_Button) and row.WBP_Button.Button:IsHovered() then return row end
    end
    return nil
end

-- The buttons under the item's details, only the ones you can see.
local function ItemButtons(page)
    local buttons, box = {}, page.VerticalBox_ItemButtons
    for i = 0, box:GetChildrenCount() - 1 do
        local holder = box:GetChildAt(i) -- the game puts each button inside another piece
        local button = IsReal(holder) and holder:IsVisible() and holder.WBP_Button
        if button and IsReal(button) and button:IsVisible() then buttons[#buttons + 1] = button end
    end
    return buttons
end

-- Works on the item you're pointing at, or else the one you've picked. What is for the log. UseFirst is for a menu
-- that can have more than one button, where the first is the right one.
function ItemMenus.Use(context, what, useFirst)
    local menu = State.Player().WBP_CharacterWindow
    if not IsReal(menu) or menu.InDestroy or not IsReal(menu.Page_Inventory) then return end
    local page, howMany = menu.Page_Inventory, menu.WBP_NumControl -- the window that asks how many
    if Pieces.IsShowing(howMany) then
        if PressOnce(howMany.Button_Num_Confirm) then context.Log(what .. ", confirmed how many.") end
        return
    end

    local row = RowPointedAt()
    local framesToWait = 0
    if row and row.SpawnIndex ~= page.ItemLineIndex_Selected then
        PressOnce(row.WBP_Button)
        framesToWait = FRAMES_TO_FILL_IN
    end
    local hasLogged = false
    Wait.For(context, what, function()
        framesToWait = framesToWait - 1
        if framesToWait > 0 then return false end
        local buttons = ItemButtons(page)
        if #buttons == 1 or (#buttons > 1 and useFirst) then
            if not PressOnce(buttons[1]) then return false end
            context.Log(what .. ".")
            return true
        end
        -- More than one means it can't be sure which is right, so it presses none of them.
        if #buttons > 1 and not hasLogged then
            hasLogged = true
            for _, button in ipairs(buttons) do context.Log("A button here: " .. button.Text:ToString()) end
        end
        return false
    end)
end

return ItemMenus

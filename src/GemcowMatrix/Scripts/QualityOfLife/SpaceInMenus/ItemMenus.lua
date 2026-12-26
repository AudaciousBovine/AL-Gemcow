--[[
    ItemMenus
    In the menus with a list of items, such as the Toolbox, presses the main button for an item. They're all the same
    window. Menus is the list of them, by name, and what the button does. The Careful ones use something up or spend
    money, so they need Quick Action. The JustOne ones do a single one, without asking how many. The
    OnlySelected ones ignore what you're pointing at, so you can't use up or pay for something by accident.
]]

local Actions = require("Framework.Actions")
local JustOne = require("QualityOfLife.SpaceInMenus.JustOne")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")
local Wait = require("QualityOfLife.SpaceInMenus.Wait")

local ItemMenus = {}

local IsReal = Pieces.IsReal
local ROW_CLASS = "WBP_ItemLine_C"
local FRAMES_TO_FILL_IN = 3 -- for the menu to show the item that was just picked
-- How long the game gets to ask how many. If you clicked the button before, the game presses it when you let go of
-- Space, which takes longer.
local FRAMES_TO_ASK, FRAMES_TO_LET_GO = 15, 60

-- Crafting has its own window that asks how many, on the Toolbench. The rest use the menu's.
local function CraftAmount() return State.Player().Pawn.BatchSelector end

ItemMenus.Menus = {
    Toolbox = { What = "Taking out the tool" },
    Repair = { What = "Repairing the tool" },
    ["Choose Exhibit"] = { What = "Displaying the item", OnlySelected = true },
    ["Craft Item"] = {
        What = "Crafting the item", UseFirst = true, JustOne = true, OnlySelected = true, AmountWindow = CraftAmount,
    },
    Buy = { What = "Buying the item", Careful = true, JustOne = true, OnlySelected = true },
    Sell = { What = "Selling the item", Careful = true, JustOne = true, OnlySelected = true },
    ["Tea Table"] = { What = "Enjoying the indulgence", Careful = true, OnlySelected = true },
    Deliver = { What = "Delivering the item", Careful = true, OnlySelected = true },
    ["Place in Slot"] = { What = "Placing the gem", Careful = true, OnlySelected = true }, -- at a stele
}

-- For any other list. There's no telling what its button does, so it needs Quick Action, like the ones that use
-- something up. It also never waits for a button, or picking something else in the meantime would use that instead.
ItemMenus.New = { What = "Using the item", OnlySelected = true, OnlyNow = true }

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

-- The menu's page of items, or nil if it isn't ready.
local function OpenPage()
    local menu = State.Player().WBP_CharacterWindow
    if not IsReal(menu) or menu.InDestroy or not IsReal(menu.Page_Inventory) then return nil end
    return menu.Page_Inventory, menu
end

-- The one to press, or nil. More than one means it can't be sure which is right, unless the action says it's the first.
local function MainButton(buttons, action)
    return (#buttons == 1 or action.UseFirst) and buttons[1] or nil
end

-- The button that the key would press for the item that's picked, or nil.
function ItemMenus.Button(action)
    local page = OpenPage()
    return page and MainButton(ItemButtons(page), action)
end

-- Works on the item you're pointing at if the menu allows it, or else the one you've picked. Action is one from the
-- list above. UseFirst is for a menu that can have more than one button, where the first is the right one.
function ItemMenus.Use(context, action)
    local what = action.What
    local page, menu = OpenPage()
    if not page then return end
    local function AmountWindow() -- the one that asks how many
        if action.AmountWindow then return action.AmountWindow() end
        return menu.WBP_NumControl
    end
    local howMany = AmountWindow()
    if Pieces.IsShowing(howMany) and not JustOne.IsDone(howMany) then
        if PressOnce(howMany.Button_Num_Confirm) then context.Log(what .. ", confirmed how many.") end
        return
    end

    local row = not action.OnlySelected and RowPointedAt()
    local framesToWait = 0
    if row and row.SpawnIndex ~= page.ItemLineIndex_Selected then
        PressOnce(row.WBP_Button)
        framesToWait = FRAMES_TO_FILL_IN
    end
    local hasLogged = false
    local framesToAsk -- once the button is pressed
    local function AnswerHowMany()
        local window = AmountWindow()
        if Pieces.IsShowing(window) and not JustOne.IsDone(window) then return JustOne.Answer(window, context.Log) end
        framesToAsk = framesToAsk - 1
        return framesToAsk <= 0 -- it doesn't always ask
    end
    Wait.For(context, what, function()
        if framesToAsk then return AnswerHowMany() end
        framesToWait = framesToWait - 1
        if framesToWait > 0 then return false end
        local buttons = ItemButtons(page)
        local button = MainButton(buttons, action)
        if button then
            local isGamePressing = Actions.IsGamePressing(button)
            if not PressOnce(button) then return action.OnlyNow == true end
            context.Log(what .. ", with the button " .. button.Text:ToString() .. ".")
            if not action.JustOne then return true end
            framesToAsk = isGamePressing and FRAMES_TO_LET_GO or FRAMES_TO_ASK
            return AnswerHowMany() -- right away, so the window is hidden before it's drawn
        end
        if #buttons > 1 and not hasLogged then
            hasLogged = true
            for _, other in ipairs(buttons) do context.Log("A button here: " .. other.Text:ToString()) end
        end
        return action.OnlyNow == true
    end, function()
        if framesToAsk then JustOne.Show(AmountWindow()) end -- one you can't see must not be left open
    end)
end

return ItemMenus

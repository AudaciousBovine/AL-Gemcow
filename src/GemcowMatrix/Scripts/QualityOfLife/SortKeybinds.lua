--[[
    Sort Keybinds
    Puts the keys on the game's Keybinds page under clearer headings, by where you use them.

    It only moves the game's own rows, so changing and resetting a key works like it always does. The page is made again
    each time the menu opens, so it's sorted the first time you look at it. The game's headings are hidden.
]]

local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local SortKeybinds = {}

local IsReal = Pieces.IsReal
local MENU_CLASS = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C" -- the main menu uses its settings too
local HEADING_CLASS = "/Game/AGCMC/MenuAndSetting/WBP_SettingSubTitle.WBP_SettingSubTitle_C"
local PAGE_OPENS = "Button_Setting_Keybinds" -- part of the name of what runs when you pick the page

-- Each heading's tag, then its keys in order, by the game's own names for them.
local GROUPS = {
    { "Keybinds.Gameplay", "MoveForward", "MoveBackward", "MoveLeft", "MoveRight", "Sprint", "TryInteract",
        "PocketWatch", "CloseTutorial" },
    { "Keybinds.Menu", "InventoryWindow", "AbilityWindow", "AdornmentWindow", "ReputationWindow", "CodexWindow",
        "QuickMove" },
    { "Keybinds.Station", "LeaveWorkPawn", "MonocleShow", "MonocleSwitch" },
    { "Keybinds.ToolMode", "ToolAdjust1", "ToolAdjust2", "ToolFunction", "CycleConsumable" },
    { "Keybinds.Storage", "RotateOre", "InspectOre", "ShowMineralTypes", "ShiftQuick" },
    { "Keybinds.Jewellery", "CompControlMove", "CompControlRotate", "CompControlScale" },
}
local OTHER = "Keybinds.Other" -- for any that an update adds

-- The game's name for the key on a row. Nil for a heading.
local function KeyOf(row)
    if row:GetClass():GetFName():ToString() ~= "WBP_SettingBar_C" then return nil end
    local box = row.NamedSlot:GetContent()
    return IsReal(box) and box.InputName:ToString() or "?"
end

local function AddHeading(list, controller, tag)
    local heading = Pieces.Make(HEADING_CLASS, controller)
    heading.Text = FText(Text(tag)) -- before it's added, because it reads this as it's drawn
    list:AddChild(heading)
end

local function Sort(menu)
    local list, controller = menu.VerticalBox_KeyBinds, menu:GetOwningPlayer()
    local headings, rows, byKey = {}, {}, {}
    for i = 0, list:GetChildrenCount() - 1 do
        local piece = list:GetChildAt(i)
        local key = KeyOf(piece)
        if key then
            rows[#rows + 1] = piece
            byKey[key] = piece
        else
            headings[#headings + 1] = piece
        end
    end
    for _, heading in ipairs(headings) do heading:SetVisibility(Pieces.HIDDEN) end

    -- Adding a row again moves it to the end.
    local moved = {}
    local function Move(row)
        list:AddChild(row)
        moved[row:GetAddress()] = true
    end
    for _, group in ipairs(GROUPS) do
        AddHeading(list, controller, group[1])
        for i = 2, #group do
            local row = byKey[group[i]]
            if row then Move(row) end
        end
    end
    local hasOther = false
    for _, row in ipairs(rows) do
        if not moved[row:GetAddress()] then
            if not hasOther then AddHeading(list, controller, OTHER) end
            hasOther = true
            Move(row)
        end
    end
end

function SortKeybinds.Start(context)
    local function OnPageOpens(menu)
        if not context.Active() then return end
        -- The game's first heading stays at the top, so once it's hidden, this page is done.
        if menu.VerticalBox_KeyBinds:GetChildAt(0):GetVisibility() == Pieces.HIDDEN then return end
        Sort(menu)
        context.Log("Sorted the Keybinds page.")
    end

    local followed -- the address of the menu's class, which can change when a save loads
    local function Connect()
        context.Attempt("Following the Keybinds page", function()
            local address = Pieces.Class(MENU_CLASS):GetAddress()
            if address == followed then return end
            followed = address
            Follow(MENU_CLASS, PAGE_OPENS, OnPageOpens, context.Attempt)
        end)
    end

    State.Follow(function()
        if State.Is("System") then Connect() end
    end)
    ExecuteInGameThread(Connect)
end

return SortKeybinds

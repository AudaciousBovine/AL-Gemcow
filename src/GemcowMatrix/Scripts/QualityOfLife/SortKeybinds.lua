--[[
    Sort Keybinds
    Puts the keys on the game's Keybinds page under clearer headings, by where you use them.

    It moves the game's own rows, so changing and resetting a key works like it always does. ExtraKeyRows makes the ones
    for our own keys. The page is made again each time the menu opens, so it's sorted the first time you look at it. The
    game's headings are hidden.
    Every key is shown as a keycap, like in the rest of the mod, and the reset buttons are icons, so they don't push the
    keys over.

    Right-clicking a key unbinds it. The game goes back to a key's default if it has
    none, so the game's own keys are set to one that hardly any keyboard has instead, and that one is made to do nothing.
    The game saves that like any other.
]]

local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local Follow = require("Framework.Follow")
local GameKeys = require("Framework.GameKeys")
local Icons = require("Framework.Icons")
local KeyGroups = require("Framework.KeyGroups")
local Keycap = require("Framework.Keycap")
local Pieces = require("Framework.Pieces")
local SilenceKey = require("Framework.SilenceKey")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local SortKeybinds = {}

local IsReal = Pieces.IsReal
local MENU_CLASS = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C" -- the main menu uses its settings too
local HEADING_CLASS = "/Game/AGCMC/MenuAndSetting/WBP_SettingSubTitle.WBP_SettingSubTitle_C"
local PAGE_OPENS = "Button_Setting_Keybinds" -- part of the name of what runs when you pick the page

-- Clearer names for some of the game's keys. Info is a new description, for one that we made do more.
local NAMES = {
    QuickMove = { Tag = "Keybinds.QuickTravel" },
    RotateOre = { Tag = "Keybinds.StorageAction", Info = "Keybinds.StorageAction.Info" },
    ToolFunction = { Tag = "Keybinds.ConsumableMenu" },
    CycleConsumable = { Tag = "Keybinds.CycleForward" },
}
-- The game's rows that are hidden while ours do their job, and the row of ours to look for.
local REPLACED = { ToolAdjust1 = "ToolSlidersBack1Key", ToolAdjust2 = "ToolSlidersBack1Key" }
local RESET_SIZE, RESET_GAP = 37.5, 10 -- as wide as the game makes it tall, and the game's space beside it
-- It goes over the empty space before the key instead of taking up its own, which would push the key over.
local RESET_EDGES = { Left = -RESET_SIZE - RESET_GAP, Top = -20, Right = RESET_GAP, Bottom = -20 }
local OTHER = "Keybinds.Other" -- for any that an update adds

-- By their full names, which have the menu they're in. A new menu's rows can get the addresses of ones that are gone.
local boxes = {} -- the game's key boxes on the page that's open
local renamed = {} -- the rows whose names change. Tag is the new one, or it only loses its first part.

local function PathOf(piece) return piece:GetClass():GetFullName():match("^%S+%s+(.+)$") end

-- A long name pushes the key over.
local function WithoutPrefix(name)
    return name:match("^.-:%s*(.+)$") or name:match("^.-：%s*(.+)$") -- Chinese and Japanese have a wider one
end

-- The game writes the name again each time the row is drawn, so this runs after that too.
local function Rename(row)
    local change = renamed[row:GetFullName()]
    if not change then return end
    local name = change.Tag and Text(change.Tag) or WithoutPrefix(row.Text_Name.Text:ToString())
    if not name then return end
    row.Text, row.Text_Name.Text = FText(name), FText(name)
    if change.Info then row.DetailText = FText(ExtraKeyRows.WithHint(Text(change.Info))) end
    row.Text_Name:Refresh()
end

-- The game's name for the key on a row. Nil for a heading.
local function KeyOf(row)
    if row:GetClass():GetFName():ToString() ~= "WBP_SettingBar_C" then return nil end
    local box = row.NamedSlot:GetContent()
    if not IsReal(box) then return "?" end
    boxes[box:GetFullName()] = { Box = box, Row = row }
    return box.InputName:ToString()
end

-- Its word becomes the tooltip.
local function UseResetIcon(row)
    local button = row.Button_Reset
    local word = button.Text:ToString()
    if word ~= "" then button.TooltipTextGCMC = FText(word) end
    button.Text, button.EnableIcon = FText(""), true
    Pieces.ChangeText(button.WBP_GCMCText_1, "")
    Pieces.ChangePicture(button, Icons.Path("Reset"))
    button.VerticalBox_Icon:SetVisibility(Pieces.CLICK_THROUGH)
    local box = button:GetParent()
    box:SetWidthOverride(RESET_SIZE)
    box.Slot:SetPadding(RESET_EDGES)
end

local function AddHeading(list, controller, tag)
    local heading = Pieces.Make(HEADING_CLASS, controller)
    heading.Text = FText(Text(tag)) -- before it's added, because it reads this as it's drawn
    list:AddChild(heading)
end

local function Sort(menu, attempt)
    local list, controller = menu.VerticalBox_KeyBinds, menu:GetOwningPlayer()
    local headings, rows, byKey = {}, {}, {}
    boxes, renamed = {}, {}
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
    for _, row in ipairs(rows) do
        attempt("Changing a row", function()
            UseResetIcon(row)
            row.DetailText = FText(ExtraKeyRows.WithHint(row.DetailText:ToString()))
        end)
    end
    for name, row in pairs(ExtraKeyRows.Make(menu, attempt)) do
        rows[#rows + 1] = row
        byKey[name] = row
    end
    for theirs, ours in pairs(REPLACED) do
        if byKey[theirs] and byKey[ours] then byKey[theirs]:SetVisibility(Pieces.HIDDEN) end
    end

    -- Adding a row again moves it to the end.
    local moved = {}
    local function Move(row)
        list:AddChild(row)
        moved[row:GetAddress()] = true
    end
    for _, group in ipairs(KeyGroups.Groups) do
        AddHeading(list, controller, group[1])
        for i = 2, #group do
            local key = group[i]
            local row = byKey[key]
            if row then
                local new = NAMES[key] or group.NoPrefix and {}
                if new then renamed[row:GetFullName()] = { Row = row, Tag = new.Tag, Info = new.Info } end
                Move(row)
            end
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
    attempt("Showing our keys", ExtraKeyRows.Show)
    for _, change in pairs(renamed) do
        attempt("Changing a name", function() Rename(change.Row) end)
        Follow(PathOf(change.Row), "Construct", Rename, attempt)
    end
end

-- Everything that can change which key a box shows, or how.
local PICKED = "OnKeySelected"
local BOX_CHANGES = { PICKED, "OnIsSelectingKeyChanged", "Construct", "Reset" }

local function OnBoxChanged(box)
    local known = boxes[box:GetFullName()]
    if not known then return end
    Keycap.ShowInBox(box)
    Rename(known.Row)
end

local FRAMES_TO_SAVE = 2 -- for the game to start using the new key

local function OnPicked(box)
    if not boxes[box:GetFullName()] then return end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_SAVE, function()
        if next(boxes) == nil then return end -- the menu closed
        Actions.ReadGameKeys()
        ExtraKeyRows.Redraw() -- one of ours may share it
    end)
end

-- The box only hears left clicks, so this looks for the one the mouse is on. While one is waiting for a new key, the
-- game takes the click as the key.
local function Unbind()
    for _, known in pairs(boxes) do
        local selector = IsReal(known.Box) and known.Box.InputKeySelector
        if selector and selector:IsHovered() and selector:GetIsSelectingKey() ~= true then
            local noKey = { KeyName = FName(GameKeys.NO_KEY) }
            selector:SetSelectedKey({ Key = noKey })
            -- The box only saves a key it was waiting for, so this does it the way its reset button does.
            known.Box:GetOwningPlayer():MapNewKey(known.Box.InputName, noKey)
            return
        end
    end
end

local function AddKeycaps(attempt)
    for _, known in pairs(boxes) do
        attempt("Drawing a keycap", function() Keycap.ShowInBox(known.Box) end)
    end
    local _, any = next(boxes)
    if not any then return end
    for _, name in ipairs(BOX_CHANGES) do Follow(PathOf(any.Box), name, OnBoxChanged, attempt) end
    Follow(PathOf(any.Box), PICKED, OnPicked, attempt)
end

function SortKeybinds.Start(context)
    ExtraKeyRows.Add({
        Name = "ClosePause", Words = "Keybinds.ClosePause", Info = "Keybinds.ClosePause.Info", Key = "ESCAPE",
    })

    local function OnPageOpens(menu)
        if not context.Active() then return end
        -- The game's first heading stays at the top, so once it's hidden, this page is done.
        if menu.VerticalBox_KeyBinds:GetChildAt(0):GetVisibility() == Pieces.HIDDEN then return end
        local start = os.clock()
        Sort(menu, context.Attempt)
        AddKeycaps(context.Attempt)
        context.Log(("Sorted the Keybinds page in %.0f ms."):format((os.clock() - start) * 1000))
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
        if State.Is("System") then return Connect() end
        boxes, renamed = {}, {}
        ExtraKeyRows.Forget()
        Keycap.ForgetBoxes()
    end)
    RegisterKeyBind(Key.RIGHT_MOUSE_BUTTON, function()
        ExecuteInGameThread(function()
            if State.Is("System") then context.Attempt("Unbinding a key", Unbind) end
        end)
    end)
    ExecuteInGameThread(Connect)
    -- Even while this feature is off, since keys can still be unbound from before.
    State.OnArrive(function()
        context.Attempt("Turning off the key for unbound ones", function() SilenceKey(GameKeys.NO_KEY) end)
    end)
end

return SortKeybinds

--[[
    Space In Menus
    Two keys press the main button of these menus, for what you're pointing at, or else what you've selected.
    - Space: starts work on an ore in the ore box, takes out, repairs and crafts tools, opens the list of what
      you can deliver at the hatch, opens a book in Items, confirms a wait, and presses Continue in dialogue. It
      never picks an answer.
      At a display cabinet, it chooses or replaces what's in a slot, and displays an item from the list.
      At an ore seller, it inspects an ore, then puts it back.
      Hold it to unlock an ability, a shop upgrade, a tool upgrade or a display cabinet.
    - Shift + Space: delivers, sells, buys, places a gem in a stele, and enjoys an indulgence at the tea table. These
      need Shift so you can't use something up by accident.
    In a list, those and crafting only work on what you've selected, not what you're pointing at. Ores go by what
    you're pointing at, like the game's own Shift + click.
    Crafting, buying and selling do just one. Click the button instead to choose how many.

    In a list of items that isn't one of these, Shift + Space presses the button for what's selected. If there's more
    than one, it writes their names in the log instead.

    It only does what's listed here. It presses the game's own button, so anything greyed out stays that way.
    How each one works is in its own file, in the SpaceInMenus folder.
]]

local FOLDER = "QualityOfLife.SpaceInMenus."
local Actions = require("Framework.Actions")
local Cabinet = require(FOLDER .. "Cabinet")
local ConfirmWait = require(FOLDER .. "ConfirmWait")
local Continue = require(FOLDER .. "Continue")
local DeliveryHatch = require(FOLDER .. "DeliveryHatch")
local HoldToUnlock = require(FOLDER .. "HoldToUnlock")
local ItemMenus = require(FOLDER .. "ItemMenus")
local OreBox = require(FOLDER .. "OreBox")
local OreSeller = require(FOLDER .. "OreSeller")
local ReadBook = require(FOLDER .. "ReadBook")
local Wait = require(FOLDER .. "Wait")

local SpaceInMenus = {}

function SpaceInMenus.Start(context)
    local settings = context.Active() or {}
    -- Button gives back the one the key would press, so it can show the key.
    local function Add(isCareful, place, what, run, button)
        Actions.Add({
            What = what, In = place, Context = context, Button = button,
            Key = isCareful and settings.CarefulKey or not isCareful and settings.Key or nil,
            Default = isCareful and "SHIFT+SPACE" or "SPACE",
            Run = function()
                if not Wait.IsWaiting() then run() end
            end,
        })
    end

    for _, isCareful in ipairs({ false, true }) do
        Add(isCareful, "Ore Box", "Using the ore box", function()
            OreBox.Use(context, isCareful)
        end, function() return OreBox.Button(isCareful) end)
        Add(isCareful, "Reception", "Using the seller's ore", function()
            OreSeller.Use(context, isCareful)
        end, function() return OreSeller.Button(isCareful) end)
    end
    for menu, action in pairs(ItemMenus.Menus) do
        Add(action.Careful or false, menu, action.What, function()
            ItemMenus.Use(context, action)
        end, function() return ItemMenus.Button(action) end)
    end
    Add(true, "Any New List", ItemMenus.New.What, function()
        ItemMenus.Use(context, ItemMenus.New)
    end, function() return ItemMenus.Button(ItemMenus.New) end)
    for menu, kind in pairs(HoldToUnlock.Units) do
        Add(false, menu, "Holding to unlock", function() HoldToUnlock.Use(context, kind) end)
    end
    Add(false, "Display Cabinet", "Using the cabinet", function() Cabinet.Use(context) end)
    Add(false, "Delivery Hatch", "Opening what you can deliver", function() DeliveryHatch(context) end)
    Add(false, "Dialogue", "Pressing Continue", function() Continue(context) end)
    Add(false, "Items", "Opening the book", function() ReadBook(context) end)
    Add(false, "Wait", "Confirming the wait", function() ConfirmWait(context) end)
    Cabinet.Start(context)
end

return SpaceInMenus

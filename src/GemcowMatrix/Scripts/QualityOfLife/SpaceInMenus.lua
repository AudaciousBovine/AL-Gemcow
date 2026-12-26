--[[
    Space In Menus
    One key presses the main button of these menus, for what you're pointing at, or else what you've selected.
    - By itself: starts work on an ore in the ore box, takes out, repairs and crafts tools, opens the list of what
      you can deliver at the hatch, opens a book in Items, confirms a wait, and presses Continue in dialogue. It
      never picks an answer.
      At a display cabinet, it chooses or replaces what's in a slot, and displays an item from the list.
      At an ore seller, it inspects an ore, then puts it back.
      Hold it to unlock an ability, a shop upgrade, a tool upgrade or a display cabinet.
    - With Quick Action held: delivers, sells, buys, places a gem in a stele, and enjoys an indulgence at the tea
      table. These need Quick Action so you can't use something up by accident.
    In a list, those and crafting only work on what you've selected, not what you're pointing at. Ores go by what
    you're pointing at, like the game's own Quick Action and click.
    Crafting, buying and selling do just one. Click the button instead to choose how many.

    In a list of items that isn't one of these, Quick Action and the key press the button for what's selected. If
    there's more than one, it writes their names in the log instead.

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

local WHAT = {
    ["Display Cabinet"] = "Using the cabinet", ["Delivery Hatch"] = "Opening what you can deliver",
    Dialogue = "Pressing Continue", Items = "Opening the book", Wait = "Confirming the wait",
}

function SpaceInMenus.Start(context)
    function context.Attempt(what, fn)
        local worked, problem = pcall(fn)
        if not worked then context.Log(what .. " didn't work: " .. tostring(problem)) end
    end

    -- Button gives back the one the key would press, so it can show the key. Line is for one in a conversation.
    local function Add(isCareful, place, what, run, button, line)
        local action = {
            What = what, In = place, Context = context, Button = button, Line = line,
            Setting = "Key", Default = "SPACE", Quick = isCareful,
            Run = function()
                if not Wait.IsWaiting() then run() end
            end,
        }
        Actions.Add(action)
        return action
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
        local action = Add(false, menu, "Holding to unlock", function() HoldToUnlock.Use(context, kind) end)
        HoldToUnlock.ShowKeys(context, menu, kind, function() return Actions.KeysOf(action) end)
    end
    for menu, file in pairs({ ["Display Cabinet"] = Cabinet, ["Delivery Hatch"] = DeliveryHatch, Dialogue = Continue,
        Items = ReadBook, Wait = ConfirmWait }) do
        Add(false, menu, WHAT[menu], function() file.Use(context) end, file.Button, file.Line)
    end
    Cabinet.Start(context)
end

return SpaceInMenus

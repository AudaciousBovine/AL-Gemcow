--[[
    Space In Menus
    A key presses the main button of these menus, for what you've selected, or else what you're pointing at. There are
    two, which can be the same one: Continue for conversations and questions, and Action for the rest. StoreOre uses
    Action too.
    - By itself: starts work on an ore in the ore box, takes out, repairs and crafts tools, opens the list of what
      you can deliver at the hatch, opens a book in Items, confirms a wait, and presses Continue in dialogue. It
      never picks an answer there. When the game asks if you're sure, Continue presses Confirm if that doesn't change
      anything (see QuestionKind), and the game's own key for closing a tutorial, which we call Dismiss, presses Cancel.
      While faceting, it opens the list of cuts, and picks the one you've selected.
      At a display cabinet, it chooses or replaces what's in a slot, and displays an item from the list.
      At an ore seller, it inspects an ore, then puts it back.
      Hold it to unlock an ability, a shop upgrade, a tool upgrade or a display cabinet.
    - With Quick Action held: delivers, sells, buys, starts faceting, places a gem in a stele, and enjoys an
      indulgence at the tea table. Continue also says yes to any question then, such as discarding an ore. These need
      Quick Action so you can't use something up by accident.
    In a list, the game always has something selected, so pointing doesn't count there. An ore seller is the other way
    around and goes by what you're pointing at first, like the game's own Quick Action and click.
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
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local FacetingOptions = require(FOLDER .. "FacetingOptions")
local HoldToUnlock = require(FOLDER .. "HoldToUnlock")
local ItemMenus = require(FOLDER .. "ItemMenus")
local OreBox = require(FOLDER .. "OreBox")
local OreSeller = require(FOLDER .. "OreSeller")
local Question = require(FOLDER .. "Question")
local ReadBook = require(FOLDER .. "ReadBook")
local Wait = require(FOLDER .. "Wait")

local SpaceInMenus = {}

local WHAT = {
    ["Display Cabinet"] = "Using the cabinet", ["Delivery Hatch"] = "Opening what you can deliver",
    Dialogue = "Pressing Continue", Items = "Opening the book",
    Wait = "Confirming the wait",
}

-- What each key is called in the settings.
local CONTINUE, ACTION = "ContinueKey", "ActionKey"
local DISMISS = { Row = "CloseTutorial", Path = "/Game/AGCMC/Input/InputActions/IA_CloseTutorial.IA_CloseTutorial",
    Default = "Z" }

function SpaceInMenus.Start(context)
    for _, setting in ipairs({ CONTINUE, ACTION }) do
        ExtraKeyRows.Add({
            Name = setting, Words = "Mod." .. setting, Info = "Mod." .. setting .. ".Info",
            Setting = "Features.ActionHotkeys." .. setting, Context = context,
        })
    end

    -- Button gives back the one the key would press, so it can show the key. Line is for one in a conversation.
    local function Add(setting, isCareful, place, what, run, button, line)
        local action = {
            What = what, In = place, Context = context, Button = button, Line = line,
            Row = setting, Setting = setting, Default = "SPACE", Quick = isCareful,
            Run = function()
                if not Wait.IsWaiting() then run() end
            end,
        }
        Actions.Add(action)
        return action
    end

    for _, isCareful in ipairs({ false, true }) do
        Add(ACTION, isCareful, "Ore Box", "Using the ore box", function()
            OreBox.Use(context, isCareful)
        end, function() return OreBox.Button(isCareful) end)
        Add(ACTION, isCareful, "Reception", "Using the seller's ore", function()
            OreSeller.Use(context, isCareful)
        end, function() return OreSeller.Button(isCareful) end)
        Add(ACTION, isCareful, FacetingOptions.NAME, "Using the faceting screen", function()
            FacetingOptions.Use(context, isCareful)
        end, function() return FacetingOptions.Button(isCareful) end)
        Add(CONTINUE, isCareful, Question.NAME, "Confirming", function()
            Question.Use(context, isCareful)
        end, function() return Question.Button(isCareful) end)
    end
    for menu, action in pairs(ItemMenus.Menus) do
        Add(ACTION, action.Careful or false, menu, action.What, function()
            ItemMenus.Use(context, action)
        end, function() return ItemMenus.Button(action) end)
    end
    Add(ACTION, true, "Any New List", ItemMenus.New.What, function()
        ItemMenus.Use(context, ItemMenus.New)
    end, function() return ItemMenus.Button(ItemMenus.New) end)
    for menu, kind in pairs(HoldToUnlock.Units) do
        local action = Add(ACTION, false, menu, "Holding to unlock", function()
            HoldToUnlock.Use(context, kind)
        end)
        HoldToUnlock.ShowKeys(context, menu, kind, function() return Actions.KeysOf(action) end)
    end
    for menu, file in pairs({ ["Display Cabinet"] = Cabinet, ["Delivery Hatch"] = DeliveryHatch, Dialogue = Continue,
        Items = ReadBook, Wait = ConfirmWait }) do
        Add(file == Continue and CONTINUE or ACTION, false, menu, WHAT[menu], function()
            file.Use(context)
        end, file.Button, file.Line)
    end
    Actions.Add({
        What = "Cancelling", In = Question.NAME, Context = context, Row = DISMISS.Row, GameKey = DISMISS.Path,
        Default = DISMISS.Default, Run = Question.Cancel,
    })
    Cabinet.Start(context)
    FacetingOptions.Start(context)
    Question.Start(context)
end

return SpaceInMenus

--[[
    Menus
    The list of menus, and how each one is noticed. Watch does the noticing, so everything else hears about every
    menu the same way. There are three kinds:

    BY_MOUSE: the game's own signal. A menu asks for the mouse by name when it opens, and gives it back when it closes.
    BY_FUNCTION: the game runs one function when it opens and one when it closes. One without Closes only says when it
    opens, so it's looked at until it's gone.
    SILENT: it says nothing, so it's noticed being made, then looked at until it's gone.

    TurnsOn is the states it turns on while it's open. One without a Name isn't a menu and only does that.
    Typing is for any window you can type in, whether or not you are.
    KindOf is for a window with more than one use. It gives back which kind it is, if it's a special one.
]]

local Pieces = require("Framework.Pieces")

local Menus = {}

local MENU = { "Menu" }
local OPTIONS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local QUESTS = "/Game/AGCMC/Quest/BP_QuestSubsystem.BP_QuestSubsystem_C"
local QUESTION = "/Game/AGCMC/UIMisc/WBPs/WBP_ConfirmWindow.WBP_ConfirmWindow_C"
local QUEST_PANEL = "/Game/AGCMC/Narrative/Request/WBP_QuestPanel.WBP_QuestPanel_C"

-- Many menus are one window, and it has a number for which one it's showing.
local SHARED_WINDOW = {
    [1] = "Toolbox", [2] = "Buy", [3] = "Repair", [4] = "Upgrade Tools", [5] = "Craft Item", [6] = "Choose Exhibit",
    [7] = "Gem Case", [8] = "Choose Facet Cut", [9] = "Sell", [10] = "Tea Table", [13] = "Deliver",
    [15] = "Place in Slot",
}
local CHARACTER_MENU = 0
local PAGES = { [0] = "Abilities", [1] = "Items", [2] = "Jewellery", [4] = "Deeds", [5] = "Codex" }

-- Read each time it's asked for, since changing page isn't announced.
local function SharedWindowName(controller)
    local window = Pieces.IsReal(controller) and controller.WBP_CharacterWindow
    if not Pieces.IsReal(window) then return "?Shared Window" end
    local number, page = window.WindowState, window.CharacterWindowField
    if number == CHARACTER_MENU then return PAGES[page] or "?Page " .. tostring(page) end
    return SHARED_WINDOW[number] or "?Shared Window " .. tostring(number)
end

local function SharedWindowKind(name) return name:find("^%?Shared Window %d") and "Any New List" or nil end

Menus.BY_MOUSE = {
    CharacterWindow = { Name = SharedWindowName, KindOf = SharedWindowKind, TurnsOn = MENU },
    Dialogue = { Name = "Dialogue", TurnsOn = { "Dialogue" } },
    PauseMenu = { Name = "Pause Menu", TurnsOn = { "System", "Paused" } },
    HouseUpgrade = { Name = "Shop Upgrades", TurnsOn = MENU },
    Radio = { Name = "Radio", TurnsOn = MENU },
    TimeProceed = { Name = "Wait", TurnsOn = MENU },
    WBP_Log_C = { Name = "Calendar", TurnsOn = MENU },
    WBP_ReservePocket_C = { Name = "Reserve Fund", TurnsOn = MENU },
    ReserveDrawerTransition = { TurnsOn = { "Loading" } }, -- the drawer sliding open, just before the Reserve Fund
    QuickMove = { TurnsOn = {} }, -- Map Travel's click to walk. You're only walking around.
    TutorialBigWindow = { Name = "Tutorial", TurnsOn = MENU },
    TutorialReviewBigWindow = { Name = "Tutorial", TurnsOn = { "System" } }, -- from the pause menu
    GemcowBezel = { Name = "Bezel", TurnsOn = { "Paused", "Typing" } }, -- its settings, which our own mod asks for
}

Menus.BY_FUNCTION = {
    {
        Name = "Faceting Options", TurnsOn = MENU,
        Opens = { Class = OPTIONS, Function = "Construct" },
        Closes = { Class = OPTIONS, Function = "CustomDestroy" },
    },
    {
        -- It's the Delivery Hatch's window, so that window being made doesn't mean you're comparing.
        Name = "Compare Commissions", TurnsOn = MENU,
        Opens = { Class = QUESTS, Function = "OpenProductionReference" },
        Closes = { Class = QUEST_PANEL, Function = "CustomDestroy" },
    },
    { Name = "Question", TurnsOn = MENU, Opens = { Class = QUESTION, Function = "Construct" } }, -- are you sure?
}

Menus.SILENT = {
    { Name = "Jewellery Preset", TurnsOn = { "Menu", "Typing" }, Class = "/Script/GCMC.AdornmentPresetDialog" },
}

-- Some names end in a number that's different each time.
function Menus.OfMouseName(name) return Menus.BY_MOUSE[(name:gsub("_%d+$", ""))] end

return Menus

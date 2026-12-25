--[[
    Places
    The list of places you can be (contexts), by what the game has you controlling there. In the World that's your
    character, and at a station it's the station itself. Places.Of(class) gives the one for a class's name.

    TurnsOn is the states a place turns on while you're in it.
]]

local Places = {}

local STANDING, SITTING = { "Standing" }, { "Sitting" }

Places.WORLD = { Name = "World", TurnsOn = STANDING }
Places.MAIN_MENU = { Name = "Main Menu", TurnsOn = { "System" } }

local BY_CLASS = {
    BP_GCMCCharacter_C = Places.WORLD,
    BP_MenuPawn_C = Places.MAIN_MENU,

    BP_ReceptionTable_C = { Name = "Reception", TurnsOn = SITTING },
    BP_RequestWindow_C = { Name = "Delivery Hatch", TurnsOn = SITTING },
    BP_Workbench_C = { Name = "Workbench", TurnsOn = SITTING },
    BP_FacetingTable_C = { Name = "Faceting Table", TurnsOn = SITTING },
    BP_ToolStation_C = { Name = "Toolbench", TurnsOn = SITTING },
    BP_AdornmentWorkbench_C = { Name = "Jewelry Station", TurnsOn = SITTING },
    BP_OreCrusher_C = { Name = "Ore Crusher", TurnsOn = SITTING },
    BP_OreStorage_C = { Name = "Ore Box", TurnsOn = SITTING },
    BP_Bed_C = { Name = "Bed", TurnsOn = SITTING },
    BP_Monolith_C = { Name = "Stele", TurnsOn = SITTING },
}

-- Each kind of cabinet has its own class, but they all start the same.
local CABINET, CABINET_CLASS = { Name = "Display Cabinet", TurnsOn = SITTING }, "^BP_DisplayCabinetCtl_"

-- The names places use when they ask the game for the mouse. The class already says where you are, so these
-- are only here to tell them apart from menus.
local MOUSE_NAMES = {
    ReceptionTable = true, RequestWindow = true, Workbench = true, FacetingTable = true, ToolStation = true,
    OreStorage = true, Sleep = true, Monolith = true, DisplayCabinet = true,
}

-- One that isn't on the list gets a ? and the game's name for it, so it shows up in the log.
function Places.Of(class)
    if BY_CLASS[class] then return BY_CLASS[class] end
    if class:find(CABINET_CLASS) then return CABINET end
    return { Name = "?" .. class, TurnsOn = SITTING }
end

function Places.IsMouseName(name) return MOUSE_NAMES[name] == true end

return Places

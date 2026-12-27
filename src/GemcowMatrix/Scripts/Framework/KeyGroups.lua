--[[
    Key Groups
    Every key on the Keybinds page, under its heading and in order. On our settings screen, KeyRows has a subtab for
    each heading. SortKeybinds uses them on the game's page. When a key is used more than once, the one that's higher up
    comes first (see SharedKeys).

    KeyGroups.Groups is each heading's tag, then its keys, by the game's own names for them or the names of our rows.
    KeyGroups.Place(name) is how far down the page a key is.
    KeyGroups.Game is where the game's keys do something of their own at the same time as ours, by the same names. Path
    is the game's input action, and Default is its key until the real one can be read. Hands is for one that needs a
    tool.
    KeyGroups.Names is clearer names for some of the game's keys. Tag is the new one, and Info is a new description, for
    one that we made do more. KeyGroups.WithoutPrefix(name) is what NoPrefix does.
    KeyGroups.Replaced is the game's keys that ours took over from, and the row of ours to look for.
    KeyGroups.Freed is the game's keys whose second one ours took over, and the row of ours to look for.
    KeyGroups.Defaults is what the game's keys start as, by our names for them. It only decides whether to show Reset,
    which asks the game.
]]

local KeyGroups = {}

-- The game starts some names with where they're used, such as "Jewellery Editing: ". NoPrefix takes that off, since the
-- heading already says it.
KeyGroups.Groups = {
    -- These work almost anywhere.
    { "Keybinds.General", "ClosePause", "PocketWatch", "CloseTutorial", "CharacterMenu", "ContinueKey" },
    -- The pages of your own menu.
    { "Keybinds.Character", "InventoryWindow", "AbilityWindow", "AdornmentWindow", "ReputationWindow", "CodexWindow" },
    -- While walking around.
    { "Keybinds.Gameplay", "MoveForward", "MoveBackward", "MoveLeft", "MoveRight", "Sprint", "Crouch",
        "TryInteract", "QuickMove" },
    { "Keybinds.Station", "LeaveWorkPawn", "LeftKey", "RightKey", "ActionKey", "CommissionsBar",
        "ShiftQuick", "MonocleShow", "MonocleSwitch" },
    { "Keybinds.Storage", "RotateOre", "DiscardOre", "InspectOre", "ShowMineralTypes" },
    -- With a tool in your hand.
    { "Keybinds.ToolMode", "PutToolDown", "ToolSlidersBack1Key", "ToolSlidersForward1Key", "ToolSlidersBack2Key",
        "ToolSlidersForward2Key", "ToolAdjust1", "ToolAdjust2", "ToolFunction", "CycleConsumable",
        "CycleBack" },
    { "Keybinds.Jewellery", "CompControlMove", "CompControlRotate", "CompControlScale", NoPrefix = true },
}

local INPUT = "/Game/AGCMC/Input/InputActions/"
local TOOL_BENCHES = { "Workbench", "Reception" }
local STATIONS = {
    "Workbench", "Reception", "Faceting Table", "Toolbench", "Jewelry Station", "Ore Crusher", "Ore Box",
    "Delivery Hatch", "Display Cabinet",
}
local STANDING_TOO = { "World", table.unpack(STATIONS) }

KeyGroups.Game = {
    { Name = "PocketWatch", Path = INPUT .. "IA_PocketWatch", Default = "T", Places = STANDING_TOO },
    { Name = "AbilityWindow", Path = INPUT .. "IA_AbilityWindow", Default = "U", Places = STANDING_TOO },
    { Name = "AdornmentWindow", Path = INPUT .. "IA_JewelryWindow", Default = "O", Places = STANDING_TOO },
    { Name = "ReputationWindow", Path = INPUT .. "IA_ReputationWindow", Default = "P", Places = STANDING_TOO },
    { Name = "CodexWindow", Path = INPUT .. "IA_CodexWindow", Default = "C", Places = STANDING_TOO },
    { Name = "QuickMove", Path = INPUT .. "IA_QuickMove", Default = "H", Places = { "World" } },
    { Name = "LeaveWorkPawn", Path = INPUT .. "IA_LeaveWorkPawn", Default = "S", Places = STATIONS },
    { Name = "MonocleShow", Path = INPUT .. "IA_Monocle_Show", Default = "F", Places = STATIONS },
    { Name = "MonocleSwitch", Path = INPUT .. "IA_Monocle_Switch", Default = "V", Places = STATIONS },
    { Name = "RotateOre", Path = INPUT .. "IA_RotateOre", Default = "R", Places = { "Ore Box" } },
    { Name = "InspectOre", Path = INPUT .. "IA_InspectOre", Default = "MIDDLE_MOUSE_BUTTON", Places = { "Ore Box" } },
    { Name = "ToolFunction", Path = INPUT .. "IA_ToolFunction", Default = "B", Places = TOOL_BENCHES, Hands = "Tool" },
    { Name = "CycleConsumable", Path = INPUT .. "IA_CycleConsumable", Default = "G", Places = TOOL_BENCHES,
        Hands = "Tool" },
}

KeyGroups.Names = {
    QuickMove = { Tag = "Keybinds.QuickTravel" },
    RotateOre = { Tag = "Keybinds.StorageAction", Info = "Keybinds.StorageAction.Info" },
    ToolFunction = { Tag = "Keybinds.ConsumableMenu" },
    CycleConsumable = { Tag = "Keybinds.CycleForward" },
}

KeyGroups.Replaced = { ToolAdjust1 = "ToolSlidersBack1Key", ToolAdjust2 = "ToolSlidersBack1Key" }

KeyGroups.Freed = { InventoryWindow = "CharacterMenu" }

KeyGroups.Defaults = {
    MoveForward = "W", MoveBackward = "S", MoveLeft = "A", MoveRight = "D", Sprint = "LEFT_SHIFT",
    ToolAdjust1 = "Q", ToolAdjust2 = "E", ShowMineralTypes = "LEFT_ALT", ShiftQuick = "LEFT_SHIFT",
    CloseTutorial = "Z", InventoryWindow = "I", CompControlMove = "W", CompControlRotate = "E", CompControlScale = "R",
}
for _, theirs in ipairs(KeyGroups.Game) do KeyGroups.Defaults[theirs.Name] = theirs.Default end

local places, count = {}, 0
for _, group in ipairs(KeyGroups.Groups) do
    for i = 2, #group do
        count = count + 1
        places[group[i]] = count
    end
end

function KeyGroups.WithoutPrefix(name)
    return name:match("^.-:%s*(.+)$") or name:match("^.-：%s*(.+)$") -- Chinese and Japanese have a wider one
end

function KeyGroups.Place(name) return places[name] or math.huge end

return KeyGroups

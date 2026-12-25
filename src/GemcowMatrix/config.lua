-- Gemcow Matrix settings
-- Change true to false (or back) and save this file. If the game is running, open and close the
-- pause menu and the change is in. The main switches are also in Gemcow Settings.

return {
    -- Turns the whole mod on or off.
    Enabled = true,

    Features = {

        -- Get Up closes the screens listed below, the same way Escape does.
        GetUpExitsMore = {
            Enabled = true,

            -- The Get Up list. Only screens marked true are closed.
            -- Anything not listed here works the way the game made it.
            Screens = {
                { Name = "Calendar",      Allow = true, Window = "WBP_Log_C" },
                { Name = "Waiting time",  Allow = true, Window = "WBP_TimeProceed_C" },
                { Name = "Radio",         Allow = true, Window = "WBP_Radio_C" },
                { Name = "Shop upgrades", Allow = true, Window = "WBP_HouseUpgrade_C" },
                { Name = "Picking an ore to facet", Allow = true, Station = "OrePick" },      -- goes back to the table
                { Name = "Faceting options",        Allow = true, Station = "FacetOptions" }, -- goes back to the ore box
                { Name = "Compare commissions",     Allow = true, Station = "CompareCommissions" },
                { Name = "Reserve fund",  Allow = true, Window = "WBP_ReservePocket_C" },
                { Name = "Dialogue",      Allow = true, Station = "Dialogue" },

                -- These all share one window. State and Page tell them apart.
                { Name = "Toolbox",       Allow = true, Window = "WBP_CharacterWindow_C", State = 1 },
                { Name = "Tool repair",   Allow = true, Window = "WBP_CharacterWindow_C", State = 3 },
                { Name = "Upgrade tools", Allow = true, Window = "WBP_CharacterWindow_C", State = 4 },
                { Name = "Craft item",    Allow = true, Window = "WBP_CharacterWindow_C", State = 5 },
                { Name = "Choose facet cut", Allow = true, Window = "WBP_CharacterWindow_C", State = 8 },
                { Name = "Gem case",      Allow = true, Window = "WBP_CharacterWindow_C", State = 7 },
                { Name = "Buy",           Allow = true, Window = "WBP_CharacterWindow_C", State = 2 },
                { Name = "Sell",          Allow = true, Window = "WBP_CharacterWindow_C", State = 9 },
                { Name = "Tea table",     Allow = true, Window = "WBP_CharacterWindow_C", State = 10 },
                { Name = "Deliver commission", Allow = true, Window = "WBP_CharacterWindow_C", State = 13 },
                { Name = "Abilities",     Allow = true, Window = "WBP_CharacterWindow_C", State = 0, Page = 0 },
                { Name = "Items",         Allow = true, Window = "WBP_CharacterWindow_C", State = 0, Page = 1 },
                { Name = "Jewellery",     Allow = true, Window = "WBP_CharacterWindow_C", State = 0, Page = 2 },
                { Name = "Deeds",         Allow = true, Window = "WBP_CharacterWindow_C", State = 0, Page = 4 },
                { Name = "Codex",         Allow = true, Window = "WBP_CharacterWindow_C", State = 0, Page = 5 },
            },
        },

        -- Shows how many you own beside the quantity, like "3 (1)".
        VendorsShowOwned = {
            Enabled = true,
            Screens = {
                { Name = "Buying from vendors", Allow = true, State = 2 },
                { Name = "Craft item",          Allow = true, State = 5 },
            },
        },

        -- Only you choose which quest is tracked. Getting a new quest or loading a save doesn't change it.
        DontAutoTrackQuests = {
            Enabled = true,
        },

        -- Which tutorial popups you get, and whether to skip the guided lesson on your first rock sample.
        SkipTutorials = {
            -- Turning this off also stops it remembering which ones you've seen.
            Enabled = true,

            -- "Enabled" shows them like the game normally does, "NewOnly" only shows ones you haven't
            -- seen on any save, and "Disabled" closes them all as soon as they open.
            Show = "Enabled",
        },

        -- While you're sitting at a station, moves you to the one on the left or right.
        -- Changing a key needs a game restart.
        SwitchStations = {
            Enabled = true,
            LeftKey = "A",
            RightKey = "D",
        },

        -- Puts the tool you're holding back, at the Workbench or Reception. Changing the key needs a game restart.
        PutToolDown = {
            Enabled = true,
            Key = "W",
        },

        -- At the Workbench, stores the ore, or only the small ones. Changing a key needs a game restart.
        StoreOre = {
            Enabled = true,
            OreKey = "SPACE",
            SmallOresKey = "SHIFT+SPACE",
        },

        -- Presses the main button of a menu, for what you're pointing at or have selected. Key works on ores,
        -- and takes out, repairs and crafts tools. CarefulKey delivers, sells, buys and enjoys. Changing a key
        -- needs a game restart.
        SpaceInMenus = {
            Enabled = true,
            Key = "SPACE",
            CarefulKey = "SHIFT+SPACE",
        },

        -- A bar at your stations that lists the commissions you've accepted.
        CommissionsBar = {
            Enabled = true,

            -- How big the button is when the bar is minimized.
            -- "Small" matches the trash can at the ore box, "Medium" matches the X that closes menus,
            -- and "Large" matches the leave button.
            ToggleSize = "Large",

            -- false: the bar remembers a separate spot for each station and menu.
            -- true: they all use the same spot.
            SharedLocation = true,
        },
    },
}

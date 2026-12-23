-- Gemcow Matrix settings
-- Change true to false (or back) and save this file. If the game is running, open and close the
-- pause menu and the change is in. The main switches are also in Gemcow Settings - Mod Manager.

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

                -- These all share one window. State and Page tell them apart.
                { Name = "Toolbox",       Allow = true, Window = "WBP_CharacterWindow_C", State = 1 },
                { Name = "Tool repair",   Allow = true, Window = "WBP_CharacterWindow_C", State = 3 },
                { Name = "Upgrade tools", Allow = true, Window = "WBP_CharacterWindow_C", State = 4 },
                { Name = "Craft item",    Allow = true, Window = "WBP_CharacterWindow_C", State = 5 },
                { Name = "Choose facet cut", Allow = true, Window = "WBP_CharacterWindow_C", State = 8 },
                { Name = "Gem case",      Allow = true, Window = "WBP_CharacterWindow_C", State = 7 },
                { Name = "Tea table",     Allow = true, Window = "WBP_CharacterWindow_C", State = 10 },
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

        -- Adds a pin to commissions you've accepted. The pinned one stays on screen at your stations.
        PinnedCommissions = {
            Enabled = true,
        },
    },
}

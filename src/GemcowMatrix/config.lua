-- Gemcow Matrix settings
-- Change true to false (or back) and save this file. If the game is running, open and close the
-- pause menu and the change is in. The main switches are also in Gemcow Setting.
-- A key set to "NONE" is unbound. If one key does more than one thing in the same place, the one that's higher up on
-- the Keybinds page only needs the key, the next one needs Quick Action held too, and a third one needs Ctrl.
-- Each key can have a second one, right under it. Either of them works.

return {
    -- Turns the whole mod on or off.
    Enabled = true,

    Features = {

        -- Get Up closes any menu, the same way Escape does.
        GetUpExitsMore = {
            Enabled = true,

            -- The Get Up list. Mark one false and Get Up leaves it alone. Change true or false, but not the names.
            -- Menus that aren't listed here are closed too.
            Screens = {
                { Name = "Calendar", Allow = true },
                { Name = "Wait", Allow = true },
                { Name = "Radio", Allow = true },
                { Name = "Shop Upgrades", Allow = true },
                { Name = "Reserve Fund", Allow = true },
                { Name = "Dialogue", Allow = true },
                { Name = "Picking an Ore to Facet", Allow = true }, -- goes back to the table
                { Name = "Faceting Options", Allow = true }, -- goes back to the ore box
                { Name = "Compare Commissions", Allow = true },
                { Name = "Toolbox", Allow = true },
                { Name = "Repair", Allow = true },
                { Name = "Upgrade Tools", Allow = true },
                { Name = "Craft Item", Allow = true },
                { Name = "Choose Facet Cut", Allow = true },
                { Name = "Gem Case", Allow = true },
                { Name = "Buy", Allow = true },
                { Name = "Sell", Allow = true },
                { Name = "Tea Table", Allow = true },
                { Name = "Deliver", Allow = true },
                { Name = "Place in Slot", Allow = true }, -- a stele's gem slot
                { Name = "Abilities", Allow = true },
                { Name = "Items", Allow = true },
                { Name = "Jewellery", Allow = true },
                { Name = "Deeds", Allow = true },
                { Name = "Codex", Allow = true },
                { Name = "Tutorial", Allow = false }, -- it has its own key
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

        -- Gemcow Menus: our own main menu, New Game window, pause menu, Settings and Mod Configuration screens.
        -- The Keybinds settings are in the main menu too, so you don't have to load a save first. Turn this off to get
        -- the game's back.
        MainMenu = {
            Enabled = true,

            -- Where the icon and words are in the main menu's big buttons: "Centre" or "Left".
            Align = "Centre",

            -- The same, for the pause menu.
            PauseAlign = "Centre",

            -- The same, for the tabs in Mod Configuration.
            SystemAlign = "Centre",

            -- How far the words by the mouse are from the middle of the pointer, sideways and up or down. They switch
            -- sides by themselves when there's no room.
            TooltipX = 0,
            TooltipY = 16,
        },

        -- Our own save system. Before anything else, it copies all your saves to GemcowBackups, beside the game's
        -- SaveGames folder. It does that each time you turn this on, and when the game updates. It keeps the very first
        -- backup and the newest 5.
        SaveSystem = {
            Enabled = true,

            -- How many of each to keep for each playthrough: "1", "3", "5", "10", "20" or "All". At the limit, a new
            -- one takes the oldest one's place. Any you already have over that stay until you delete them. Saves you
            -- make yourself have no limit.
            KeepQuick = "3",
            KeepAuto = "3",
            KeepDaily = "All",

            -- Saves right away, without asking for a name.
            QuickSaveKey = "F5",
            SecondQuickSaveKey = "NONE",

            -- Loads the newest quick save of the playthrough you're in, right away and without asking. Anything you
            -- haven't saved is lost.
            QuickLoadKey = "F9",
            SecondQuickLoadKey = "NONE",
        },

        -- Shows the mod's keycaps and your real keys in the game's own hints, such as the list in the corner.
        KeyHints = {
            Enabled = true,
        },

        -- Only you choose which quest is tracked. Getting a new quest or loading a save doesn't change it.
        DontAutoTrackQuests = {
            Enabled = true,

            -- Lets the game pick one for you after all, like it normally does.
            AutoTrack = false,
        },

        -- Which tutorial popups you get, and whether to skip the guided lessons.
        SkipTutorials = {
            -- Turning this off also stops it remembering which ones you've seen.
            Enabled = true,

            -- "Enabled" shows them like the game normally does, "NewOnly" only shows ones you haven't
            -- seen on any save, and "Disabled" closes them all as soon as they open.
            Show = "Enabled",

            -- Skips the guided lessons: the one on your first rock sample, and the Jewelry Station's guide.
            SkipQuests = false,
        },

        -- The Jewelry Station only gives you its free copper and gem if you start its guide. Your save notes it, so
        -- turning it off later doesn't bring them back.
        NoFreeJewelleryKit = {
            Enabled = false,
        },

        -- While you're sitting at a station, moves you to the one on the left or right.
        SwitchStations = {
            Enabled = true,
            LeftKey = "A",
            SecondLeftKey = "NONE",
            RightKey = "D",
            SecondRightKey = "NONE",
        },

        -- Puts the tool you're holding back, at the Workbench or Reception.
        PutToolDown = {
            Enabled = true,
            Key = "W",
            SecondKey = "NONE",
        },

        -- Keys that move the sliders on the tool you're holding, such as hardness and toughness. 1 is the slider on the
        -- left. A key for slider 2 that's also used for slider 1 needs Quick Action held too.
        ToolSliders = {
            Enabled = true,
            Back1Key = "Q",
            SecondBack1Key = "NONE",
            Forward1Key = "E",
            SecondForward1Key = "NONE",
            Back2Key = "Q",
            SecondBack2Key = "NONE",
            Forward2Key = "E",
            SecondForward2Key = "NONE",
        },

        -- Goes back to the kind of consumable before, in the tool you're holding. If it's the same as the game's key
        -- for going forward, it needs Quick Action held too.
        CycleBack = {
            Enabled = true,
            Key = "G",
            SecondKey = "NONE",
        },

        -- A key that opens your menu on the page you had open last, and closes it again. While this is on, Tab isn't a
        -- second key for Items anymore.
        CharacterMenu = {
            Enabled = true,
            Key = "TAB",
            SecondKey = "NONE",
        },

        -- A key to crouch, and to stand up again. It works while you're walking around.
        Crouch = {
            Enabled = true,
            Key = "LEFT_CONTROL",
            SecondKey = "NONE",
        },

        -- Keys that press the main button for you, for what you're pointing at or have selected. The buttons show which
        -- key it is. They can all be the same key.
        ActionHotkeys = {
            Enabled = true,

            -- Continues a conversation.
            ContinueKey = "SPACE",
            SecondContinueKey = "NONE",

            -- Presses the main button for ores, tools and menus: it works on and stores ores, and takes out, repairs
            -- and crafts tools. Hold it to unlock things. With Quick Action held too, it stores small ores, delivers,
            -- sells, buys and enjoys. Quick Action is Left Shift, unless you change it in the game's settings.
            ActionKey = "SPACE",
            SecondActionKey = "NONE",
        },

        -- With Quick Action held, discards an ore in the ore box or on the Workbench. The game still asks first.
        DiscardOre = {
            Enabled = true,
            Key = "X",
            SecondKey = "NONE",
        },

        -- Our own version of the bar at the top of the ore box. Turn this off to get the game's back.
        OreBoxBar = {
            Enabled = true,
        },

        -- While ores are selected in the ore box, the keys to sell and discard work on all of them. Both ask first.
        SelectedOres = {
            Enabled = true,
        },

        -- A bar at your stations that lists the commissions you've accepted.
        CommissionsBar = {
            Enabled = true,

            -- Shrinks the bar to a small button, and brings it back.
            ToggleKey = "J",
            SecondToggleKey = "NONE",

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

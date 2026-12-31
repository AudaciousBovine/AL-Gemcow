# Gemcow Matrix - Core and Quality of Life changelog

## 1.0.0 - First Release - 2026-12-21

### FEATURES
#### Get Up Exits More
- "Get Up" key now closes any menu, including the Calendar, Radio, Tea Table, Toolbox, Faceting, Shop Upgrades and all of your own Menus. Any of them can be turned off in `config.lua`.
- In dialogue, "Get Up" leaves the conversation if you're allowed to.
- While Faceting, "Get Up", Escape and the Leave button now go back one step at a time (Faceting Options, Ore Box, Table) instead of standing you up.
- Follows whatever key "Get Up" is set to in the game's settings.
- On/off settings for the whole mod, and for each feature. Changes take effect when you close Mod Configuration, or the pause menu if you changed the file yourself.

#### Switch Stations
- While sitting at a station, "A" and "D" move you to the one on the left or right without standing up: Jewelry Station, Faceting Table, Workbench, Toolbench, Ore Crusher and Reception.
- Skips the ones you haven't unlocked yet. When you get up, you're standing behind the station you moved to.
- Does nothing while you're holding a tool or a menu is open. Both keys can be changed in the mod's settings.

#### Put Tool Down
- "W" puts the tool you're holding at the Workbench or Reception back where it was, on the table or in the toolbox. The key can be changed in the mod's settings.

#### Tool Adjust Keys
- "Q" and "E" always move a tool's first slider back and forward, and "Shift + Q" and "Shift + E" move the second one. They stop at the ends.
- On the Hand Drill, the first slider is its level, and either key for the second one switches between hardness and toughness.
- All four keys can be changed. Shift is only needed when both sliders use the same key.

#### Cycle Consumable Back
- "Shift + G" goes back to the kind of consumable before, and loops around. The key can be changed, and only needs Shift when it's the same as the game's key for going forward.

#### Character Menu
- "Tab" opens your menu on the page you had open last, instead of always opening Items. Press it again to close it.
- The key can be changed in the mod's settings, so Tab can be used for something else. "I" still opens Items.

#### Crouch
- "Left Ctrl" crouches, and stands you up again. The game could already do it, but didn't have a key for it.
- You stand up when you sit at a station. The key can be changed in the mod's settings.

#### Action Hotkeys
- At the Workbench, "Space" stores the ore and "Shift + Space" stores only the small ones, without clicking the ore first. Works while you're holding a tool.
- "Space" starts work on an ore in the Ore Box, takes out, repairs or crafts a tool, opens the delivery list at the hatch, and presses Continue in dialogue. It never picks an answer for you.
- Hold "Space" to unlock a Display Cabinet, or the Ability, Shop Upgrade or Tool Upgrade you're pointing at.
- At an Ore Seller, "Space" inspects an Ore, then puts it back.
- At a Display Cabinet, "Space" chooses an Exhibit for the slot you've selected or are pointing at, or replaces the one that's there, and displays the item you've selected.
- When you're asked if you're sure, "Shift + Space" says yes to anything that changes something, such as discarding an Ore or deleting a save. "Space" is enough for the rest, such as going to another location. The key for closing tutorials, called Dismiss now, says no, and so does "Get Up" when it's the game asking. Yes goes by your Continue and Quick Action keys.
- While Faceting, "Space" opens Choose Cut and picks the cut you've selected, and "Shift + Space" presses Start Faceting. Choose Another Raw Stone is called Change Stone, and shows your "Get Up" key.
- "Shift + Space" delivers, sells, buys, places a gem in a Stele, and enjoys an Indulgence at the Tea Table, so you can't use something up by accident.
- They use what you've selected, or else what you're pointing at. Ore Sellers go by what you're pointing at first.
- There are two keys, and they're both "Space" until you change them: Continue for conversations, and Action for the rest.
- The game's own "Space" for Ore Details at the Workbench is off, so it doesn't get in the way of storing. Ore Details has its own key instead, which is unbound until you pick one. Clicking the ore still shows them too.
- Buttons show the key that presses them, like Space or Shift + Space, in the menus with a list of items, on the window for an Ore, at the Delivery Hatch and Display Cabinets, when waiting, and beside Continue and Leave in conversations. Hold to Learn and Hold to Upgrade show it too. The Ore window's buttons are wider, so there's room for them, and its longest names are shorter: "Store" and "Store Pieces".

#### Discard Ore
- "Shift + X" discards an Ore in the Ore Box or on the Workbench. The game still asks you first. The key can be changed in the mod's settings.

#### Ore Box Bar
- The bar at the top of the Ore Box is our own version now. It has the same buttons as the game's, including the ones from Shop Upgrades once you have them, and changes to show what you can do while Ores are selected. Turn it off in the mod's settings to get the game's back.

#### Sell and Discard Selected
- While Ores are selected in the Ore Box, the bar at the top says how many, with the keys to move them, add more, discard, sell or cancel. The game had a line for this that never showed.
- "Shift + X" or the game's Delete key discards them all. It asks first.
- With a buyer, "Shift + Space" sells them all and shows the total first. Ores the buyer won't take stay in the box.

#### Vendors Show Owned
- Vendors such as the Tea and Tool Sellers, as well as the Blueprint Crafting Menu, show how many of each item you already own in brackets, like 3 (1).

#### Gemcow Menus
- The main menu is our own version now, made to work like the game's. The buttons are a little narrower, the icons are bigger, every button has one, and they're in a new order.
- New Game opens our own window to name your save, with **Inherit Vermilion House** in place of Create Save.
- Picking a difficulty for a new save is a tarot reading now. The cards are dealt in a row, lift up under the mouse to show what they do, and picking one shows more about it before you Accept Fortune. Tight has the copper card. Going back from the cards returns to the name you typed.
- The main menu and New Game fade in and out instead of popping.
- You can call a new playthrough anything you like, up to 48 characters, even a name you've used before. Its files get a simple name of their own, with a number if that's taken, which you'll only see in the game's own Load Game.
- The main menu fades away behind Settings and Mod Configuration, so it doesn't show through.
- The icon and words on a main menu button grow a little under the mouse, and push back in when you click. The glow behind them is softer too.
- Buttons from other mods show up on it too. Mod makers can list one in their `mod.json`, with a number for its place, and its own picture as the icon.
- Settings has the same look as Mod Configuration, with more room than the game's, and it's sorted differently: Display, Audio, Interface, Gameplay, Key Bindings, Accessibility and Other, with smaller groups inside. Graphics and Screen have their Apply button at the top, where it's always in reach. On Key Bindings, every key can have a second one, the game's and our own, and our own have a Reset button now too.
- Key Bindings sorts the keys by where you use them: General, Character, Gameplay, Station, Storage, Tool Mode and Jewelry Design. The mod's own keys are there too, for each feature that's on. Changing them needs Gemcow Setting.
- Right-click a key to unbind it. That works for the game's keys and the mod's, and it stays unbound.
- If one key does more than one thing in the same place, the first one on the page only needs the key, the second needs "Shift" too, and the third needs "Ctrl". The page shows which. A key for a tool in your hand can be the same as one for empty hands, such as "A" and "D" for switching stations.
- Key Bindings is in the main menu's Settings too, so you don't have to load a save to change a key.
- Interface also has the mod's own settings for tutorials, quest tracking and how the menus line up. Changing them there needs Gemcow Setting.
- A language bar in the bottom right corner changes the game's language from any of our menus. QQ and Discord are smaller, and in the bottom left corner now.
- The pause menu matches the main menu now, with the same look and order, and slightly bigger buttons in the middle of the screen. Report a Problem and Save Folder aren't on it anymore.
- The pause menu shows the save you're playing, with its name, day and time, difficulty, funds, licence, how long you've played and how much you've found in the Codex. Licences are in the game's own colour for each rank. Point at the tarot card to see what the difficulty does. You can change or lock the difficulty from there instead of in Settings, with the same cards. Locking it asks first, since it's for good.
- When the game asks if you're sure, the window has our look too, with your keys on its buttons. Clicking beside it doesn't cancel anymore. Ones that only tell you something have a single OK.
- Load Game on the pause menu doesn't ask twice anymore. It only asks once you pick a save to load.
- Patch Notes has our look too. It's taller, with an icon and a heading for each part. Previous goes to older notes and Next to newer ones, instead of the other way around. "A" and "D" switch between them, and "Space" closes it.
- Leaving from the pause menu says how long ago you last saved.
- The icons and words can be in the middle of the buttons or at the left. The pause menu and the tabs in Mod Configuration have their own settings for it.
- With Gemcow Setting, the Mod Configuration menu has the same look, and a red notice above the page says when a restart is needed.
- Can be turned off in the mod's settings, which brings the game's back.

#### Key Hints
- The game's own hints, like the list in the corner, show keycaps with the keys you've really set, for the game's keys and the mod's. A hint for an unbound key is hidden.

#### Quests
- Quest Auto-Tracking (off by default): getting a new quest doesn't change which one you're tracking. Turn it on to have the game pick for you again.

#### Gemcow Save System
- Backs up all your saves in a `GemcowBackups` folder, beside the game's `SaveGames` folder, so you can always get them back. It makes one each time you turn the save system on, and when the game updates, and the folder says which. A window tells you when it's done, with a button to open the folder.
- It keeps the newest 5, and the very first one always stays.
- Keeps its own copy of every save, in a `GemcowSaves` folder with one folder for each playthrough. Pressing Save Game makes a new save instead of replacing the last one, there's a daily save for every day, and it keeps the newest 3 automatic ones.
- You can change how many quick, automatic and daily saves it keeps for each playthrough: 1, 3, 5, 10, 20 or all of them. Lowering it never deletes the ones you have.
- Save Game asks what to call the save. The name starts as the day and time, like Day 72 Morning, so pressing Enter is enough. If you've used that name before, it asks before replacing that save.
- F5 makes a quick save, without asking for a name. The newest 3 are kept, and a notification says if it saved or if you can't right now. The key can be changed on Key Bindings.
- F9 loads the newest quick save of the playthrough you're in, right away and without asking. It never loads another kind of save, and it's blocked wherever you can't save.
- Load Game is our own screen now, from the main menu and the pause menu. Each playthrough has a card, last played first, with its difficulty, day, funds, licence, Codex, when you last played it and for how long. Click one to see all of its saves: main, daily, automatic and quick ones.
- From the pause menu, Load Game opens on the playthrough you're in. Return goes to the others.
- The mouse wheel scrolls the playthroughs from anywhere on the screen, not only while you point at a card.
- Clicking a save shows it on the card first, and Load loads it. Playing on never replaces the save you loaded, and loading from the pause menu asks first. Continue loads your newest save. Point at it on the main menu to see which one that is.
- Click the quill beside a playthrough's name, on its page, to rename it. Enter keeps the new name, and Escape or clicking somewhere else doesn't. Names over 24 characters slide along while you point at them.
- Saves you made yourself can be renamed too. Point at one on its playthrough's page, and click the quill at the end. A name you've already used isn't allowed, so renaming never replaces a save.
- To delete a save, right-click it on its playthrough's page. Delete, and your keys for discarding an ore, delete the selected one. It always asks first. The game's own copy of it goes too, and your backups stay. Main can't be deleted, since it's always your newest save.
- Delete Playthrough, on a playthrough's page from the main menu, deletes it with all of its saves. It asks first, and you have to hold the button. Your backups stay.
- Three buttons under the playthroughs open the folders your saves are in: Vanilla Saves, Gemcow Saves and Backups.
- Things on Load Game, Settings and Mod Configuration fade when they change, instead of popping.
- New playthroughs show the date you started them, and older ones show a dash. If you save after losing track of time, that save doesn't know what time it was either.
- Saves you made while the save system was off are copied in the next time it's on.

#### Tutorial Popups
- Choose Enabled, New Only (just the ones you haven't seen on any save) or Disabled.
- Skip Tutorial Quests (off by default): skips the guided lesson on your first rock sample and the Jewelry Station's guide. You still get the guide's free materials, and can ask to see it again.
- No Free Jewellery Kit (off by default): the Jewelry Station only gives you its free copper and gem if you start its guide. Turn it on before you first use the station.

#### Localization
- All text is in `Localization\en.json`, so it can be translated. Copy it, name it after your language's code (like `fr.json`) and change the text on the right.

### FIXES 
#### (vanilla bug v1.0.7)
- "Get Up" no longer stands you up and leaves the menu open when the Radio, Calendar or Skip Time is open at the Workbench.
- With Quest Auto-Tracking off: if you untrack your quest, the game no longer starts tracking one again when you reload.

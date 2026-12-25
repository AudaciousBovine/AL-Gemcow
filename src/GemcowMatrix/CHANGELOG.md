# Gemcow Matrix - Core and Quality of Life changelog

## 1.0.0 - First Release - 2026-12-21

### FEATURES
#### Get Up Exits More
- "Get Up" key now closes more screens, including the Calendar, Radio, Tea Table, Toolbox, Faceting, Shop Upgrades and all of your own Menus.
- While Faceting, "Get Up", Escape and the Leave button now go back one step at a time (Faceting Options, Ore Box, Table) instead of standing you up.
- Follows whatever key "Get Up" is set to in the game's settings.
- On/off settings for the whole mod, and for each feature. Changes take effect when you close the pause menu.

#### Vendors Show Owned
- Vendors such as the Tea and Tool Sellers, as well as the Blueprint Crafting Menu, show how many of each item you already own in brackets, like 3 (1).

#### Commissions Bar
- A bar that lists your Commissions at the Ore Box, Faceting Table, Workbench and Jewellery Bench, and in the Cutting Options, Choose Facet Cut and Gem Case.
- Click a Commission to open it. Icons show its type and when it's due: yellow for tomorrow, red for today.
- Ticks and crosses show how your ore, stone or gem does against each condition.
- Reserve an Ore or Faceted Gem for a Commission. Reserved ones get a scroll icon, gold for the open Commission and silver for others, and also show when you deliver.
- Sort the list by time left, type or mineral, or keep the game's order. Right-click the sort button to flip it.
- Drag it by its header, or minimize it to a small button that can be dragged too. Settings for the button's size, and for one shared location or a separate one for each station and menu.

#### Quests
- Don't Track New Quests: getting a new quest doesn't change which one you're tracking. Off by default.

#### Tutorial Popups
- Choose Enabled, New Only (just the ones you haven't seen on any save) or Disabled. New Only and Disabled also skip the guided lesson on your first rock sample.

#### Localization
- All text is in `Localization\en.json`, so it can be translated. Copy it, name it after your language's code (like `fr.json`) and change the text on the right.

### FIXES 
#### (vanilla bug v1.0.7)
- "Get Up" no longer stands you up and leaves the menu open when the Radio, Calendar or Skip Time is open at the Workbench.
- Stay Untracked: if you untrack your quest, the game no longer starts tracking one again when you reload.

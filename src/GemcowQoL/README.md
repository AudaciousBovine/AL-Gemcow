# Gemcow Polished - Quality Of Life

Small fixes that make Abyssal Lapidary smoother to play. Each one can be turned on or off.

## Features

### Get Up Exits More
Your **Get Up** key closes menus too, not just your seat at a station.

- Closes the Calendar, Skip Time, Radio, Tea Table, Toolbox, Tool Repair, Upgrade Tools, Craft Item, Shop Upgrades, Reserve Fund, Gem Case and all of your own menus.
- While faceting, Get Up, Escape and the Leave button go back **one step at a time** (Faceting Options, Ore Box, Table) instead of standing you up.
- Follows whatever key Get Up is set to in the game's settings.
- Fixes a bug in the game (version 1.0.7) where Get Up stood you up and left the menu open when the Radio, Calendar or Skip Time was open at the Workbench.

### Vendors Show Owned
The Tea and Tool Sellers, and the Blueprint Crafting Menu show how many of each item you already own in brackets. `3 (1)` means there are 3, and you own 1.

## Installing
1. Install [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS/releases) (the experimental version) into `Abyssal Lapidary\GCMC\Binaries\Win64`.
2. Put the `GemcowQoL` folder in `Abyssal Lapidary\GCMC\Binaries\Win64\ue4ss\Mods`.
3. Start the game.

Made and tested with game version 1.0.7 and UE4SS 4.0.0 Experimental.

## Config
- **In-Game:** To allow In-Game Configuration install **Gemcow Settings - Mod Manager** and open Mod Manager from the Main Menu or Pause Menu.
- **Manual:** open `config.lua` in the `GemcowQoL` folder, change `true` to `false` (or back), and save. If the game is running, open and close the Pause Menu and the change applies.

`config.lua` also has a list of every screen Get Up closes. To leave one the way the game made it, change its `Allow` Setting to `false`.

## Uninstalling
Delete the `GemcowQoL` folder. It doesn't change any game files.

# Gemcow Setting - Mod Configuration Menu changelog

## Next update

### CHANGES
- With Gemcow Matrix, the notice above the page is bigger and has a full sentence: "Restart the game for your changes to take effect."

## 1.0.0 - First Release - 2026-12-27

### FEATURES
#### Mod Configuration Menu
- In-Game Mod Configuration Menu accessible from the Main Menu and Pause Menu
- Button to access Mods Folder
- Toggle each Mod on or off (Requires Restart)
- Change each mod's own settings from its tab. Changes are saved to that mod's config, and the original is backed up
- Mods that are off have a red name, and "Requires Restart" shows when a restart is needed
- Each page starts with the mod's name, and settings can be grouped under headers
- With Gemcow Matrix installed there are additional features with Matrix's UI Overhaul
- Button Name setting for what the menu button says: Mod Configuration, Mod Settings, Gemcow Settings or MCM
- Option in config.lua to show the mods that come with UE4SS (Don't recommend touching unless you know what you are doing)

#### Mod Detection
- Mods can add a mod.json to their mod folder to explicitly decide settings available and descriptions
- mod.json can have on/off settings (`toggle`), settings with a list to pick from (`choice`), numbers with a lowest and highest (`number`), keys (`key`), buttons that run one of the mod's scripts (`button`) and headers (`header`)
- With Gemcow Matrix's UI Overhaul, a mod can have a `description` and an `icon` for its Mod Info page, a header can have an `icon` to get its own page, and a setting can have a `default` to get a Reset button
- Mods without a mod.json are detected automatically and it attempts to read their config files to populate the tab
- Mods with a mod.json are sorted to the top with all other mods sorted after

#### Localization
- All text is in `Localization\en.json`, so it can be translated
- Other mods can use tags from their own Localization folder in their mod.json

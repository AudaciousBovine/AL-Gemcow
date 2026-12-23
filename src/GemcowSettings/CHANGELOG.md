# Gemcow Settings - Mod Manager changelog

## 1.0.0 - First Release - 2026-12-22

### FEATURES
#### Mod Manager Menu
- In-Game Mod Manager menu accessible from the Main Menu and Pause Menu
- Button to access Mods Folder
- Toggle each Mod on or off (Requires Restart)
- Change each mod's own settings from its tab. Changes are saved to that mod's config, and the original is backed up
- Mods that are off have a red name, and "Requires Restart" shows when a restart is needed
- Option in config.lua to show the mods that come with UE4SS (Don't recommend touching unless you know what you are doing)

#### Mod Detection
- Mods can add a mod.json to their mod folder to explicitly decide settings available and descriptions
- Mods without a mod.json are detected automatically and it attempts to read their config files to populate the tab
- Mods with a mod.json are sorted to the top with all other mods sorted after

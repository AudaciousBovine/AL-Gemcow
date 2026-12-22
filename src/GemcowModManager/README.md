# Gemcow Settings - Mod Manager

Adds a **Mod Manager** button to the Main Menu and Pause Menu of Abyssal Lapidary. Every mod you have installed gets its own tab, where you can turn it on or off and change its settings.

- [For players](#for-players)
- [Modding Abyssal Lapidary](#modding-abyssal-lapidary)
- [Current Best Practices](#current-best-practices)
- [Adding your mod to the Mod Manager](#adding-your-mod-to-the-mod-manager)

## For players

### Installing
1. Install [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS/releases) (the experimental version) into `Abyssal Lapidary\GCMC\Binaries\Win64`.
2. Put the `GemcowModManager` folder in `Abyssal Lapidary\GCMC\Binaries\Win64\ue4ss\Mods`.
3. Start the game. **Mod Manager** is under Settings, on both the Main Menu and Pause Menu.

Made and tested with game version 1.0.7 and UE4SS 4.0.0 Experimental.

### Using it
- **Load Mod** is the master switch. When it's off, the game doesn't load that mod at all. **Requires Restart** shows at the top until you restart the game.
- **Everything under Load Mod** is that mod's own settings. Some mods have their own Enabled switch too. With that one off, the mod is loaded, but switched off.
- **Mods that are off have a red name.**
- **Open Folder**, on the Mod Manager tab, opens your Mods folder.
- **The mods that come with UE4SS aren't listed.** To show them, change `ShowUtilities` to `true` in this mod's `config.lua`.

### Your settings are backed up
Changing a setting changes that mod's own `config.lua`. These copies are kept beside it:

| File | What it is |
|---|---|
| `config.original.lua` | The config before the Mod Manager first changed it |
| `config.backup.lua` | The config as the Mod Manager last left it |
| `config.backup.<date>.lua` | An older backup, kept when something else changed the config, such as a mod update |

To go back to one, delete `config.lua` and rename the copy to `config.lua`.

### Uninstalling
Delete the `GemcowModManager` folder. Your other mods keep the settings you chose. Turn on any mods you still want first, or rename `disabled.txt` to `enabled.txt` in their folders later.

---

## Modding Abyssal Lapidary

What we know so far, as of game version 1.0.7. Updates can change any of it.

### The basics
- The game runs on **Unreal Engine 5.7**. Its internal name is **GCMC**.
- **UE4SS** runs Lua scripts inside the game, so you can change things without replacing any game files.
- Mods go in `GCMC\Binaries\Win64\ue4ss\Mods`, each in its own folder:

```
MyMod
├── enabled.txt        an empty file that tells UE4SS to load the mod
├── config.lua         your settings
├── mod.json           what the Mod Manager shows (optional)
└── Scripts
    └── main.lua       your code
```

- Anything you `print` goes in `ue4ss\UE4SS.log`. Look there first when something doesn't work.
- Changes to your scripts need a game restart.

### Looking inside the game
UE4SS's Keybinds mod has to be on for these keys.

| What | How | What you get |
|---|---|---|
| Names of classes and functions | Ctrl + H in game | `ue4ss\CXXHeaderDump` |
| Mappings for FModel | Ctrl + Numpad 6 in game | A `.usmap` file |
| Data, textures and layouts | FModel with those mappings; load `GCMC-Windows.utoc` | The developers' own files are in `GCMC/Content/AGCMC` |

Make new mappings after a big game update.

### Useful places to start
| Name | What it is |
|---|---|
| `BP_GCMCPlayerController_C` | The player's controls. Its `Pawn` is the character when standing, or the station when seated |
| `WBP_PauseMenu_C` | The Pause Menu and the Settings page |
| `WBP_Menu_C` | The Main Menu |
| `WBP_CharacterWindow_C` | Your own menus, shops, crafting and the toolbox. `WindowState` says which one |
| `EscInteractionLibrary` | The game's list of open screens that Escape closes. Add your own screens with `RegisterEscWindow` |

---

## Current Best Practices

### Read your config again when the Pause Menu closes and when a save loads
The game is paused while someone changes settings, so your mod is up to date by the time they're playing again. It works with any mod manager, with none, and for people who edit the file by hand.

```lua
local PAUSE_MENU = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C"
local modFolder = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][^/\\]+[/\\][^/\\]+$")

local config = { Enabled = false } -- used until the config has been read
local lastText

local function LoadConfig()
    local file = io.open(modFolder .. "/config.lua", "rb")
    if not file then return end
    local text = file:read("a")
    file:close()
    if text == lastText then return end -- nothing changed
    lastText = text

    local worked, result = pcall(dofile, modFolder .. "/config.lua")
    if worked and type(result) == "table" then
        config = result
    else
        print("[MyMod] config.lua has a mistake in it, so the last settings are still in use.\n")
    end
end

-- The Pause Menu isn't loaded when the game starts, so this checks each time a save loads.
local following = false
local function FollowPauseMenu()
    LoadConfig()
    if following then return end
    local menu = StaticFindObject(PAUSE_MENU)
    if not menu or not menu:IsValid() then return end
    following = true
    RegisterHook(PAUSE_MENU .. ":CustomDestroy", function() LoadConfig() end)
end

LoadConfig()
RegisterHook("/Script/Engine.PlayerController:ClientRestart", function() FollowPauseMenu() end)
```

Then check `config` each time your mod is about to do something, instead of once at the start.

### Settings
- **Give your mod an on/off setting, and one for each feature.** People can keep the parts they like.
- **Keep the last good settings** if the config has a mistake in it.
- **Skip the reload hotkey.** With the code above, nobody needs one.

### Keeping the game stable
- **Use triggers, not timers.** Run your code when something happens, such as a screen opening, instead of checking over and over.
- **Avoid `LoopAsync` and `ExecuteWithDelay`.** They run at the same time as the game instead of taking turns with it, and we suspect them of causing crashes. If you need a short wait, use `ExecuteInGameThreadAfterFrames`.
- **Be careful hooking the engine's built-in functions** (the ones that start with `/Script/`). A crash inside one can't be caught by your script. The game's own Blueprint functions are safer.
- **Check that things still exist** with `IsValid()` before using them.

### Fitting in with the game
- **Follow the game's actions, not keys.** Players can change their keys.
- **Reuse the game's own pieces** for menus, and hide the ones you don't need instead of removing them.
- **Only change what you mean to.** A list of what your mod affects is safer than a list of what it doesn't, because new things in game updates are left alone.

---

## Adding your mod to the Mod Manager

**You don't have to do anything.** Without a `mod.json`, the Mod Manager looks for a `config.lua` in your mod's folder, then in its `Scripts` folder, and shows every on/off setting it finds.

**Add a `mod.json` to choose what's shown.** It lets you pick the settings and their order, give them proper names and descriptions, and show your name and version. Mods with one are listed before mods without.

### Example
`config.lua`, in your mod's folder:

```lua
return {
    Enabled = true,

    Features = {
        BrighterLamp = { Enabled = true },
        LouderRadio = { Enabled = false },
    },
}
```

`mod.json`, beside it:

```json
{
    "format": 1,
    "name": "My Mod",
    "subtitle": "Lamps And Radios",
    "author": "Your Name",
    "version": "1.0.0",
    "settings": [
        {
            "type": "toggle",
            "name": "Brighter Lamp",
            "setting": "Features.BrighterLamp.Enabled",
            "description": "Makes the workbench lamp brighter."
        },
        {
            "type": "toggle",
            "name": "Louder Radio",
            "setting": "Features.LouderRadio.Enabled",
            "description": "Turns the radio up."
        }
    ]
}
```

### What goes in it
| Name | What it's for |
|---|---|
| `format` | The version of this file's layout. Use `1` |
| `name` | The name on your mod's tab. Without it, your folder's name is used |
| `subtitle` | A few words on what your mod does, shown after the name along the bottom |
| `author` | Your name |
| `version` | Your mod's version, in quotes |
| `settings` | The settings to show, in order |

Each setting has:

| Name | What it's for |
|---|---|
| `type` | `toggle`, an on/off switch. It's the only kind for now |
| `name` | The name on the row |
| `setting` | Where it is in your `config.lua`, with dots between the names |
| `description` | Shown along the bottom when the mouse is on the row |

### What your config needs
- With a `mod.json`, `config.lua` has to be in your mod's main folder, not in `Scripts`.
- Settings have to be inside a table, like the example. Loose lines like `config.Enabled = true` aren't found.
- On/off settings have to be a plain `true` or `false`.
- Each one needs its own name and place. Settings in a list without names can't be shown.

### Good to know
- The Mod Manager changes only the one `true` or `false`. Your comments and layout stay as they were.
- It doesn't tell your mod that something changed. Your mod sees it the next time it reads its config, so see [Current Best Practices](#current-best-practices).
- **Load Mod** is added for you. It renames `enabled.txt` to `disabled.txt`, so include an `enabled.txt` in your mod.
- If your `mod.json` has a mistake in it, your mod's tab says which line it's on.
- If a setting isn't in your config, its row says so when the mouse is on it.
- Your mod works the same for people who don't have the Mod Manager.

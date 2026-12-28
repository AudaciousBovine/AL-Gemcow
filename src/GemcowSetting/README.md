![Alt text](https://raw.githubusercontent.com/AudaciousBovine/AL-Gemcow/refs/heads/main/src/Media/Headers/Gemcow-ModHeader-Setting.png "Gemcow Setting")

An In-Game Mod Settings Menu

![Alt text](https://raw.githubusercontent.com/AudaciousBovine/AL-Gemcow/refs/heads/main/src/Media/Headers/Gemcow-Header-Updates.png)

### GEMCOW SETTING - 1.0.0

- Made and tested with game version 1.0.7 and UE4SS 4.0.0 Experimental
- First Release

![Alt text](https://raw.githubusercontent.com/AudaciousBovine/AL-Gemcow/refs/heads/main/src/Media/Headers/Gemcow-Header-Description.png)

Every game needs a Mod Configuration Menu (MCM) so I decided to build one integrating it as seamlessly as I could into the Main Menu and Pause Menu so its super easy to use!

![Alt text](https://raw.githubusercontent.com/AudaciousBovine/AL-Gemcow/refs/heads/main/src/Media/Headers/Gemcow-Header-Features.png)

### STANDALONE

Some people may want a Mod Configuration Menu but not my whole Gemcow Mod Suite, I'm considerate!

- Fully standalone without Gemcow Matrix
- (But it has extra features with it and looks nicer)

### MENU BUTTON

I like my settings In-Game rather than playing around with config files

- Mod Configuration Button on the Main Menu and Pause Menu
- Setting to toggle the name for your preference (Mod Configuration, Mod Settings, Gemcow Settings, MCM)

### MODS FOLDER BUTTON

When playing with mods you have to visit the folder often, installing, tweaking, deleting

- Mod Configuration Menu has a Open Mods Folder button for convenience

### MOD SETTINGS

Did my best to make the Mod Settings window clean and easy to navigate

- Copies the settings window style
- One Tab for every Mod, Tabs scroll once the list gets large
- Gemcow Setting finds all mods installed by folder and populates the tabs and tries to populate the individual settings
- If a Mod has a `mod.json` file it can organize its settings and Gemcow Setting reads that instead
- Load Mod Option to disable the mod from loading on restart
- Gemcow Setting writes changes to config whenever you change something
- Backs up a mod's config before changing it and keeps a copy of the original

### LOCALIZATION

People from all over the place play games, I may not be able to make translations but I want it to be easy for others to do for my mod

- All text uses localization keys
- Copy the `en.json` file and rename it with the language code vanilla uses and translate away!
- language codes are en, zh, zh-Hant, es, de, fr, ja, ko, ru, pt-BR

![Alt text](https://raw.githubusercontent.com/AudaciousBovine/AL-Gemcow/refs/heads/main/src/Media/Headers/Gemcow-Header-ForModders.png)

Modders can make their mod extra compatible with Gemcow Setting by adding a `mod.json` file that fills out information and organizes your Mod Settings Tab

- The `mod.json` file sits next to your `config.lua`
- Gemcow Setting only changes the config file, so your mod has to read it again for changes to work without a restart

### EXAMPLE

(To see it in practice take a look at Gemcow Matrix's `mod.json`)

```json
{
    "format": 1,
    "name": "My Mod",
    "author": "You",
    "version": "1.0.0",
    "settings": [
        { "type": "header", "name": "Features" },
        {
            "type": "toggle",
            "name": "My Toggle",
            "setting": "Features.MyToggleFeature.Enabled",
            "description": "Toggles My Toggle.",
            "default": true
        }
    ]
}
```

- `"setting"` where it is in your `config.lua`
- `"description"` what it says on hover
- `"default"` the default setting

### TYPES

- `"header"` heading to separate sections, all settings stay under it
- `"toggle"` on or off
- `"number"` number value (integer, decimal, percent), Add `"lowest"` and `"highest"`, and optionally `"step"` and `"unit"`.
- `"choice"` pick from a list, add `"choices"` with a `"value"` and `"name"` for each
- `"key"` changeable keybind, add `"modifiers":true` to allow Shift, Ctrl, and Alt
- `"button"` runs a mod's script file, add `"script"` with its path

![Alt text](https://raw.githubusercontent.com/AudaciousBovine/AL-Gemcow/refs/heads/main/src/Media/Headers/Gemcow-Header-Installation.png)

### MANUAL INSTALL

1. Install [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS/releases) (the experimental version) into `"Abyssal Lapidary\GCMC\Binaries\Win64"`
2. Put the `"GemcowSetting"` folder in `"Abyssal Lapidary\GCMC\Binaries\Win64\ue4ss\Mods"`

### CONFIG

1. From the Main Menu or Pause Menu press the new Mod Configuration Button
2. Select your settings and close the window, most settings update right away!

### UNINSTALL

1. Turn all your mods back on (Otherwise you'll have to manually change `disabled.txt` to `enabled.txt` in each)
2. Delete the `"GemcowSetting"` folder. It doesn't change any game files


![Alt text](https://raw.githubusercontent.com/AudaciousBovine/AL-Gemcow/refs/heads/main/src/Media/Headers/Gemcow-Header-Suite.png)

### GEMCOW SETTING - MOD CONFIGURATION MENU

- In Game Mod Settings Menu

### GEMCOW MATRIX - CORE AND QUALITY OF LIFE

- Frameworks and Quality Of Life Features

### GEMCOW BEZEL - PHOTO MODE UI BUILDER

- Pause, Hide UI, and build UI windows for screenshots

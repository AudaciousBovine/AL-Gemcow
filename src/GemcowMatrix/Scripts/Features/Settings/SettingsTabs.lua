--[[
    Settings Tabs
    What's on our settings screen, and where. To move a setting, move its line.

    Each tab has an Icon and its Sections, which are its subtabs. Its name is a Tag from en.json, or the one on the
    game's own Button. The keys have their own order, in KeyGroups.
    A section has a Tag, an Icon and its Rows. Ours, on either, is one of our own pictures to use instead. Then the Icon
    is only for if that can't be loaded. Rows are from the top:
    - "gcmc.FOV" is one of the game's settings, by its name in the game's files. ALL_CAPS ones are explained below.
    - "Features.MainMenu.Align" is one of ours, by where it is in config.lua.
    - { Heading = "Settings.Volume" } starts a group.
    Some also have:
    - Apply, for ones that wait until a button is pressed. It goes beside the subtab's name. This is what to call it
      when there's only one subtab, since then it gets a row.
    - HasPreview, for the game's moving picture of the visual aids.
    - InSave, for one that only shows in a save, and IsDifficulty for that page.
    - HasRest, for where to put any setting that isn't on this list, such as from an update.
]]

local SettingsTabs = {}

-- This doesn't have a name in the game's files, so it goes by the kind of piece it is.
local PRESET = "DefaultSpinner_C"
local AID = "gcmc.ComfortVisual."
local ITEMS = "/Game/AGCMC/CharacterAndItem/ItemSystem/Textures/" -- a few icons are in here
local BOX = "Icons/UI_Icon_BoxEmpty"

-- What the game shows that isn't worth a row: which DirectX is running, since its setting already says.
SettingsTabs.LEFT_OUT = { "Text_GraphicsAPIStatus_0" }

SettingsTabs.LIST = {
    { Button = "Display", Icon = ITEMS .. "T_ProbeCore_Q_v2", Sections = {
        { Tag = "Settings.Screen", Ours = BOX, Icon = "Range", Apply = "Settings.ApplyScreen", Rows = {
            "r.SetRes", -- the resolution, and the window mode
            "t.MaxFPS", "r.vsync", "gcmc.Brightness",
        } },
        { Tag = "Settings.Graphics", Icon = "Film", Apply = "Settings.ApplyGraphics",
            Rows = {
                PRESET, "sg.TextureQuality", "sg.ShadowQuality", "sg.AntiAliasingQuality", "sg.PostProcessQuality",
                "sg.EffectsQuality", "r.screenPercentage", "gcmc.Graphics.PreferredRHI",
            } },
    } },
    { Button = "Audio", Icon = "Talent_BuyerForecast", Sections = { { Rows = {
        { Heading = "Settings.Volume" },
        "gcmc.Volume_Overall", "gcmc.Volume_Music", "gcmc.Volume_SFX", "gcmc.Volume_NPCVoice", "gcmc.Volume_UI",
        { Heading = "Settings.SoundDetails" },
        "gcmc.Volume_Ambience", "gcmc.Volume_Train", "gcmc.Volume_Steps", "gcmc.Volume_Thunder",
        "gcmc.Volume_Faceting", "gcmc.Volume_Impact", "gcmc.Volume_Forge",
    } } } },
    { Tag = "Settings.Interface", Ours = "Icons/UI_Icon_Loupe_Open", Icon = "Talent_MonocleHighlight", Sections = {
        { Tag = "Settings.ScreenHelp", Icon = "GraduateCap", Rows = {
            "gcmc.ShowInputHints", "Features.SkipTutorials.Show", "Features.SkipTutorials.SkipQuests",
            "Features.DontAutoTrackQuests.AutoTrack",
        } },
        { Tag = "Settings.Menus", Icon = "GiftOfKnowledge", Rows = {
            "Features.MainMenu.Align", "Features.MainMenu.PauseAlign", "Features.MainMenu.SystemAlign",
        } },
    } },
    { Button = "GamePlay", Icon = "Click_Manual", Sections = {
        { Tag = "Settings.Difficulty", Icon = "JewelryDesign_BoneHandGem", InSave = true,
            IsDifficulty = true, Rows = {} },
        { Tag = "Settings.Movement", Icon = "Compass", Rows = {
            "gcmc.QuickMove", "gcmc.QuickMove.NodeMap", "gcmc.AutoSprint",
        } },
        { Tag = "Settings.Camera", Icon = ITEMS .. "T_ItemIcon_ProbeInspector_v2", Rows = {
            "gcmc.FOV", "gcmc.VerticalSensitivity", "gcmc.HorizontalSensitivity", "gcmc.InvertMouseY",
            "gcmc.CameraShake", "gcmc.AnomalyFXLevel", "gcmc.MotionBlur", "gcmc.ComfortVignetteBase",
            "gcmc.ComfortVignette",
        } },
    } },
    { Button = "Keybinds", Icon = "Key", IsKeys = true },
    { Button = "Accessibility_0", Icon = "T_UI_EyeOpen", Sections = {
        { Tag = "Settings.Reticle", Icon = "JewelryTransformPivot", HasPreview = true, Rows = {
            AID .. "CrosshairShape", AID .. "CrosshairSize", AID .. "CrosshairGap", AID .. "CrosshairThickness",
            AID .. "CrosshairOpacity", AID .. "CrosshairR", AID .. "CrosshairG", AID .. "CrosshairB",
        } },
        { Tag = "Settings.Horror", Icon = "Mask", Rows = { "gcmc.ReducedHorror", "gcmc.MothPhobia" } },
        { Tag = "Settings.MotionSickness", Icon = "Awkward", Rows = {
            "gcmc.QuickMove", "gcmc.QuickMove.NodeMap", "gcmc.ComfortVignetteBase", "gcmc.ComfortVignette", "gcmc.FOV",
            "gcmc.CameraShake", "gcmc.HorizontalSensitivity", "gcmc.VerticalSensitivity", "gcmc.InvertMouseY",
            "gcmc.MotionBlur", "gcmc.AnomalyFXLevel",
        } },
        { Tag = "Settings.MotionDots", Icon = "Talent_老练卖家", HasPreview = true, Rows = {
            AID .. "DotsEnabled", AID .. "DotRows", AID .. "DotColumns", AID .. "DotSize", AID .. "DotZoneWidth",
            AID .. "DotOpacity", AID .. "DotR", AID .. "DotG", AID .. "DotB", AID .. "MotionStrength",
            AID .. "MotionDecay", AID .. "MotionInverted", AID .. "DotParallax",
        } },
        { Tag = "Settings.ColorVision", Icon = ITEMS .. "T_ProbeCore_L_v2", Rows = {
            "gcmc.ColorVisionDeficiencyType", "gcmc.ColorVisionDeficiencyIntensity",
        } },
        { Tag = "Settings.Border", Ours = BOX, Icon = "SelectAll", HasPreview = true, Rows = {
            AID .. "BorderMode", AID .. "BorderLength", AID .. "BorderThickness", AID .. "FrameThickness",
            AID .. "BorderInsetX", AID .. "BorderInsetY", AID .. "BorderOpacity", AID .. "BorderR", AID .. "BorderG",
            AID .. "BorderB", AID .. "BorderTop", AID .. "BorderBottom", AID .. "BorderLeft", AID .. "BorderRight",
        } },
    } },
    { Button = "Others", Icon = "Cube", Sections = {
        { HasRest = true, Apply = "Settings.ApplyOther", Rows = { "SaveTimer", "UploadAnalytics" } },
    } },
}

-- For the subtabs of the keys, by their headings in KeyGroups.
SettingsTabs.KEY_ICONS = {
    ["Keybinds.General"] = "Key", ["Keybinds.Character"] = "Ability", ["Keybinds.Gameplay"] = "Compass",
    ["Keybinds.Station"] = "JewelryDesign_Anvil", ["Keybinds.Storage"] = "Chest", ["Keybinds.ToolMode"] = "Chisel",
    ["Keybinds.Jewellery"] = "RingWidth", ["Keybinds.Other"] = "Cube",
}

return SettingsTabs

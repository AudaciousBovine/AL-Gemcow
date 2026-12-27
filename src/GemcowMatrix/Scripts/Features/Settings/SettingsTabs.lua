--[[
    Settings Tabs
    What's on our settings screen, and where. To move a setting, move its line.

    Each tab has an Icon, or Ours for one of our own pictures, and its Sections, which are its subtabs. Its name is a
    Tag from en.json, or the one on the game's own Button. The keys have their own order, in KeyGroups.
    A section has a Tag, an Icon and its Rows, from the top:
    - "gcmc.FOV" is one of the game's settings, by its name in the game's files. ALL_CAPS ones are explained below.
    - "Features.MainMenu.Align" is one of ours, by where it is in config.lua.
    - { Heading = "Settings.Volume" } starts a group.
    Some also have:
    - Apply, for ones that wait until a button is pressed. It's the button's name. IsLong puts one at the top too.
    - HasPreview, for the game's moving picture of the visual aids.
    - InSave, for one that only shows in a save, and IsDifficulty for that page.
    - HasRest, for where to put any setting that isn't on this list, such as from an update.
]]

local SettingsTabs = {}

-- These two don't have a name in the game's files, so they go by the kind of piece they are, or that piece's own name.
local PRESET, DIRECTX_WORDS = "DefaultSpinner_C", "Text_GraphicsAPIStatus_0"
local AID = "gcmc.ComfortVisual."

SettingsTabs.LIST = {
    { Button = "Display", Ours = "Icons/UI_Icon_Loupe_Open", Icon = "Talent_MonocleHighlight", Sections = {
        { Tag = "Settings.Screen", Icon = "Range", Apply = "Settings.ApplyScreen", Rows = {
            "r.SetRes", -- the resolution, and the window mode
            "t.MaxFPS", "r.vsync", "gcmc.Brightness",
        } },
        { Tag = "Settings.Graphics", Icon = "JewelryDesign_FacetEye", Apply = "Settings.ApplyGraphics", IsLong = true,
            Rows = {
                PRESET, "sg.TextureQuality", "sg.ShadowQuality", "sg.AntiAliasingQuality", "sg.PostProcessQuality",
                "sg.EffectsQuality", "r.screenPercentage", "gcmc.Graphics.PreferredRHI", DIRECTX_WORDS,
            } },
    } },
    { Button = "Audio", Icon = "Talent_BuyerForecast", Sections = { { Rows = {
        { Heading = "Settings.Volume" },
        "gcmc.Volume_Overall", "gcmc.Volume_Music", "gcmc.Volume_SFX", "gcmc.Volume_NPCVoice", "gcmc.Volume_UI",
        { Heading = "Settings.SoundDetails" },
        "gcmc.Volume_Ambience", "gcmc.Volume_Train", "gcmc.Volume_Steps", "gcmc.Volume_Thunder",
        "gcmc.Volume_Faceting", "gcmc.Volume_Impact", "gcmc.Volume_Forge",
    } } } },
    { Tag = "Settings.Interface", Icon = "Diagram", Sections = {
        { Tag = "Settings.ScreenHelp", Icon = "QuestionMarkSphere", Rows = {
            "gcmc.ShowInputHints", "Features.SkipTutorials.Show", "Features.SkipTutorials.SkipQuests",
            "Features.DontAutoTrackQuests.AutoTrack",
        } },
        { Tag = "Settings.Menus", Icon = "CenterAlign", Rows = {
            "Features.MainMenu.Align", "Features.MainMenu.SystemAlign",
        } },
    } },
    { Button = "GamePlay", Icon = "Click_Manual", Sections = {
        { Tag = "Settings.Difficulty", Icon = "JewelryDesign_Dice", InSave = true, IsDifficulty = true, Rows = {} },
        { Tag = "Settings.Movement", Icon = "Compass", Rows = {
            "gcmc.QuickMove", "gcmc.QuickMove.NodeMap", "gcmc.AutoSprint",
        } },
        { Tag = "Settings.Camera", Icon = "Camera", Rows = {
            "gcmc.FOV", "gcmc.VerticalSensitivity", "gcmc.HorizontalSensitivity", "gcmc.InvertMouseY",
            "gcmc.CameraShake", "gcmc.AnomalyFXLevel", "gcmc.MotionBlur", "gcmc.ComfortVignetteBase",
            "gcmc.ComfortVignette",
        } },
    } },
    { Button = "Keybinds", Icon = "Key", IsKeys = true },
    { Button = "Accessibility_0", Icon = "T_UI_EyeOpen", Sections = {
        { Tag = "Settings.Reticle", Icon = "PositionMarker", HasPreview = true, Rows = {
            AID .. "CrosshairShape", AID .. "CrosshairSize", AID .. "CrosshairGap", AID .. "CrosshairThickness",
            AID .. "CrosshairOpacity", AID .. "CrosshairR", AID .. "CrosshairG", AID .. "CrosshairB",
        } },
        { Tag = "Settings.Horror", Icon = "Mask", Rows = { "gcmc.ReducedHorror", "gcmc.MothPhobia" } },
        { Tag = "Settings.ColorVision", Icon = "Palette", Rows = {
            "gcmc.ColorVisionDeficiencyType", "gcmc.ColorVisionDeficiencyIntensity",
        } },
        { Tag = "Settings.MotionSickness", Icon = "TiredEye", Rows = {
            "gcmc.QuickMove", "gcmc.QuickMove.NodeMap", "gcmc.ComfortVignetteBase", "gcmc.ComfortVignette", "gcmc.FOV",
            "gcmc.CameraShake", "gcmc.HorizontalSensitivity", "gcmc.VerticalSensitivity", "gcmc.InvertMouseY",
            "gcmc.MotionBlur", "gcmc.AnomalyFXLevel",
        } },
        { Tag = "Settings.Border", Icon = "SelectAll", HasPreview = true, Rows = {
            AID .. "BorderMode", AID .. "BorderLength", AID .. "BorderThickness", AID .. "FrameThickness",
            AID .. "BorderInsetX", AID .. "BorderInsetY", AID .. "BorderOpacity", AID .. "BorderR", AID .. "BorderG",
            AID .. "BorderB", AID .. "BorderTop", AID .. "BorderBottom", AID .. "BorderLeft", AID .. "BorderRight",
        } },
        { Tag = "Settings.MotionDots", Icon = "JewelryDesign_ConstellationGem", HasPreview = true, Rows = {
            AID .. "DotsEnabled", AID .. "DotRows", AID .. "DotColumns", AID .. "DotSize", AID .. "DotZoneWidth",
            AID .. "DotOpacity", AID .. "DotR", AID .. "DotG", AID .. "DotB", AID .. "MotionStrength",
            AID .. "MotionDecay", AID .. "MotionInverted", AID .. "DotParallax",
        } },
    } },
    { Button = "Others", Icon = "Cube", Sections = {
        { HasRest = true, Apply = "Settings.ApplyOther", Rows = { "SaveTimer", "UploadAnalytics" } },
    } },
}

-- For the subtabs of the keys, by their headings in KeyGroups.
SettingsTabs.KEY_ICONS = {
    ["Keybinds.General"] = "Key", ["Keybinds.Character"] = "Person", ["Keybinds.Gameplay"] = "Compass",
    ["Keybinds.Station"] = "JewelryDesign_Anvil", ["Keybinds.Storage"] = "Chest", ["Keybinds.ToolMode"] = "Chisel",
    ["Keybinds.Jewellery"] = "Ring", ["Keybinds.Other"] = "Cube",
}

return SettingsTabs

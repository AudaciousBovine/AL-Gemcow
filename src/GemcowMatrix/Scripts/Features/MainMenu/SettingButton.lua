--[[
    Setting Button
    Gemcow Setting's button on our main menu, for when the real one isn't there. It's greyed out, and pointing at it
    says why, since Matrix needs that mod.

    SettingButton.Look(theirs, menu) is a look for MenuPieces, or nil if the real one is there. Theirs is what
    MenuList.Buttons gave back, and menu is the game's.
]]

local Localization = require("Framework.Localization")
local ModsFolder = require("Framework.ModsFolder")
local Picture = require("Framework.Picture")

local SettingButton = {}

local MOD = "GemcowSetting" -- its folder
local NUMBER = 29 -- its place on the menu, the same as in its mod.json
-- Our own copy of its icon, since its folder might not be there. The game's cog is for if ours can't be loaded.
local ICON, COG = "Icons/UI_Icon_MCM", "/Game/AGCMC/UIMisc/Texture/T_Icon_Cog"

local function WhyNot()
    if not ModsFolder.All()[MOD] then return "Missing" end
    return ModsFolder.IsOn(MOD) and "Failed" or "Off"
end

function SettingButton.Look(theirs, menu)
    for _, info in ipairs(theirs) do
        if info.OnGame and info.Number == NUMBER then return nil end
    end
    return { Number = NUMBER, Words = Localization.Text("MainMenu.ModConfiguration"), IsOff = true,
        Icon = Picture.Load(menu, ICON) or COG, Hover = Localization.Text("MainMenu.ModConfiguration." .. WhyNot()) }
end

return SettingButton

--[[
    Behind Settings
    Fades our main menu out while Settings is open over it, or another mod's copy of it, such as the Mod Configuration
    Menu. They're all the game's pause menu, so following that one covers every way in.

    BehindSettings.Connect(fade, reload, attempt) is safe to call again. Fade(isSeen) fades the whole menu, and gives
    back whether there's one on the screen. Reload is for reading our settings again, once one of those has closed.
]]

local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")
local WhenGone = require("Framework.WhenGone")

local BehindSettings = {}

local SETTINGS_CLASS = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C"

local fadeMenu, reloadSettings
local open -- the one that's over our menu, by name

-- Only once for each time it's opened, since the menu could be hidden for something else by the second time.
local function Back(path)
    if open ~= path then return end
    open = nil
    fadeMenu(true)
end

local function OnOpens(window)
    if not fadeMenu(false) then return end -- it's the pause menu, in a save
    local path = ByName.PathOf(window)
    open = path
    WhenGone(window, function() Back(path) end) -- in case it goes without closing first
end

-- In a save, PauseMenu reads the settings again. The game doesn't tell State about this window on the main menu.
local function OnCloses(window)
    Back(ByName.PathOf(window))
    if State.Place() == "Main Menu" then reloadSettings() end
end

function BehindSettings.Connect(fade, reload, attempt)
    fadeMenu, reloadSettings = fade, reload
    Pieces.Class(SETTINGS_CLASS) -- so it's loaded, since it can't be followed until then
    Follow(SETTINGS_CLASS, "Construct", OnOpens, attempt)
    Follow(SETTINGS_CLASS, "CustomDestroy", OnCloses, attempt)
end

return BehindSettings

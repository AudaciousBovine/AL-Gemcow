--[[
    Behind Settings
    Fades our main menu out while Settings is open over it, or another mod's copy of it, such as the Mod Configuration
    Menu. They're all the game's pause menu, so following that one covers every way in.

    BehindSettings.Connect(fade, attempt) is safe to call again. Fade(isSeen) fades the whole menu, and gives back
    whether there's one on the screen.
]]

local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local WhenGone = require("Framework.WhenGone")

local BehindSettings = {}

local SETTINGS_CLASS = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C"

local fadeMenu
local open -- the one that's over our menu, by name

local function PathOf(window) return window:GetFullName():match("^%S+%s+(.+)$") end

-- Only once for each time it's opened, since the menu could be hidden for something else by the second time.
local function Back(path)
    if open ~= path then return end
    open = nil
    fadeMenu(true)
end

local function OnOpens(window)
    if not fadeMenu(false) then return end -- it's the pause menu, in a save
    local path = PathOf(window)
    open = path
    WhenGone(window, function() Back(path) end) -- in case it goes without closing first
end

local function OnCloses(window) Back(PathOf(window)) end

function BehindSettings.Connect(fade, attempt)
    fadeMenu = fade
    Pieces.Class(SETTINGS_CLASS) -- so it's loaded, since it can't be followed until then
    Follow(SETTINGS_CLASS, "Construct", OnOpens, attempt)
    Follow(SETTINGS_CLASS, "CustomDestroy", OnCloses, attempt)
end

return BehindSettings

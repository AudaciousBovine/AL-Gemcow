--[[
    Menu Actions
    What each button on our main menu does. They run the game's own functions, but don't need the game's menu for any
    of it. Each one gets the player, and a table for our menu: Hide and Show for all of it, or FadeOut and FadeIn
    for only the buttons.
]]

local NewGameWindow = require("Features.MainMenu.NewGameWindow")
local Pieces = require("Framework.Pieces")

local MenuActions = {}

local MENU_FOLDER = "/Game/AGCMC/MenuAndSetting/"
local SETTINGS_CLASS = MENU_FOLDER .. "WBP_PauseMenu.WBP_PauseMenu_C" -- the settings are part of the pause menu
local CREDITS_CLASS = MENU_FOLDER .. "Credits/WBP_Credits.WBP_Credits_C"
local LAYER = 10 -- where the game puts both
local PATCH_NOTES = "/Script/GCMC.Default__GCMCPatchNoteLibrary"
local SYSTEM = "/Script/Engine.Default__KismetSystemLibrary"
local DISCORD = "https://discord.com/invite/N7xeKNHkr9" -- the link on the game's own button
local FRAMES_BETWEEN_LOOKS = 3

-- It starts games and loads saves. There's one for as long as the game is open.
local starter
local function Starter()
    if not Pieces.IsReal(starter) then starter = FindFirstOf("BP_MenuSubsystem_C") end
    if not Pieces.IsReal(starter) then error("the part of the game that loads saves wasn't found", 0) end
    return starter
end

function MenuActions.Continue() Starter():ButtonClicked_ContinueSave() end
function MenuActions.LoadGame() Starter():ButtonClicked_LoadSave() end

-- The game opens its own window, and ours goes over it.
function MenuActions.NewGame(player, menu)
    Starter():ButtonClicked_NewSave()
    NewGameWindow.Show(player, Starter(), menu)
end

function MenuActions.PatchNotes(player) StaticFindObject(PATCH_NOTES):OpenPatchNoteHistory(player) end

function MenuActions.Settings(player)
    local window = Pieces.Make(SETTINGS_CLASS, player)
    window.FromMainMenu = true -- opens straight to the settings
    window:AddToViewport(LAYER)
end

-- Our menu is put away while they play, like the game's. They close themselves, so look until they're gone.
function MenuActions.Credits(player, menu)
    local credits = Pieces.Make(CREDITS_CLASS, player)
    credits:AddToViewport(LAYER)
    menu.Hide()
    local path = credits:GetFullName():match("^%S+%s+(.+)$")
    local function Look()
        local worked, isUp = pcall(function()
            local now = StaticFindObject(path)
            return Pieces.IsReal(now) and now:IsInViewport()
        end)
        if not (worked and isUp) then return menu.Show() end
        ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, Look)
    end
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, Look)
end

function MenuActions.Quit(player) StaticFindObject(SYSTEM):QuitGame(player, player, 0, false) end

function MenuActions.Discord() StaticFindObject(SYSTEM):LaunchURL(DISCORD) end

return MenuActions

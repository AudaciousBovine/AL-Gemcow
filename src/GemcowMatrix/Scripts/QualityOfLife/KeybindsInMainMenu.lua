--[[
    Keybinds in Main Menu
    Puts the Keybinds tab back when the settings are opened from the main menu, where the game hides it.

    The main menu opens the same window as the pause menu, so the page is already there. Only its tab isn't. The rows
    get their keys from a list that the game fills in when a save loads, except for the ones you've changed, so this
    fills it in as soon as you're at the main menu. That only lists the keys. It doesn't make them do anything there.
]]

local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local KeybindsInMainMenu = {}

local MENU_CLASS = "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C" -- the settings are part of the pause menu
local MOVEMENT = "/Game/Hyper/Locomotion/Input/InputMappings/"
-- The game's keys, with their defaults. The ones for moving and sprinting, and for interacting, are in their own lists.
local KEY_LISTS = { "/Game/AGCMC/Input/IMC_GCMC_I", MOVEMENT .. "IM_Movement", MOVEMENT .. "IM_Interaction" }

local function KeySettings()
    local input = FindFirstOf("EnhancedInputLocalPlayerSubsystem")
    local settings = Pieces.IsReal(input) and input.UserSettings
    if not (settings and Pieces.IsReal(settings)) then error("the game's key settings weren't found") end
    return settings
end

function KeybindsInMainMenu.Start(context)
    -- Runs once the game has hidden the tab, before it's drawn.
    local function OnMenuOpens(menu)
        if not menu.FromMainMenu or not context.Active() then return end
        local tab = menu.Button_Setting_Keybinds
        if not Pieces.IsReal(tab:GetParent()) then
            context.Log("The Keybinds tab was taken off the main menu's settings, not only hidden.")
            return
        end
        tab:SetVisibility(Pieces.VISIBLE)
    end

    local function Connect()
        context.Attempt("Following the main menu's settings", function()
            Pieces.Class(MENU_CLASS) -- so it's loaded, since it can't be followed until then
            Follow(MENU_CLASS, "Construct", OnMenuOpens, context.Attempt)
        end)
    end

    -- Before the settings open, since the rows read their keys while they're being made.
    local isFilled = false
    local function FillKeys()
        if isFilled or not context.Active() then return end
        context.Attempt("Listing the game's keys", function()
            local settings = KeySettings()
            for _, path in ipairs(KEY_LISTS) do
                settings:RegisterInputMappingContext(Pieces.Load(path))
            end
            isFilled = true
            context.Log("Listed the game's keys for the main menu.")
        end)
    end

    State.Follow(function()
        if State.Place() == "Main Menu" then FillKeys() end
        if State.Is("System") then Connect() end
    end)
    ExecuteInGameThread(function()
        Connect()
        -- The main menu can open while the mod is still starting, before this hears about it.
        if State.Place() == "Main Menu" and State.Player() then FillKeys() end
    end)
end

return KeybindsInMainMenu

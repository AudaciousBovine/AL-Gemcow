--[[
    Menu Button
    The button that opens the Mod Configuration Menu, on the main menu and the pause menu.

    - MenuButton.Add(menu, info) puts it under the menu's Settings button. Info is the menu's, from main.lua.
    - MenuButton.MenuOf(button) is the menu it's on, if that's one of ours, and whether it's the pause menu.
    - MenuButton.Rename() is for when Button Name changes.
]]

local Localization = require("Localization")
local ModList = require("ModList")
local Tools = require("Tools")

require("KeyRow") -- adds Matrix's folder, for the picture

local MenuButton = {}

local Say = Localization.Text
local Log, IsReal = Tools.Log, Tools.IsReal
local ICON_FILE = "/Game/AGCMC/UIMisc/Texture/T_Icon_JewelryDesign_GearGem" -- a gear with a cut gem in it
local OWN_ICON = "/Assets/Icons/UI_Icon_MCM.png" -- ours, as big as the game's cog. It needs Gemcow Matrix to load it.
local MOD_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]")
local hasPictures, Picture = pcall(require, "Framework.Picture")

local NAMES = {
    ModConfiguration = "Button.ModConfiguration",
    ModSettings = "Button.ModSettings",
    GemcowSettings = "Button.GemcowSettings",
    MCM = "Button.MCM",
}

local ourButtons = {} -- each one with its menu, by the menu's address

-- New things can only go at the end of the list, so move everything after Settings behind ours.
local function MoveUnder(list, settingsButton, count)
    local settingsAddress = settingsButton:GetAddress()
    local after, found = {}, false
    for i = 0, count - 1 do
        local child = list:GetChildAt(i)
        if found then table.insert(after, child) end
        if child:GetAddress() == settingsAddress then found = true end
    end
    for _, child in ipairs(after) do
        local alignment = child.Slot.HorizontalAlignment
        list:AddChild(child)
        child.Slot:SetHorizontalAlignment(alignment) -- adding it again resets this
    end
end

-- The usual name if the config has one that isn't a choice.
local function ButtonName()
    local name = NAMES[ModList.OwnSetting("ButtonName", "string") or ""] or NAMES.ModConfiguration
    return FText(Say(name))
end

-- Renames the buttons that are already on a menu, so a change to Button Name shows right away.
function MenuButton.Rename()
    for _, ours in pairs(ourButtons) do
        if IsReal(ours.Button) then
            ours.Button.ButtonText = ButtonName()
            ours.Button.WBP_GCMCText.Text = ButtonName()
            ours.Button.WBP_GCMCText:Refresh()
        end
    end
end

function MenuButton.Add(menu, info)
    local address = menu:GetAddress()
    local existing = ourButtons[address]
    if existing and IsReal(existing.Button) and IsReal(existing.Button:GetParent()) then return end

    local settingsButton = menu[info.Settings]
    local list = IsReal(settingsButton) and settingsButton:GetParent()
    if not (list and IsReal(list)) then
        Log("The Settings button wasn't found on the " .. info.Name .. ".")
        return
    end

    -- Make another of the game's own menu buttons, so it looks and feels the same.
    local controller = menu:GetOwningPlayer()
    local button = Tools.MakeAnother(settingsButton:GetClass(), controller)

    local count = list:GetChildrenCount()
    button.ButtonText = ButtonName() -- set before adding it, because the button reads these as it's drawn
    local icon = hasPictures and Picture.From(controller, MOD_FOLDER .. OWN_ICON) or Tools.Load(ICON_FILE)
    if icon then button.TextureIcon = icon else Log("The icon wasn't found, so the button has none.") end
    list:AddChild(button)
    ourButtons[address] = { Button = button, Menu = menu, IsPauseMenu = info.IsPauseMenu }
    MoveUnder(list, settingsButton, count)
    Log("Button added to the " .. info.Name .. ".")
end

function MenuButton.MenuOf(button)
    local address = button:GetAddress()
    for menuAddress, ours in pairs(ourButtons) do
        if not IsReal(ours.Button) then
            ourButtons[menuAddress] = nil
        elseif ours.Button:GetAddress() == address then
            return ours.Menu, ours.IsPauseMenu
        end
    end
    return nil
end

return MenuButton

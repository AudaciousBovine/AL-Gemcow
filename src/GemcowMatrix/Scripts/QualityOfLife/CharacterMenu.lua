--[[
    Character Menu
    A key that opens your menu on the page you had open last, and closes it again.

    It presses the game's own key for that page, so when the menu can open, and closing it, are still up to the game.
    The game already used Tab as a second key for Items, and that one can't be changed in its settings. It's taken off
    here so Tab is free. That isn't saved anywhere, so the game has it back the next time it starts without this.
]]

local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local Follow = require("Framework.Follow")
local GameKeys = require("Framework.GameKeys")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local CharacterMenu = {}

local WINDOW_CLASS = "/Game/AGCMC/CharacterAndItem/WBP_CharacterWindow.WBP_CharacterWindow_C"
local CHARACTER_MENU = 0 -- the window is used for many menus, and this is its number for this one

-- The game's key for each page, by the page's number and its name in Menus.
local INPUT = "/Game/AGCMC/Input/"
local PAGES = {
    [0] = { Name = "Abilities", Input = INPUT .. "InputActions/IA_AbilityWindow" },
    [1] = { Name = "Items", Input = INPUT .. "InputActions/IA_InventoryWindow" },
    [2] = { Name = "Jewellery", Input = INPUT .. "InputActions/IA_JewelryWindow" },
    [4] = { Name = "Deeds", Input = INPUT .. "InputActions/IA_ReputationWindow" },
    [5] = { Name = "Codex", Input = INPUT .. "InputActions/IA_CodexWindow" },
}
local ITEMS = PAGES[1]
local KEY_LIST, OLD_KEY = INPUT .. "IMC_GCMC_I", "Tab"

-- Everywhere the game might let you open it, and its own pages, to close it.
local WHERE = {
    "World", "Reception", "Delivery Hatch", "Workbench", "Faceting Table", "Toolbench", "Jewelry Station",
    "Ore Crusher", "Ore Box", "Display Cabinet",
}
for _, page in pairs(PAGES) do WHERE[#WHERE + 1] = page.Name end

local function Input()
    local input = GameKeys.Input()
    if not input then error("the game's input wasn't found") end
    return input
end

local function NameOf(key)
    local worked, name = pcall(function() return key.KeyName:ToString() end)
    return worked and name or key:get().KeyName:ToString()
end

function CharacterMenu.Start(context)
    local last = ITEMS

    local function Press(top)
        local page = last
        for _, each in pairs(PAGES) do
            if each.Name == top then page = each end -- it's open, so its own key closes it
        end
        Input():InjectInputVectorForAction(Pieces.Load(page.Input), { X = 1, Y = 0, Z = 0 }, {}, {})
    end

    Actions.Add({
        What = "Character Menu", Row = "CharacterMenu", Setting = "Key", Default = "TAB", In = WHERE,
        Context = context, Run = Press,
    })

    ExtraKeyRows.Add({
        Name = "CharacterMenu", Words = "Mod.CharacterMenu", Info = "Mod.CharacterMenuKey.Info",
        Setting = "Features.CharacterMenu.Key", Context = context,
    })

    -- Changing page isn't announced, but closing the window is, and it still knows its page then.
    local function OnClosed(window)
        if window.WindowState ~= CHARACTER_MENU then return end
        last = PAGES[window.CharacterWindowField] or last
    end

    local function FreeOldKey()
        if not context.Active() then return end
        Pieces.Load(KEY_LIST):UnmapKey(Pieces.Load(ITEMS.Input), { KeyName = FName(OLD_KEY) })
    end

    local function OnArrive()
        context.Attempt("Following the character menu", function()
            Pieces.Class(WINDOW_CLASS) -- so it's loaded, since it can't be followed until then
            Follow(WINDOW_CLASS, "CustomDestroy", OnClosed, context.Attempt)
        end)
        context.Attempt("Freeing " .. OLD_KEY, function()
            FreeOldKey()
            if not context.Active() then return end
            for _, key in ipairs(Input():QueryKeysMappedToAction(Pieces.Load(ITEMS.Input)) or {}) do
                if NameOf(key) == OLD_KEY then context.Log(OLD_KEY .. " still opens Items too.") end
            end
        end)
    end

    -- As early as possible, since the game remembers its keys from when it first reads them.
    ExecuteInGameThread(function() context.Attempt("Freeing " .. OLD_KEY, FreeOldKey) end)
    State.OnArrive(OnArrive)
end

return CharacterMenu

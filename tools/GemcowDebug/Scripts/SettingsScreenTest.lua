--[[
    Settings Screen Test
    Opens Matrix's settings screen with made-up tabs, to check how it looks. Nothing on it changes a setting. It needs
    Gemcow Matrix. The real settings page is hidden while it's up. Return goes back to that, and Escape closes both.

    Gemcow Settings runs this file each time its button is pressed (see mod.json). It reads Matrix's files again every
    time, so changes to them show here without a restart.
]]

local SETTINGS, SETTINGS_CLASS = "WBP_PauseMenu_C", "/Game/AGCMC/MenuAndSetting/WBP_PauseMenu.WBP_PauseMenu_C"
local LAYER = 2000 -- above everything else
local ICONS = "/Game/AGCMC/UIMisc/Texture/T_Icon_"
local READ_AGAIN = { "Style", "Pieces", "Panel", "OwnScreen", "OwnScroll", "OwnButton", "OwnTooltip", "TabList",
    "SettingsScreen" }
local LINES = 30 -- on the long page, so it has to scroll

-- Matrix's folder is beside this mod's.
local MODS_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][^/\\]+[/\\][^/\\]+[/\\][^/\\]+$")
local MATRIX_SCRIPTS = MODS_FOLDER .. "/GemcowMatrix/Scripts/"
if not package.path:find(MATRIX_SCRIPTS, 1, true) then
    package.path = package.path .. ";" .. MATRIX_SCRIPTS .. "?.lua"
end
for _, name in ipairs(READ_AGAIN) do package.loaded["Framework." .. name] = nil end
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local SettingsScreen = require("Framework.SettingsScreen")
local Style = require("Framework.Style")

-- Kept between presses, so the game's settings are only followed once.
local KEPT = "GemcowDebug.SettingsScreenTest"
local kept = package.loaded[KEPT] or {}
package.loaded[KEPT] = kept

local function Log(text) print("[GemcowDebug] [SettingsScreen] " .. text .. "\n") end

local function Attempt(what, fn)
    local worked, problem = pcall(fn)
    if not worked then Log(what .. " didn't work: " .. tostring(problem)) end
    return worked
end

local function PathOf(window) return window:GetFullName():match("^%S+%s+(.+)$") end

local function RealSettings()
    for _, window in ipairs(FindAllOf(SETTINGS) or {}) do
        if Pieces.IsReal(window) and window:IsInViewport() then return window end
    end
    error("the settings page isn't open", 0)
end

-- One that adds this many lines of words to a page.
local function Lines(count)
    return function(column, owner)
        for i = 1, count do
            local words = Pieces.Words(owner, "Something to set, number " .. i, Style.Text.Medium, Style.Colour.Text)
            column:AddChildToVerticalBox(words):SetPadding({ Left = 0, Top = 8, Right = 0, Bottom = 8 })
        end
    end
end

local function Section(name, icon, count) return { Name = name, Icon = ICONS .. icon, Fill = Lines(count) } end

local function MakeUpTabs()
    local tabs = {
        { Name = "Three Subtabs", Icon = ICONS .. "Cog", Sections = {
            Section("Short Page", "Cube", 3), Section("Long Page", "BookCover", LINES),
            Section("Other", "Scroll", 5) } },
        { Name = "Only One Page", Icon = ICONS .. "Cube", Sections = { Section("Only One Page", "Cube", LINES) } },
        { Name = "No Icon", Sections = { Section("No Icon", "Cube", 4) } },
        { Name = "A Really Long Mod Name", Icon = ICONS .. "Cube", Sections = { Section("Long", "Cube", 4) } },
    }
    for i = #tabs + 1, 12 do
        tabs[i] = { Name = "Tab " .. i, Icon = ICONS .. "Cube", Sections = { Section("Tab " .. i, "Cube", i) } }
    end
    return tabs
end

local function Close()
    if kept.Screen then kept.Screen:Close() end
    kept.Screen = nil
end

local function GoBack()
    Close()
    local settings = kept.Behind and StaticFindObject(kept.Behind)
    if settings and Pieces.IsReal(settings) then settings:SetRenderOpacity(1.0) end
end

-- Escape closes the real settings behind it, so this goes too.
kept.OnSettingsClose = kept.OnSettingsClose or function(window)
    if kept.Behind == PathOf(window) and kept.Close then kept.Close() end
end
kept.Close = Close

Close()
local worked = Attempt("Showing the screen", function()
    local settings = RealSettings()
    kept.Behind = PathOf(settings)
    Follow(SETTINGS_CLASS, "CustomDestroy", kept.OnSettingsClose, Attempt)
    kept.Screen = SettingsScreen.New(settings:GetOwningPlayer(), { Layer = LAYER, Tabs = MakeUpTabs(),
        ReturnWords = "Return", OnReturn = GoBack }, Attempt)
    kept.Screen:Explain("This is where a setting gets explained when the mouse is on it.")
    settings:SetRenderOpacity(0.0)
end)
if worked then Log("Showing the test screen.") else GoBack() end

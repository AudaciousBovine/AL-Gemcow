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
local READ_AGAIN = { "Style", "Pieces", "Panel", "OwnScreen", "OwnScroll", "ButtonLook", "OwnButton", "OwnTooltip",
    "OwnSwitch", "OwnDropdown", "OwnKeyBox", "OwnSlider", "SettingRow", "TabList", "SettingsLayout", "SettingsScreen" }
local MANY, GROUP = 18, 6 -- how many rows are on the long pages, so they scroll, and in each group

-- Matrix's folder is beside this mod's.
local MODS_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][^/\\]+[/\\][^/\\]+[/\\][^/\\]+$")
local MATRIX_SCRIPTS = MODS_FOLDER .. "/GemcowMatrix/Scripts/"
if not package.path:find(MATRIX_SCRIPTS, 1, true) then
    package.path = package.path .. ";" .. MATRIX_SCRIPTS .. "?.lua"
end
for _, name in ipairs(READ_AGAIN) do package.loaded["Framework." .. name] = nil end
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")
local SettingsScreen = require("Framework.SettingsScreen")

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

-- One that adds this many switches to a page, in groups if there are a lot. They only write to the log.
local function Switches(count)
    return function(add, owner)
        for i = 1, count do
            if count > GROUP and i % GROUP == 1 then
                add(SettingRow.Heading(owner, "Group " .. (i // GROUP + 1), i > 1))
            end
            local name = "Something to Set " .. i
            add(SettingRow.Toggle(owner, { Name = name, Explain = "This explains " .. name .. ".", Value = i % 2 == 1,
                OnChange = function(isOn) Log(name .. (isOn and " is on." or " is off.")) end }))
        end
    end
end

-- One of every kind of setting, and the ways they can go wrong: long words, a long list, and one that's greyed out.
local function EveryKind(add, owner)
    local function Row(kind, name, look)
        look.Name, look.Explain = name, look.Explain or "This explains " .. name .. "."
        look.OnChange = function(value) Log(name .. " is " .. tostring(value) .. ".") end
        local row = SettingRow[kind](owner, look)
        add(row)
        return row
    end
    local sizes, many = {}, {}
    for i, name in ipairs({ "Small", "Medium", "Large", "Really Big, With a Long Name" }) do
        sizes[i] = { Name = name, Value = i }
    end
    for i = 1, 20 do many[i] = { Name = "Choice " .. i, Value = i } end

    add(SettingRow.Heading(owner, "One of Each", false))
    Row("Toggle", "Switch", { Value = true, Default = true })
    Row("Action", "Button", { Words = "Press Me", OnClick = function() Log("Button was pressed.") end })
    Row("Choice", "Short List", { Value = 2, Default = 2, Options = sizes })
    Row("Keybind", "Key", { Value = "E", Default = "E" })
    Row("Number", "Slider", { Value = 50, Default = 50, Least = 0, Most = 100, Unit = "%" })
    add(SettingRow.Heading(owner, "Trickier Ones", true))
    Row("Choice", "Long List", { Value = 12, Default = 1, Options = many })
    Row("Number", "Slider With Decimals", { Value = 1.5, Default = 1, Least = 0.5, Most = 2, Step = 0.05 })
    Row("Keybind", "Unbound Key", { Value = "NONE", Default = "SPACE" })
    Row("Toggle", "A setting with a really long name, which has to go onto a second line because it doesn't fit",
        { Value = false, Default = false })
    Row("Toggle", "A setting whose name is even longer than that, so it needs a third line, and the row it's in has to "
        .. "get taller to make room for all of the words in it", { Value = false, Default = false })
    Row("Toggle", "Greyed Out Switch", { Value = true, Default = false }):Enable(false)
    Row("Number", "Greyed Out Slider", { Value = 3, Least = 0, Most = 10 }):Enable(false)
    Row("Choice", "Last One, So Its List Opens Upward", { Value = 5, Default = 1, Options = many })
end

local function Section(name, icon, count) return { Name = name, Icon = ICONS .. icon, Fill = Switches(count) } end

local function MakeUpTabs()
    local tabs = {
        { Name = "Every Kind", Icon = ICONS .. "Cog", Sections = {
            { Name = "Every Kind", Icon = ICONS .. "Cog", Fill = EveryKind } } },
        { Name = "Three Subtabs", Icon = ICONS .. "Cog", Sections = {
            Section("Short Page", "Cube", 3), Section("Long Page", "BookCover", MANY),
            Section("Other", "Scroll", 5) } },
        { Name = "Only One Page", Icon = ICONS .. "Cube", Sections = { Section("Only One Page", "Cube", MANY) } },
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
        ReturnWords = "Return", OnReturn = GoBack, Window = kept.Behind }, Attempt)
    settings:SetRenderOpacity(0.0)
end)
if worked then Log("Showing the test screen.") else GoBack() end

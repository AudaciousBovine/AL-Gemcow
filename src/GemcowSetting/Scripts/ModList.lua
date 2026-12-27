--[[
    Mod List
    Finds every installed mod and its settings. The ones to show come from its mod.json, or from its
    config.lua if it doesn't have one. The mods go in this order:
      1. The mod manager   2. UE4SS's own mods   3. Mods with a mod.json   4. Everything else
]]

local Config = require("Config")
local Json = require("Json")
local Loading = require("Loading")
local Localization = require("Localization")

local ModList = {}

local Say = Localization.Text

local FORMAT = 1 -- the newest mod.json format this understands

-- These come with UE4SS.
local UTILITIES = {
    ActorDumperMod = true, BPML_GenericFunctions = true, BPModLoaderMod = true, CheatManagerEnablerMod = true,
    ConsoleCommandsMod = true, ConsoleEnablerMod = true, EventViewerMod = true, jsbLuaProfilerMod = true,
    Keybinds = true, KismetDebuggerMod = true, LineTraceMod = true, SplitScreenMod = true,
}

-- This file is in <Mods>/<this mod>/Scripts, so the folders are worked out from its own location.
local source = debug.getinfo(1, "S").source:gsub("^@", "")
local MODS_FOLDER, OWN_FOLDER = source:match("^(.*)[/\\]([^/\\]+)[/\\][^/\\]+[/\\][^/\\]+$")

-- Looks through the game's folders for the one called Mods that has this mod in it.
local function FindMods(folder)
    for name, inside in pairs(folder) do
        if type(inside) == "table" then
            if name == "Mods" and inside[OWN_FOLDER] then return inside end
            local found = FindMods(inside)
            if found then return found end
        end
    end
    return nil
end

local function Text(value)
    return type(value) == "string" and value ~= "" and value or nil
end

-- A setting's value comes from the mod's own config.lua, and goes back there when it's changed.
local function AddSetting(mod, name, description, path, file)
    file = file or MODS_FOLDER .. "/" .. mod.Folder .. "/config.lua"
    local value, problem = Config.Read(file, path)
    table.insert(mod.Settings, {
        Name = name, Description = description, Path = path, Value = value, Problem = problem,
        Save = function(on) return Config.Write(file, path, on) end,
    })
end

-- The same, but for picking one of a few choices. The config holds the choice's value as text.
local function AddChoice(mod, name, description, path, choices)
    local file = MODS_FOLDER .. "/" .. mod.Folder .. "/config.lua"
    local value, problem = Config.Read(file, path, "string")
    local isKnown = false
    for _, choice in ipairs(choices) do isKnown = isKnown or choice.Value == value end
    if value and not isKnown then problem = Say("Problem.NotAChoice", { setting = path, value = value }) end
    table.insert(mod.Settings, {
        Name = name, Description = description, Value = value, Choices = choices, Problem = problem,
        Save = function(picked) return Config.Write(file, path, picked) end,
    })
end

-- The same, but for a key. The config holds its name in UE4SS as text. isAny is for one that can be Shift, Ctrl or Alt.
local function AddKey(mod, name, description, path, isAny)
    local file = MODS_FOLDER .. "/" .. mod.Folder .. "/config.lua"
    local value, problem = Config.Read(file, path, "string")
    table.insert(mod.Settings, {
        Name = name, Description = description, Path = path, Value = value, IsKey = true, IsAnyKey = isAny,
        Problem = problem,
        Save = function(key) return Config.Write(file, path, key) end,
    })
end

-- A button that runs one of the mod's own files. It runs inside this mod, and is read again for each press.
local function AddButton(mod, name, description, words, script)
    table.insert(mod.Settings, {
        Name = name, Description = description, ButtonText = words,
        Press = function() dofile(MODS_FOLDER .. "/" .. mod.Folder .. "/" .. script) end,
    })
end

-- A heading. Everything after it goes under it, until the next one. With an icon, it's a subtab in Gemcow's look.
local function AddHeader(mod, name, icon)
    table.insert(mod.Settings, { Header = name, Icon = icon })
end

-- What Reset puts a setting back to, if the mod.json says. It has to be something the setting can be.
local function KeepDefault(setting, default)
    if setting.IsKey and Text(default) then setting.Default = default:upper() end
    if not setting.IsKey and not setting.Choices and type(default) == "boolean" then setting.Default = default end
    for _, choice in ipairs(setting.Choices or {}) do
        if choice.Value == default then setting.Default = default end
    end
end

-- Headings don't count.
local function HasSettings(mod)
    for _, setting in ipairs(mod.Settings) do
        if not setting.Header then return true end
    end
    return false
end

-- "GetUpExitsMore" gives "Get Up Exits More".
local function Spaced(name)
    name = name:gsub("_", " "):gsub("(%l)(%u)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2")
    return (name:gsub("^%l", string.upper):gsub(" %l", string.upper))
end

-- "Features.GetUpExitsMore.Enabled" is called "Get Up Exits More", and it's in "Features".
local function NameFromPath(path)
    local parts = {}
    for part in path:gmatch("[^.]+") do table.insert(parts, Spaced(part)) end
    local last = parts[#parts]:lower()
    if #parts > 1 and (last == "enabled" or last == "enable") then table.remove(parts) end
    return table.remove(parts), table.concat(parts, ", ")
end

-- For mods without a mod.json: shows every on/off setting in their config.lua, under a heading for each
-- group. Ones that aren't in a group come first.
local function ScanConfig(mod)
    for _, place in ipairs({ "/config.lua", "/Scripts/config.lua" }) do
        local file = MODS_FOLDER .. "/" .. mod.Folder .. place
        local found, count = {}, {}
        for _, setting in ipairs(Config.Settings(Config.ReadFile(file) or "")) do
            if type(setting.Value) == "boolean" then table.insert(found, setting) end -- text could be anything
        end
        for _, setting in ipairs(found) do count[setting.Path] = (count[setting.Path] or 0) + 1 end
        local groups, inGroup = { "" }, { [""] = {} }
        for _, setting in ipairs(found) do
            -- Ones in a list have no name of their own, so there's no telling them apart.
            if count[setting.Path] == 1 and not setting.Path:find("?", 1, true) then
                local name, group = NameFromPath(setting.Path)
                if not inGroup[group] then
                    inGroup[group] = {}
                    table.insert(groups, group)
                end
                table.insert(inGroup[group], { Name = name, Path = setting.Path })
            end
        end
        for _, group in ipairs(groups) do
            if group ~= "" then AddHeader(mod, group) end
            for _, setting in ipairs(inGroup[group]) do
                AddSetting(mod, setting.Name, Say("Scan.Info"), setting.Path, file)
            end
        end
        if #mod.Settings > 0 then return end
    end
end

-- Windows opens a file:/// link to a folder in File Explorer.
local function AddFolderButton(mod)
    table.insert(mod.Settings, {
        Name = Say("Folder.Name"), Description = Say("Folder.Info"),
        ButtonText = Say("Folder.Button"),
        Press = function()
            local link = "file:///" .. MODS_FOLDER:gsub("\\", "/"):gsub("[%% #]", function(letter)
                return ("%%%02X"):format(letter:byte())
            end)
            StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):LaunchURL(link)
        end,
    })
end

local onAtStart = {} -- which mods were on when the game started, by folder

-- The switch at the top of each page that turns the whole mod on or off.
local function AddLoadSwitch(mod)
    local isOn = Loading.IsOn(MODS_FOLDER, mod.Folder)
    if onAtStart[mod.Folder] == nil then onAtStart[mod.Folder] = isOn end
    table.insert(mod.Settings, 1, {
        Name = Say("Load.Name"),
        Description = Say(mod.IsUtility and "Load.InfoUtility" or "Load.Info"),
        Value = isOn,
        IsLoadSwitch = true,
        AtStart = onAtStart[mod.Folder],
        Save = function(on) return Loading.Set(MODS_FOLDER, mod.Folder, on) end,
    })
end

-- Fills in what the mod.json says. Leaves a message in mod.Problem if it can't be used.
local function ReadInfo(mod, text)
    local info, problem = Json.Read(text)
    if problem then
        mod.Problem = Say("Problem.Mistake", { problem = problem })
        return
    end
    if type(info) ~= "table" then
        mod.Problem = Say("Problem.Bracket")
        return
    end
    if type(info.format) == "number" and info.format > FORMAT then
        mod.Problem = Say("Problem.Newer")
        return
    end

    -- A mod can write its words here, or use tags from its own Localization folder.
    local function Words(value)
        return Localization.FromMod(MODS_FOLDER .. "/" .. mod.Folder, Text(value))
    end
    mod.Name = Words(info.name) or mod.Name
    mod.Icon, mod.Description = Text(info.icon), Words(info.description)
    mod.Subtitle, mod.Author, mod.Version = Words(info.subtitle), Text(info.author), Text(info.version)

    for i, setting in ipairs(type(info.settings) == "table" and info.settings or {}) do
        local isTable = type(setting) == "table"
        local path, count = isTable and Text(setting.setting), #mod.Settings
        if isTable and setting.type == "header" then
            local name = Words(setting.name)
            if name then AddHeader(mod, name, Text(setting.icon)) end
            if not name then mod.Skipped = "Header " .. i .. " doesn't have a name." end
        elseif isTable and setting.type == "button" then
            local script, name = Text(setting.script), Words(setting.name)
            if script and name then
                AddButton(mod, name, Words(setting.description) or "", Words(setting.button) or name, script)
            else
                mod.Skipped = "Button " .. i .. " needs a name and a script."
            end
        elseif not path then
            mod.Skipped = "Setting " .. i .. " doesn't say which setting it is."
        elseif setting.type == "toggle" then
            AddSetting(mod, Words(setting.name) or path, Words(setting.description) or "", path)
        elseif setting.type == "key" then
            AddKey(mod, Words(setting.name) or path, Words(setting.description) or "", path, setting.modifiers == true)
        elseif setting.type == "choice" then
            local choices = {}
            for _, choice in ipairs(type(setting.choices) == "table" and setting.choices or {}) do
                local value = type(choice) == "table" and Text(choice.value)
                if value then table.insert(choices, { Value = value, Name = Words(choice.name) or value }) end
            end
            if #choices > 0 then
                AddChoice(mod, Words(setting.name) or path, Words(setting.description) or "", path, choices)
            else
                mod.Skipped = path .. " doesn't have any choices."
            end
        else
            mod.Skipped = path .. " is a kind of setting this version doesn't know."
        end
        if path and #mod.Settings > count then KeepDefault(mod.Settings[#mod.Settings], setting.default) end
    end
end

-- One of this mod's own on/off settings, or nil if it's not in the config.
function ModList.OwnSetting(path)
    return (Config.Read(MODS_FOLDER .. "/" .. OWN_FOLDER .. "/config.lua", path))
end

function ModList.Read()
    local mods = {}
    local showUtilities = ModList.OwnSetting("ShowUtilities")
    local installed = FindMods(IterateGameDirectories() or {}) or {}
    for folder, inside in pairs(installed) do
        -- Every mod has one of these. Folders without them, like UE4SS's "shared", aren't mods.
        local isMod = type(inside) == "table" and (inside.Scripts or inside.scripts or inside.dlls)
        if isMod and (showUtilities or not UTILITIES[folder]) then
            local mod = { Folder = folder, Name = folder, Settings = {} }
            local text = Config.ReadFile(MODS_FOLDER .. "/" .. folder .. "/mod.json")
            mod.HasInfo = text ~= nil
            if text then ReadInfo(mod, text) else ScanConfig(mod) end
            if folder == OWN_FOLDER then
                mod.IsManager, mod.TabName, mod.Order = true, Say("Menu.Tab"), 1
                AddFolderButton(mod)
            else
                mod.IsUtility = UTILITIES[folder] == true
                mod.HasSettings = HasSettings(mod)
                AddLoadSwitch(mod)
                mod.Order = mod.IsUtility and 2 or mod.HasInfo and 3 or 4
            end
            table.insert(mods, mod)
        end
    end
    table.sort(mods, function(a, b)
        if a.Order ~= b.Order then return a.Order < b.Order end
        if a.Name:lower() ~= b.Name:lower() then return a.Name:lower() < b.Name:lower() end
        return a.Folder < b.Folder
    end)
    return mods
end

return ModList

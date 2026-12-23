--[[
    Mod List
    Finds every installed mod and its settings. The ones to show come from its mod.json, or from its
    config.lua if it doesn't have one. The mods go in this order:
      1. The mod manager   2. UE4SS's own mods   3. Mods with a mod.json   4. Everything else
]]

local Config = require("Config")
local Json = require("Json")
local Loading = require("Loading")

local ModList = {}

local FORMAT = 1 -- the newest mod.json format this understands

-- These come with UE4SS.
local UTILITIES = {
    ActorDumperMod = true, BPML_GenericFunctions = true, BPModLoaderMod = true, CheatManagerEnablerMod = true,
    ConsoleCommandsMod = true, ConsoleEnablerMod = true, EventViewerMod = true, jsbLuaProfilerMod = true,
    Keybinds = true, KismetDebuggerMod = true, LineTraceMod = true, SplitScreenMod = true,
}

-- This file is in <Mods>/<this mod>/Scripts, so the folders are worked out from its own location.
local MODS_FOLDER, OWN_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\]([^/\\]+)[/\\][^/\\]+[/\\][^/\\]+$")

local function ReadFile(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local text = file:read("a")
    file:close()
    return text
end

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
        Name = name, Description = description, Value = value, Problem = problem,
        Save = function(on) return Config.Write(file, path, on) end,
    })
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

-- For mods without a mod.json: shows every on/off setting in their config.lua.
local function ScanConfig(mod)
    for _, place in ipairs({ "/config.lua", "/Scripts/config.lua" }) do
        local file = MODS_FOLDER .. "/" .. mod.Folder .. place
        local found, count = Config.Settings(ReadFile(file) or ""), {}
        for _, setting in ipairs(found) do count[setting.Path] = (count[setting.Path] or 0) + 1 end
        for _, setting in ipairs(found) do
            -- Ones in a list have no name of their own, so there's no telling them apart.
            if count[setting.Path] == 1 and not setting.Path:find("?", 1, true) then
                local name, group = NameFromPath(setting.Path)
                AddSetting(mod, name, (group ~= "" and "In " .. group .. ". " or "")
                    .. "This mod may need a restart to notice the change.", setting.Path, file)
            end
        end
        if #mod.Settings > 0 then return end
    end
end

-- Windows opens a file:/// link to a folder in File Explorer.
local function AddFolderButton(mod)
    table.insert(mod.Settings, {
        Name = "Mods Folder", Description = "Opens the folder your mods are in.",
        ButtonText = "Open Folder",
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
        Name = "Load Mod",
        Description = "Whether the game loads this mod when it starts. Changes need a restart."
            .. (mod.IsUtility and " Other mods may need this one to work." or ""),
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
        mod.Problem = "The mod.json has a mistake on " .. problem .. "."
        return
    end
    if type(info) ~= "table" then
        mod.Problem = "The mod.json needs to start with a { bracket."
        return
    end
    if type(info.format) == "number" and info.format > FORMAT then
        mod.Problem = "This mod.json is for a newer version of the mod manager."
        return
    end

    mod.Name = Text(info.name) or mod.Name
    mod.Subtitle, mod.Author, mod.Version = Text(info.subtitle), Text(info.author), Text(info.version)

    for i, setting in ipairs(type(info.settings) == "table" and info.settings or {}) do
        local path = type(setting) == "table" and Text(setting.setting)
        if not path then
            mod.Skipped = "Setting " .. i .. " doesn't say which setting it is."
        elseif setting.type ~= "toggle" then
            mod.Skipped = path .. " is a kind of setting this version doesn't know."
        else
            AddSetting(mod, Text(setting.name) or path, Text(setting.description) or "", path)
        end
    end
end

function ModList.Read()
    local mods = {}
    local showUtilities = Config.Read(MODS_FOLDER .. "/" .. OWN_FOLDER .. "/config.lua", "ShowUtilities")
    local installed = FindMods(IterateGameDirectories() or {}) or {}
    for folder, inside in pairs(installed) do
        -- Every mod has one of these. Folders without them, like UE4SS's "shared", aren't mods.
        local isMod = type(inside) == "table" and (inside.Scripts or inside.scripts or inside.dlls)
        if isMod and (showUtilities or not UTILITIES[folder]) then
            local mod = { Folder = folder, Name = folder, Settings = {} }
            local text = ReadFile(MODS_FOLDER .. "/" .. folder .. "/mod.json")
            mod.HasInfo = text ~= nil
            if text then ReadInfo(mod, text) else ScanConfig(mod) end
            if folder == OWN_FOLDER then
                mod.IsManager, mod.TabName, mod.Order = true, "Mod Manager", 1
                AddFolderButton(mod)
            else
                mod.IsUtility = UTILITIES[folder] == true
                mod.HasSettings = #mod.Settings > 0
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

--[[
    Mods Folder
    Where the mods are.

    - ModsFolder.PATH is the folder with all of them, and ModsFolder.HOME is Matrix's own.
    - ModsFolder.All() is what's in it: each mod's folder by its name, the way UE4SS lists them. It's only looked
      through once, since mods only load when the game starts.
    - ModsFolder.IsOn(folder) is whether UE4SS loads that mod. It's also only looked up once for each.
]]

local Files = require("Framework.Files")

local ModsFolder = {}

-- This file is in <Mods>/<this mod>/Scripts/Framework.
local HOME = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]") or "Mods/GemcowMatrix"
local PATH, OWN = HOME:match("^(.*)[/\\]([^/\\]+)$")
ModsFolder.HOME, ModsFolder.PATH = HOME, PATH

local all

-- Looks through the game's folders for the one called Mods that has this mod in it.
local function Find(folder)
    for name, inside in pairs(folder) do
        if type(inside) == "table" then
            if name == "Mods" and inside[OWN] then return inside end
            local found = Find(inside)
            if found then return found end
        end
    end
    return nil
end

function ModsFolder.All()
    all = all or Find(IterateGameDirectories() or {}) or {}
    return all
end

-- UE4SS loads a mod if it has an enabled.txt, or if mods.txt lists it with a 1.
local function LookUp(folder)
    if Files.Read(PATH .. "/" .. folder .. "/enabled.txt") then return true end
    for line in (Files.Read(PATH .. "/mods.txt") or ""):gmatch("[^\r\n]+") do
        if line:match("^%s*([^;:]-)%s*:%s*1%s*$") == folder then return true end
    end
    return false
end

local isOn = {} -- by folder

function ModsFolder.IsOn(folder)
    if isOn[folder] == nil then isOn[folder] = LookUp(folder) end
    return isOn[folder]
end

return ModsFolder

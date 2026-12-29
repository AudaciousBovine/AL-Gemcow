--[[
    Mods Folder
    Where the mods are.

    - ModsFolder.PATH is the folder with all of them, and ModsFolder.HOME is Matrix's own.
    - ModsFolder.All() is what's in it: each mod's folder by its name, the way UE4SS lists them. It's only looked
      through once, since mods only load when the game starts.
]]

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

return ModsFolder

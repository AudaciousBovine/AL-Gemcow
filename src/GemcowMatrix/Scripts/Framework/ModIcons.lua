--[[
    Mod Icons
    The icons that come with mods: every PNG in a mod's Assets/Icons folder. Icons uses this, so nothing else has to.

    One is called by its mod's folder and its file, without the .png, such as "GemcowMatrix/UI_Icon_GemHeart".
    The folders are looked through once, the first time they're needed. A new icon shows up after a restart.

    - ModIcons.All() is all of their names, in order.
    - ModIcons.IsOne(name) is whether it's written like one. It doesn't have to be installed.
    - ModIcons.Find(name) is its full name, also from the short one, or nil if it isn't installed.
    - ModIcons.ShortName(icon) is only the file's part, without UI_Icon_.
    - ModIcons.Picture(owner, icon) is its picture, or nil if it couldn't be loaded.
]]

local Picture = require("Framework.Picture")

local ModIcons = {}

-- This file is in <Mods>/<this mod>/Scripts/Framework.
local MODS_FOLDER, OWN_FOLDER = debug.getinfo(1, "S").source:gsub("^@", "")
    :match("^(.*)[/\\]([^/\\]+)[/\\][Ss]cripts[/\\]")

local all, byName -- nothing until they've been looked for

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

local function Look()
    all, byName = {}, {}
    for mod, inside in pairs(FindMods(IterateGameDirectories() or {}) or {}) do
        local assets = type(inside) == "table" and inside.Assets
        for _, file in pairs(assets and assets.Icons and assets.Icons.__files or {}) do
            -- Square brackets are left out, since they're around an icon's name in text.
            local name = file.__name:match("^([^%[%]]+)%.[Pp][Nn][Gg]$")
            if name then all[#all + 1] = mod .. "/" .. name end
        end
    end
    table.sort(all)
    for _, icon in ipairs(all) do
        local short = ModIcons.ShortName(icon)
        byName[icon], byName[short] = icon, byName[short] or icon
    end
end

function ModIcons.All()
    if not all then Look() end
    return all
end

function ModIcons.IsOne(name) return name:find("^[^/\\]+/[^/\\%[%]]+$") ~= nil end

function ModIcons.Find(name)
    if not all then Look() end
    return byName[name]
end

function ModIcons.ShortName(icon) return (icon:match("[^/]+$"):gsub("^UI_Icon_(.)", "%1")) end

function ModIcons.Picture(owner, icon)
    local mod, name = icon:match("^(.-)/(.+)$")
    return Picture.From(owner, MODS_FOLDER .. "/" .. mod .. "/Assets/Icons/" .. name .. ".png")
end

return ModIcons

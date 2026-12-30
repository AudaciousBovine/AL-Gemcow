--[[
    Picture
    Loads our own pictures, as PNGs. Any mod can use this one, so changing something here changes it for all of them.

    - Picture.From(owner, path) is the picture, by its whole path, so a mod can have its own Assets folder.
    - Picture.Load(owner, name) is one from Matrix's Assets folder, by its folder and file name without the .png, such
      as "Glyphs/Lock".

    Both give back nothing if it couldn't be loaded, so have something else to show. Pieces.Picture takes what they give
    back. An icon should be white on a see-through background, since the menus add the colour, and 256 x 256.
]]

local ByName = require("Framework.ByName")
local IsReal = require("Framework.Pieces").IsReal
local ModsFolder = require("Framework.ModsFolder")

local Picture = {}

local LIBRARY = "/Script/Engine.Default__KismetRenderingLibrary"
local FOLDER = ModsFolder.HOME .. "/Assets/"

local names = {} -- what the game calls each one, by path; false if it couldn't be loaded, so it's only tried once

local function Read(owner, path)
    local file = io.open(path, "rb")
    if not file then error("there's no " .. path) end
    file:close()
    local picture = StaticFindObject(LIBRARY):ImportFileAsTexture2D(owner, path)
    if not IsReal(picture) then error("the game couldn't read " .. path) end
    return picture
end

-- The game throws a picture away once nothing on the screen is using it, so that one's loaded again. Another picture
-- can end up at the same address by then, so this goes by the name.
function Picture.From(owner, path)
    if names[path] == false then return nil end
    local before = ByName.Find(names[path])
    if before then return before end
    local worked, picture = pcall(Read, owner, path)
    names[path] = worked and ByName.PathOf(picture)
    if worked then return picture end
    print("[GemcowMatrix] Couldn't load a picture: " .. tostring(picture) .. "\n")
end

function Picture.Load(owner, name) return Picture.From(owner, FOLDER .. name .. ".png") end

return Picture

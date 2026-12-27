--[[
    Picture
    Loads our own pictures, as PNGs. Any mod can use this one, so changing something here changes it for all of them.

    - Picture.From(owner, path) is the picture, by its whole path, so a mod can have its own Assets folder.
    - Picture.Load(owner, name) is one from Matrix's Assets folder, by its folder and file name without the .png, such
      as "Glyphs/Lock".

    Both give back nothing if it couldn't be loaded, so have something else to show. Pieces.Picture takes what they give
    back. An icon should be white on a see-through background, since the menus add the colour, and 256 x 256.
]]

local IsReal = require("Framework.Pieces").IsReal

local Picture = {}

local LIBRARY = "/Script/Engine.Default__KismetRenderingLibrary"
local FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]") .. "/Assets/"

local loaded = {} -- by path; false if it couldn't be, so it's only tried once

local function Read(owner, path)
    local file = io.open(path, "rb")
    if not file then error("there's no " .. path) end
    file:close()
    local picture = StaticFindObject(LIBRARY):ImportFileAsTexture2D(owner, path)
    if not IsReal(picture) then error("the game couldn't read " .. path) end
    return picture
end

-- The game throws a picture away once nothing on the screen is using it, so that one's loaded again.
function Picture.From(owner, path)
    if loaded[path] == false then return nil end
    if IsReal(loaded[path]) then return loaded[path] end
    local worked, picture = pcall(Read, owner, path)
    loaded[path] = worked and picture
    if worked then return picture end
    print("[GemcowMatrix] Couldn't load a picture: " .. tostring(picture) .. "\n")
end

function Picture.Load(owner, name) return Picture.From(owner, FOLDER .. name .. ".png") end

return Picture

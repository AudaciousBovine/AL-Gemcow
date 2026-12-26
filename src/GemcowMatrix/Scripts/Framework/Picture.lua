--[[
    Picture
    Loads our own pictures from Matrix's Assets folder, as PNGs. Other Gemcow mods use this one too, so changing
    something here changes it for all of them.

    - Picture.Load(owner, name) is the picture, by its folder and file name without the .png, such as "Glyphs/Lock".
      It's nothing if it couldn't be loaded, so have something else to show. Pieces.Picture takes what it gives back.
]]

local IsReal = require("Framework.Pieces").IsReal

local Picture = {}

local LIBRARY = "/Script/Engine.Default__KismetRenderingLibrary"
local FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]") .. "/Assets/"

local loaded = {} -- by name; false if it couldn't be, so it's only tried once

local function Read(owner, name)
    local path = FOLDER .. name .. ".png"
    local file = io.open(path, "rb")
    if not file then error("there's no " .. path) end
    file:close()
    local picture = StaticFindObject(LIBRARY):ImportFileAsTexture2D(owner, path)
    if not IsReal(picture) then error("the game couldn't read " .. path) end
    return picture
end

-- The game throws a picture away once nothing on the screen is using it, so that one's loaded again.
function Picture.Load(owner, name)
    if loaded[name] == false then return nil end
    if IsReal(loaded[name]) then return loaded[name] end
    local worked, picture = pcall(Read, owner, name)
    loaded[name] = worked and picture
    if worked then return picture end
    print("[GemcowMatrix] Couldn't load a picture: " .. tostring(picture) .. "\n")
end

return Picture

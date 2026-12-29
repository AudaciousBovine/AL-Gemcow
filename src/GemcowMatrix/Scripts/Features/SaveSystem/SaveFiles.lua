--[[
    Save Files
    Finds and copies the game's saves. Each one is a folder with the same three files in it.

    Every path here starts from the game's own SaveGames folder, so "Lapidary" is that save, and "../GemcowBackups/x" is
    beside it.

    - SaveFiles.List() is the names of all the game's saves, newest first.
    - SaveFiles.Names(list) is one of the game's own lists of names, as a plain one.
    - SaveFiles.Exists(path) is whether there's a save there, and SaveFiles.IsSame(one, other) is whether two
      of them are the same save.
    - SaveFiles.Copy(from, to) copies one save. The folder it goes in is made if it isn't there.
    - SaveFiles.Empty(path) deletes one save's files. A script can't delete the folder, so that stays.
    - SaveFiles.Read(path) is what's in a file, or nothing if it isn't there. SaveFiles.Write(path, text) needs its
      folder to be there already.
    - SaveFiles.ReadTable(path) is the table in one of our own files, or nothing if it isn't there or has a mistake.
    - SaveFiles.NeedFolder(path) makes a folder that isn't there yet.
    - SaveFiles.Where(path) is the whole path to it on your computer.
    - SaveFiles.Rename(from, to) is for a folder. Gives back whether it worked.
    - SaveFiles.Safely(fn) runs fn so that folders can have letters from any language. Use it around all of the above
      but List and Names. Errors come through.
]]

local Pieces = require("Framework.Pieces")

local SaveFiles = {}

local ENGINE = "/Script/Engine.Default__"
local EMS = "/Script/EasyMultiSave.Default__EMSFunctionLibrary"
local EMPTY_SAVE = "/Script/EasyMultiSave.EMSInfoSaveGame" -- any kind of save works, it's only for making a folder
local FILES = { "CustomSave.sav", "Level.sav", "Slot.sav" }
local ANY_LANGUAGE, LETTERS = ".UTF8", "ctype"

local root -- the SaveGames folder

local function Full(path)
    if not root then
        root = StaticFindObject(ENGINE .. "KismetSystemLibrary"):GetProjectSavedDirectory():ToString() .. "SaveGames/"
    end
    return root .. path
end

function SaveFiles.Safely(fn)
    local before = os.setlocale(nil, LETTERS)
    os.setlocale(ANY_LANGUAGE, LETTERS)
    local worked, result = pcall(fn)
    os.setlocale(before, LETTERS)
    if not worked then error(result, 0) end
    return result
end

function SaveFiles.Names(list)
    local names = {}
    for i = 1, #list do
        local name = list[i]
        if type(name) ~= "string" then name = (name.get and name:get() or name):ToString() end
        names[i] = name
    end
    return names
end

function SaveFiles.List()
    return SaveFiles.Names(StaticFindObject(EMS):GetSortedSaveSlots(FindFirstOf("PlayerController")))
end

function SaveFiles.Read(path)
    local file = io.open(Full(path), "rb")
    if not file then return nil end
    local all = file:read("a")
    file:close()
    return all
end

function SaveFiles.Write(path, text)
    local file, problem = io.open(Full(path), "wb")
    if not file then error(problem, 0) end
    local worked, trouble = file:write(text)
    file:close()
    if not worked then error(trouble, 0) end
end

function SaveFiles.ReadTable(path)
    local text = SaveFiles.Read(path)
    local made = text and load(text, path, "t", {})
    if not made then return nil end
    local worked, result = pcall(made)
    return worked and type(result) == "table" and result or nil
end

-- The smallest of the three files, which has the exact time it was saved.
local function StampOf(path) return SaveFiles.Read(path .. "/" .. FILES[#FILES]) end

function SaveFiles.Exists(path) return StampOf(path) ~= nil end

function SaveFiles.IsSame(one, other)
    local stamp = StampOf(one)
    return stamp ~= nil and stamp == StampOf(other)
end

-- Has the engine save something there, since it makes any folders that are missing. A script would need a command
-- window for that.
local function MakeFolder(path)
    local statics, class = StaticFindObject(ENGINE .. "GameplayStatics"), StaticFindObject(EMPTY_SAVE)
    if not Pieces.IsReal(class) then error("the game's kind of save wasn't found", 0) end
    if not statics:SaveGameToSlot(statics:CreateSaveGameObject(class), path .. "/Slot", 0) then
        error("couldn't make the folder " .. path, 0)
    end
end

function SaveFiles.NeedFolder(path)
    MakeFolder(path)
    os.remove(Full(path .. "/Slot.sav")) -- it was only for the folder
end

function SaveFiles.Copy(from, to)
    local files = {}
    for i, name in ipairs(FILES) do -- all of them first, so a broken save doesn't leave half a copy
        files[i] = SaveFiles.Read(from .. "/" .. name)
        if not files[i] then error(from .. " has no " .. name, 0) end
    end
    if not SaveFiles.Exists(to) then MakeFolder(to) end
    for i, name in ipairs(FILES) do
        local path = to .. "/" .. name
        SaveFiles.Write(path, files[i])
        if SaveFiles.Read(path) ~= files[i] then error(path .. " didn't come out the same", 0) end
    end
end

function SaveFiles.Empty(path)
    for _, name in ipairs(FILES) do os.remove(Full(path .. "/" .. name)) end
end

function SaveFiles.Where(path) return (Full(path):gsub("[^/]+/%.%./", "")) end

function SaveFiles.Rename(from, to) return os.rename(Full(from), Full(to)) == true end

return SaveFiles

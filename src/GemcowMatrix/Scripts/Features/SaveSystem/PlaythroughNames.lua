--[[
    Playthrough Names
    What you called each playthrough. Its files have their own name, which never changes and has to be one the game
    allows, so two playthroughs can be called the same. They're in one small file, beside the folders of our saves.
    One that isn't in there is just called what its files are.

    - PlaythroughNames.Shown(playthrough) is what to show for one, by the name of its files.
    - PlaythroughNames.Set(playthrough, name) calls it something else. Leave out the name to go back to what its files
      are called, such as when it's been deleted.
    - PlaythroughNames.NewFolder(name) is what to call the files of a new one: the name without anything that can't be
      in it, and a number if that's taken.
    - PlaythroughNames.MOST is how many characters a name can have.
]]

local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveNames = require("Features.SaveSystem.SaveNames")
local SaveNotes = require("Features.SaveSystem.SaveNotes")

local PlaythroughNames = { MOST = 48 }

local FOLDER = "../GemcowSaves"
local FILE = FOLDER .. "/names.lua"
local HEADER = "-- What you called your playthroughs. Gemcow Matrix writes this.\nreturn {\n"
local MOST_IN_FOLDER = 24 -- it's in every save's path twice, and Windows doesn't like long ones
local FALLBACK = "Playthrough" -- if nothing's left of a name
-- Names that Windows keeps for itself.
local NOT_ALLOWED = { CON = true, PRN = true, AUX = true, NUL = true }
for i = 0, 9 do NOT_ALLOWED["COM" .. i], NOT_ALLOWED["LPT" .. i] = true, true end

local names -- read once, since only this file changes them

local function All()
    names = names or SaveFiles.Safely(function() return SaveFiles.ReadTable(FILE) end) or {}
    return names
end

function PlaythroughNames.Shown(playthrough)
    local name = All()[playthrough]
    return type(name) == "string" and name or SaveNames.ToShown(playthrough)
end

local function Write()
    local folders, lines = {}, {}
    for folder in pairs(names) do folders[#folders + 1] = folder end
    table.sort(folders)
    for i, folder in ipairs(folders) do lines[i] = ("    [%q] = %q,\n"):format(folder, names[folder]) end
    local text = HEADER .. table.concat(lines) .. "}\n"
    if pcall(SaveFiles.Write, FILE, text) then return end
    SaveFiles.NeedFolder(FOLDER) -- there isn't one before the first save
    SaveFiles.Write(FILE, text)
end

function PlaythroughNames.Set(playthrough, name)
    local before = All()[playthrough]
    local now = name and name ~= SaveNames.ToShown(playthrough) and name or nil
    if now == before then return end
    names[playthrough] = now
    local worked, problem = pcall(SaveFiles.Safely, Write)
    if worked then return end
    names[playthrough] = before
    error(problem, 0)
end

-- What Windows, the game or our own endings would trip over.
local function Clean(name)
    local clean = SaveNames.ToSafe(SaveNames.ToFolder(name)):gsub("[^%w_%-\128-\255]", ""):gsub("_+", "_")
    local cut = utf8.offset(clean, MOST_IN_FOLDER + 1)
    if cut then clean = clean:sub(1, cut - 1) end
    if clean == "" then return FALLBACK end
    local isEnding = SaveNames.Split(clean) ~= clean
    return (isEnding or NOT_ALLOWED[clean:upper()]) and clean .. "_" or clean
end

-- Every playthrough the game or we have saves of. Windows thinks a and A are the same, so they're all in small letters.
local function Taken()
    local taken = {}
    for _, slot in ipairs(SaveFiles.List()) do taken[SaveNames.Split(slot):lower()] = true end
    for _, playthrough in ipairs(SaveNotes.Playthroughs()) do taken[playthrough.Name:lower()] = true end
    return taken
end

function PlaythroughNames.NewFolder(name)
    return SaveFiles.Safely(function()
        local clean, taken, number = Clean(name), Taken(), 1
        local folder = clean
        while taken[folder:lower()] do
            number = number + 1
            folder = clean .. "-" .. number
        end
        return folder
    end)
end

return PlaythroughNames

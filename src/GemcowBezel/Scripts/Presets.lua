--[[
    Presets
    A layer with everything inside it, saved to use again. Each one is its own file in the Presets folder,
    and list.lua in there has their names, oldest first.
]]

local Look = require("Look")
local Words = require("Framework.Words")

local Presets = {}

local FOLDER = Look.FOLDER .. "/Presets/"
local LIST_FILE = FOLDER .. "list.lua"
local LONGEST_NAME = 30

local function Exists(path)
    local file = io.open(path, "r")
    if file then file:close() end
    return file ~= nil
end

local function Names()
    if not Exists(LIST_FILE) then return {} end
    local names = dofile(LIST_FILE)
    if type(names) ~= "table" then error("Presets/list.lua isn't a list") end
    return names
end

local function Write(path, fill)
    local file, problem = io.open(path, "w")
    if not file then error(problem) end
    fill(file)
    file:close()
end

local function WriteNames(names)
    Write(LIST_FILE, function(file)
        file:write("-- The presets in this folder, oldest first.\nreturn {\n")
        for _, listed in ipairs(names) do file:write(("    %q,\n"):format(listed)) end
        file:write("}\n")
    end)
end

-- A file name from its words. Only plain letters and numbers, since Windows doesn't allow everything.
local function NewName(piece)
    local plain = Words.Plain(piece.Text):gsub("[^%w ]", ""):gsub("%s+", " "):sub(1, LONGEST_NAME)
    local name = "Preset " .. (plain:match("^ *(.-) *$"))
    name = name:match("^(.-) *$")
    local free, number = name, 1
    while Exists(FOLDER .. free .. ".lua") do
        number = number + 1
        free = name .. " (" .. number .. ")"
    end
    return free
end

-- Saves the picked layer, and everything inside it.
function Presets.Save()
    local names = Names()
    local group = Look.Group()
    local name = NewName(group[1])
    Write(FOLDER .. name .. ".lua", function(file)
        file:write("-- A Gemcow Bezel preset. The first piece is the outside one.\nreturn {\n")
        Look.Write(file, group)
        file:write("}\n")
    end)
    names[#names + 1] = name
    WriteNames(names)
end

-- Removes one for good. The list goes first, so it never has one that isn't there.
function Presets.Delete(name)
    local names = {}
    for _, listed in ipairs(Names()) do if listed ~= name then names[#names + 1] = listed end end
    WriteNames(names)
    local ok, problem = os.remove(FOLDER .. name .. ".lua")
    if not ok then error(problem) end
end

-- All of them, newest first, each with its Name and its Pieces. Ones that can't be read are left out and logged.
function Presets.All(log)
    local all, names = {}, Names()
    for i = #names, 1, -1 do
        local ok, saved = pcall(dofile, FOLDER .. tostring(names[i]) .. ".lua")
        if ok and type(saved) == "table" and type(saved.Pieces) == "table" and #saved.Pieces > 0 then
            all[#all + 1] = { Name = names[i], Pieces = Look.ReadPieces(saved.Pieces) }
        else
            log("The preset " .. tostring(names[i]) .. " couldn't be opened: " .. tostring(saved))
        end
    end
    return all
end

return Presets

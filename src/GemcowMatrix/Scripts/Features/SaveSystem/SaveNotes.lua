--[[
    Save Notes
    What our menus say about each save we keep, written down when it's made, so they don't have to open every save.
    Each playthrough's folder has one file with all of its notes, saves.lua.

    A note has the save's Kind (Main, Manual, Daily, Auto or Quick), its Folder, the Day and the Time of it in minutes,
    Funds and any other money (see RunInfo.MONEY), License (its level), Codex (how many you've found), Difficulty,
    IsLocked, Date (when it was saved, or 0) and Playtime in seconds. Some have IsTimeLost, for when you'd lost track of
    time (see RunInfo), and Started, which is when you started the playthrough. A Manual one has a Name if you gave it
    one (see ManualNames).

    There can also be one of the Kind Deleted. That's a save you deleted while the game's own copy had to stay, and its
    Mark is from SaveFiles.Mark.

    - SaveNotes.From(save) is one with what the game's own save object says. The rest is up to whoever asks.
    - SaveNotes.Read(playthrough) is its notes from oldest to newest, or nothing if it doesn't have any yet.
    - SaveNotes.Write(playthrough, notes) writes them all again. The ones before are kept in saves_before.lua, in case
      the game stops halfway.
    - SaveNotes.Playthroughs() is every playthrough that has some, last played first. Each has its Name, its Notes, and
      Main, which is the note of its newest save.
    - SaveNotes.FolderOf(playthrough) is where its saves are.
    - SaveNotes.Forget(playthrough) takes one off the list of them, for once its saves are gone.
    - SaveNotes.IsDeleted(notes, slot) is whether one of the game's saves is one you deleted here.
    Like SaveFiles, all but the first go inside SaveFiles.Safely.
]]

local RunInfo = require("Features.SaveCard.RunInfo")
local SaveFiles = require("Features.SaveSystem.SaveFiles")

local SaveNotes = {}

local ROOT = "../GemcowSaves/"
local ALL, NOTES, BEFORE = ROOT .. "playthroughs.lua", "saves.lua", "saves_before.lua"
local HEADER = "-- Gemcow Matrix keeps track of your saves here.\nreturn {\n"
local MINUTES = 1440 -- in a day

function SaveNotes.FolderOf(playthrough) return ROOT .. playthrough .. " - Playthrough/" end

function SaveNotes.From(save)
    local time = math.floor(save.CurrentTime)
    local note = { Day = time // MINUTES + 1, Time = time % MINUTES, License = save.SumReputationLevel,
        Codex = RunInfo.Codex(save), Difficulty = save.Difficulty, IsLocked = save.bDifficultyLocked }
    for key, amount in pairs(RunInfo.Funds(save)) do note[key] = amount end
    return note
end

function SaveNotes.Read(playthrough)
    local folder = SaveNotes.FolderOf(playthrough)
    return SaveFiles.ReadTable(folder .. NOTES) or SaveFiles.ReadTable(folder .. BEFORE)
end

function SaveNotes.IsDeleted(notes, slot)
    for _, note in ipairs(notes) do
        if note.Kind == "Deleted" and note.Mark == SaveFiles.Mark(slot) then return true end
    end
    return false
end

local function Names() return SaveFiles.ReadTable(ALL) or {} end

function SaveNotes.Playthroughs()
    local all = {}
    for _, name in ipairs(Names()) do
        local notes = SaveNotes.Read(name) or {}
        for _, note in ipairs(notes) do
            if note.Kind == "Main" then all[#all + 1] = { Name = name, Notes = notes, Main = note } end
        end
    end
    table.sort(all, function(a, b)
        if a.Main.Date ~= b.Main.Date then return a.Main.Date > b.Main.Date end
        return a.Name < b.Name
    end)
    return all
end

-- One note on a line, always in the same order.
local function AsLine(note)
    local keys, words = {}, {}
    for key in pairs(note) do keys[#keys + 1] = key end
    table.sort(keys)
    for i, key in ipairs(keys) do
        local value = note[key]
        words[i] = key .. " = " .. (type(value) == "string" and ("%q"):format(value) or tostring(value))
    end
    return "    { " .. table.concat(words, ", ") .. " },\n"
end

local function WriteNames(names)
    local lines = {}
    for i, name in ipairs(names) do lines[i] = ("    %q,\n"):format(name) end
    SaveFiles.Write(ALL, HEADER .. table.concat(lines) .. "}\n")
end

local function AddPlaythrough(playthrough)
    local names = Names()
    for _, name in ipairs(names) do
        if name == playthrough then return end
    end
    names[#names + 1] = playthrough
    WriteNames(names)
end

function SaveNotes.Forget(playthrough)
    local names = Names()
    for i = #names, 1, -1 do
        if names[i] == playthrough then table.remove(names, i) end
    end
    WriteNames(names)
end

function SaveNotes.Write(playthrough, notes)
    local folder, lines = SaveNotes.FolderOf(playthrough), {}
    for i, note in ipairs(notes) do lines[i] = AsLine(note) end
    local before = SaveFiles.Read(folder .. NOTES)
    if before then SaveFiles.Write(folder .. BEFORE, before) end
    SaveFiles.Write(folder .. NOTES, HEADER .. table.concat(lines) .. "}\n")
    AddPlaythrough(playthrough)
end

return SaveNotes

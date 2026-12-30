--[[
    Save Deleter
    Deletes one of the saves we keep, and the game's own copy of it. Backups are never touched.

    SaveDeleter.Delete(playthrough, note, log) deletes one. Note is from SaveNotes. If it can't, it puts everything back
    and stops with an error. Main can't be deleted, since it's always your newest save.

    A script can't delete a folder, so ours is moved in with the game's saves, and then the game deletes it like any of
    its own. The game's copy stays if it's what Main is too, or you'd lose your newest save in the game's own list. Then
    a note remembers it, and also if the game won't delete its copy, so it isn't kept again as if it were new.
]]

local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveNames = require("Features.SaveSystem.SaveNames")
local SaveNotes = require("Features.SaveSystem.SaveNotes")

local SaveDeleter = {}

local GAME, SAFETY = "/Script/GCMC.Default__GCMCFunctionLibrary", "/Script/GCMC.Default__GCMCSaveSafetySubsystem"
local MOVED = "GemcowDelete-" -- what ours is called for that moment

local function World() return FindFirstOf("PlayerController") end

-- What the game does after you say yes on its own Load Game. It goes by the place on the list it made last, from 0.
local function DeleteFromGame(name)
    local library = StaticFindObject(GAME)
    for i, slot in ipairs(SaveFiles.Names(library:GetAndCacheSaveWindowSlots(World()))) do
        if slot == name then
            library:DeleteSaveWindowSlotByCachedIndex(World(), i - 1, {})
            break
        end
    end
    if SaveFiles.Exists(name) then error("the game didn't delete " .. name, 0) end
end

local function FreeName()
    local number = 1
    while SaveFiles.Exists(MOVED .. number) do number = number + 1 end
    return MOVED .. number
end

-- The game's saves that are the same as this one, and whether Main is too.
local function SameAs(playthrough, path)
    local same, isMain = {}, false
    for _, note in ipairs(SaveNotes.Read(playthrough)) do
        if note.Kind == "Main" then isMain = SaveFiles.IsSame(SaveNotes.FolderOf(playthrough) .. note.Folder, path) end
    end
    for _, slot in ipairs(SaveFiles.List()) do
        if SaveNames.Split(slot) == playthrough and SaveFiles.IsSame(slot, path) then same[#same + 1] = slot end
    end
    return same, isMain
end

-- The notes without the one that's going. The last thing on them can be what to remember (see SaveNotes).
local function Without(notes, folder, mark)
    local left = {}
    for _, note in ipairs(notes) do
        if note.Folder ~= folder and not (mark and note.Kind == "Deleted") then left[#left + 1] = note end
    end
    if mark then left[#left + 1] = { Kind = "Deleted", Folder = "", Mark = mark } end
    return left
end

function SaveDeleter.Delete(playthrough, note, log)
    if note.Kind == "Main" then error("Main can't be deleted", 0) end
    if not StaticFindObject(SAFETY):CanChangeWorld(World()) then error("the game is still saving or loading", 0) end
    SaveFiles.Safely(function()
        local path, notes = SaveNotes.FolderOf(playthrough) .. note.Folder, SaveNotes.Read(playthrough)
        local same, isMain = SameAs(playthrough, path)
        -- Only for the one with the playthrough's own name, since that's what SaveKeeper keeps before loading another.
        local mark, moved = SaveFiles.IsSame(playthrough, path) and SaveFiles.Mark(path) or nil, FreeName()
        if not SaveFiles.Rename(path, moved) then error("couldn't move " .. note.Folder, 0) end
        local worked, problem = pcall(function()
            SaveNotes.Write(playthrough, Without(notes, note.Folder, mark))
            DeleteFromGame(moved)
        end)
        if not worked then
            SaveFiles.Rename(moved, path)
            SaveNotes.Write(playthrough, notes)
            error(problem, 0)
        end
        if isMain then return end
        for _, slot in ipairs(same) do
            local isGone, reason = pcall(DeleteFromGame, slot)
            log(isGone and "Deleted the game's own copy, " .. slot .. "." or reason .. ", so its copy stays.")
        end
    end)
end

return SaveDeleter

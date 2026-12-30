--[[
    Save Loader
    Loads one of the saves we keep. It's copied over the game's own save of that playthrough, and then the game loads
    that one like it always does. So playing on never writes over the one you picked.

    - SaveLoader.Load(playthrough, note) loads one. Note is from SaveNotes.
    - SaveLoader.LoadLatest() loads the newest save there is. Gives back false if we don't have any.
    - SaveLoader.IsBusy() is whether the game is still saving or loading, so nothing can be loaded yet.
    - SaveLoader.IsLoading() is whether it's in the middle of that, since the game's Load Game window opens for it.

    Nothing is written over until there's a copy of it. If anything goes wrong it stops with an error, and nothing
    loads.
]]

local Pieces = require("Framework.Pieces")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveNotes = require("Features.SaveSystem.SaveNotes")

local SaveLoader = {}

local STARTER = "BP_MenuSubsystem_C" -- the part of the game that loads saves
local SAFETY = "/Script/GCMC.Default__GCMCSaveSafetySubsystem"

local isLoading = false

local function Starter()
    local starter = FindFirstOf(STARTER)
    if not Pieces.IsReal(starter) then error("the part of the game that loads saves wasn't found", 0) end
    return starter
end

function SaveLoader.IsBusy()
    local starter = Starter()
    return starter.TransitionRequested or not StaticFindObject(SAFETY):CanChangeWorld(starter)
end

-- Where a save is on the game's list, which counts from 0.
local function PlaceOf(starter, name)
    for i, slot in ipairs(SaveFiles.Names(starter.DisplayedSaveSlots)) do
        if slot == name then return i - 1 end
    end
    error(name .. " isn't on the game's list of saves", 0)
end

-- The game only loads what's on its Load Game window, and checks that nothing changed since that opened. So this opens
-- a new one, where you can't see it, and picks the save on that. While one is showing it would only close instead.
local function Enter(starter, name)
    local old = starter.WBP_SaveWindow
    if Pieces.IsReal(old) and old:IsInViewport() then
        old:SetVisibility(Pieces.HIDDEN)
        old:Esc_Handle()
    end
    starter:ButtonClicked_LoadSave()
    local window = starter.WBP_SaveWindow
    if not (Pieces.IsReal(window) and window:IsInViewport()) then error("the game didn't list its saves", 0) end
    window:SetRenderOpacity(0.0)
    local worked, problem = pcall(function() starter:EnterSave(PlaceOf(starter, name)) end)
    if worked and starter.TransitionRequested then return end
    window:Esc_Handle()
    error(worked and "the game didn't start loading it" or problem, 0)
end

function SaveLoader.IsLoading() return isLoading end

function SaveLoader.Load(playthrough, note)
    local starter = Starter()
    if SaveLoader.IsBusy() then error("the game is still saving or loading", 0) end
    SaveFiles.Safely(function()
        local from = SaveNotes.FolderOf(playthrough) .. note.Folder
        if SaveFiles.IsSame(from, playthrough) then return end -- it's there already
        SaveKeeper.KeepBeforeLoading(playthrough)
        SaveFiles.Copy(from, playthrough)
    end)
    SaveKeeper.Resume(playthrough, note.Playtime)
    isLoading = true
    local worked, problem = pcall(Enter, starter, playthrough)
    isLoading = false
    if not worked then error(problem, 0) end
end

function SaveLoader.LoadLatest()
    local latest = SaveFiles.Safely(function()
        SaveKeeper.CatchUp()
        return SaveNotes.Playthroughs()[1]
    end)
    if not latest then return false end
    SaveLoader.Load(latest.Name, latest.Main)
    return true
end

return SaveLoader

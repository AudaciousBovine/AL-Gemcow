--[[
    Quick Save
    A key that saves without asking for a name. It's the same save as the game's own Save Game, and the game still
    decides when you can. SaveKeeper keeps it as a Quick one, and only the newest few of those stay.

    A notification says that it's saved, that you can't right now, or that it didn't work.

    - QuickSave.IsAllowed() is whether the game lets you save right now, and QuickSave.IsBusy() is whether it's already
      saving or loading. QuickSave.WHERE is where its key works. QuickLoad uses all three.

    Shares the on/off switch of the Gemcow Save System.
]]

local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local GameNotice = require("Framework.GameNotice")
local Pieces = require("Framework.Pieces")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local Text = require("Framework.Localization").Text

local QuickSave = {}

local SAVER = "BP_SaveSubsystem_C" -- the part of the game that saves
local FRAMES_TO_WAIT = 600 -- a save takes about 0.2 seconds, so after this many it isn't coming

-- Anywhere you're playing, so it can also say when you can't.
QuickSave.WHERE = {
    "World", "Reception", "Delivery Hatch", "Workbench", "Faceting Table", "Toolbench", "Jewelry Station",
    "Ore Crusher", "Ore Box", "Display Cabinet", "Bed", "Stele", "Dialogue", "Any Menu",
}

local attempt
local waiting -- the one that's being saved

local function Tell(tag)
    attempt("Showing a notification", function() GameNotice.Show(tag, Text(tag)) end)
end

local function Stop(tag)
    waiting = nil
    SaveKeeper.KeepAsQuick(nil)
    Tell(tag)
end

local function Saver()
    local saver = FindFirstOf(SAVER)
    if not Pieces.IsReal(saver) then error("the part of the game that saves wasn't found", 0) end
    return saver
end

function QuickSave.IsBusy()
    local saver = Saver()
    return waiting ~= nil or saver.InSaving or saver.InLoading
end

function QuickSave.IsAllowed()
    local saver = Saver()
    return SaveKeeper.IsReady() and saver.CanSave and not saver.ForbidSave
end

local function Save()
    if QuickSave.IsBusy() then return end
    if not QuickSave.IsAllowed() then return Tell("QuickSave.Cant") end
    local mine = {}
    waiting = mine
    SaveKeeper.KeepAsQuick(function() Stop("QuickSave.Saved") end)
    if not attempt("Quick saving", function() Saver():SaveGame(true) end) then return Stop("QuickSave.Failed") end
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        if waiting == mine then Stop("QuickSave.Failed") end
    end)
end

function QuickSave.Start(context)
    attempt = context.Attempt
    Actions.Add({
        What = "Quick saving", Row = "QuickSave", Setting = "QuickSaveKey", Default = "F5", AnyHeld = true,
        In = QuickSave.WHERE, Context = context, Run = Save,
    })
    ExtraKeyRows.Add({
        Name = "QuickSave", Words = "Mod.QuickSave", Info = "Mod.QuickSave.Info",
        Setting = "Features.SaveSystem.QuickSaveKey", Context = context,
    })
end

return QuickSave

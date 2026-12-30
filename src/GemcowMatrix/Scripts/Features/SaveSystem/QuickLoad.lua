--[[
    Quick Load
    A key that loads the newest quick save of the playthrough you're in, right away and without asking. It never loads
    any other kind of save.

    It's blocked wherever you can't save. A notification says so, or that there's no quick save, or that it didn't work.

    Shares the on/off switch of the Gemcow Save System.
]]

local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local GameNotice = require("Framework.GameNotice")
local QuickSave = require("Features.SaveSystem.QuickSave")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveLoader = require("Features.SaveSystem.SaveLoader")
local SaveNotes = require("Features.SaveSystem.SaveNotes")
local Text = require("Framework.Localization").Text

local QuickLoad = {}

local attempt

local function Tell(tag)
    attempt("Showing a notification", function() GameNotice.Show(tag, Text(tag)) end)
end

local function Newest(playthrough)
    local notes = SaveFiles.Safely(function() return SaveNotes.Read(playthrough) end) or {}
    for i = #notes, 1, -1 do
        if notes[i].Kind == "Quick" then return notes[i] end
    end
    return nil
end

local function Load()
    if QuickSave.IsBusy() or SaveLoader.IsBusy() then return end
    if not QuickSave.IsAllowed() then return Tell("QuickLoad.Cant") end
    local playthrough = SaveKeeper.Playing()
    local note = Newest(playthrough)
    if not note then return Tell("QuickLoad.None") end
    if not attempt("Quick loading", function() SaveLoader.Load(playthrough, note) end) then Tell("QuickLoad.Failed") end
end

function QuickLoad.Start(context)
    attempt = context.Attempt
    Actions.Add({
        What = "Quick loading", Row = "QuickLoad", Setting = "QuickLoadKey", Default = "F9", AnyHeld = true,
        In = QuickSave.WHERE, Context = context, Run = Load,
    })
    ExtraKeyRows.Add({
        Name = "QuickLoad", Words = "Mod.QuickLoad", Info = "Mod.QuickLoad.Info",
        Setting = "Features.SaveSystem.QuickLoadKey", Context = context,
    })
end

return QuickLoad

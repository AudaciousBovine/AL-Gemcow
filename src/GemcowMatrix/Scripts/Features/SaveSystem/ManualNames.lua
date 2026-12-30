--[[
    Manual Names
    What the saves you make yourself are called. A name is only for our menus. The save's folder keeps its own, so you
    can type anything. One you never named is called what its folder is, such as Day 72 Morning.

    - ManualNames.Of(playthrough, note) is what to show for one. Note is from SaveNotes.
    - ManualNames.Default() is the name for a save made right now, from the day and time.
    - ManualNames.Find(playthrough, notes, name) is the note of the one with that name, or nothing.
    - ManualNames.Free(playthrough, notes, name) is that name, with a number if there's one already.
    - ManualNames.Set(playthrough, note, name) gives one a new name. If that doesn't work, it keeps the one it had.
    - ManualNames.Period(time) is what a time of day is called, from minutes.
    - ManualNames.MOST is how many characters a name can have.
]]

local PlaythroughNames = require("Features.SaveSystem.PlaythroughNames")
local RunInfo = require("Features.SaveCard.RunInfo")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveLook = require("Features.SaveCard.SaveLook")
local SaveNotes = require("Features.SaveSystem.SaveNotes")
local Text = require("Framework.Localization").Text

local ManualNames = { MOST = PlaythroughNames.MOST }

-- By the game's numbers for them. Its own name for the first is only "Day", so ours is split at noon.
local PERIODS, NOON = { [0] = "Morning", "Evening", "Night", "EarlyMorning" }, 720

function ManualNames.Period(time)
    local worked, words = pcall(function()
        local period = PERIODS[FindFirstOf("BP_TimeSubsystem_C"):GetCurrentDayPeriod(time)]
        return Text("Saves." .. (period == PERIODS[0] and time >= NOON and "Afternoon" or period))
    end)
    return worked and words or ("%02d.%02d"):format(time // 60, time % 60)
end

function ManualNames.Of(playthrough, note)
    if note.Name then return note.Name end
    if note.IsTimeLost then
        return Text("Saves.DayAt", { day = note.Day, time = SaveLook.Time(note.Time, note.IsTimeLost) })
    end
    return note.Folder:sub(#playthrough + #" - " + 1)
end

function ManualNames.Default()
    local day, time = RunInfo.Now()
    if RunInfo.IsTimeLost() then return Text("Saves.OnDay", { day = day }) end -- it would give the time away
    return Text("Saves.OnDayIn", { day = day, period = ManualNames.Period(time) })
end

function ManualNames.Find(playthrough, notes, name)
    for i = #notes, 1, -1 do
        if notes[i].Kind == "Manual" and ManualNames.Of(playthrough, notes[i]) == name then return notes[i] end
    end
    return nil
end

function ManualNames.Free(playthrough, notes, name)
    local free, number = name, 1
    while ManualNames.Find(playthrough, notes, free) do
        number = number + 1
        free = name .. " " .. number
    end
    return free
end

-- Reads the notes again first, in case there's a newer save than when the menu opened.
function ManualNames.Set(playthrough, note, name)
    SaveFiles.Safely(function()
        local notes = SaveNotes.Read(playthrough) or {}
        for _, its in ipairs(notes) do
            if its.Folder == note.Folder then
                its.Name = name
                return SaveNotes.Write(playthrough, notes)
            end
        end
        error("there's no note for " .. note.Folder, 0)
    end)
    note.Name = name
end

return ManualNames

--[[
    Save Look
    What a SaveCard or a PlaythroughCard shows for one of the saves we keep.

    - SaveLook.Of(owner, name, note, log) is for SaveCard's Draw. Name is the playthrough's, and note is from SaveNotes.
      Owner is any window, to load our own icons for. Its rows are for IconRow. One that can't be read is left out, and
      the log says why.
    - SaveLook.Day(owner, day, time, isLost) and SaveLook.Playtime(seconds) are only those rows.
    - SaveLook.Time(time, isLost) is the time of day as words, from minutes, or question marks if
      you'd lost track of it.
]]

local DifficultyData = require("Features.Difficulty.DifficultyData")
local Icons = require("Framework.Icons")
local Picture = require("Framework.Picture")
local RunInfo = require("Features.SaveCard.RunInfo")
local SaveNames = require("Features.SaveSystem.SaveNames")
local Text = require("Framework.Localization").Text

local SaveLook = {}

local DAY_ICON, DAY_FALLBACK, TIME_ICON = "Icons/UI_Icon_DayDawn", "Sun", "Talent_Deadline"
local LAST_ICON, PLAYTIME_ICON, STARTED_ICON = "TutorialHistory", "SandTime", "QuillAndInk"
local HOUR, MINUTE = 3600, 60 -- in seconds

function SaveLook.Time(time, isLost)
    return isLost and Text("Saves.TimeLost") or ("%02d:%02d"):format(time // 60, time % 60)
end

function SaveLook.Day(owner, day, time, isLost)
    return { Icon = Picture.Load(owner, DAY_ICON) or Icons.Path(DAY_FALLBACK), Value = tostring(day),
        More = { { Icon = Icons.Path(TIME_ICON), Value = SaveLook.Time(time, isLost) } } }
end

function SaveLook.Playtime(seconds)
    return { Icon = Icons.Path(PLAYTIME_ICON), Value = Text("Saves.Playtime.Value",
        { hours = seconds // HOUR, minutes = seconds % HOUR // MINUTE }) }
end

function SaveLook.Of(owner, name, note, log)
    local rows = RunInfo.Rows(owner, log, note)
    table.insert(rows, 1, SaveLook.Day(owner, note.Day, note.Time, note.IsTimeLost))
    if note.Date > 0 then
        rows[#rows + 1] = { Icon = Icons.Path(LAST_ICON), Value = os.date("%Y-%m-%d %H:%M", note.Date) }
    end
    -- It's only counted since the save system was turned on.
    if note.Playtime >= MINUTE then rows[#rows + 1] = SaveLook.Playtime(note.Playtime) end
    if note.Started then
        rows[#rows + 1] = { Icon = Icons.Path(STARTED_ICON), Value = os.date("%Y-%m-%d", note.Started) }
    end
    return { Name = SaveNames.ToShown(name), Rows = rows, IsLocked = note.IsLocked,
        Picture = DifficultyData.Picture(DifficultyData.InfoFor(note.Difficulty)) }
end

return SaveLook

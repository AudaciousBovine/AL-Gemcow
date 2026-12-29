--[[
    Save Look
    What a SaveCard or a PlaythroughCard shows for one of the saves we keep.

    - SaveLook.Of(owner, name, note, log) is for SaveCard's Draw. Name is the playthrough's, and note is from SaveNotes.
      Owner is any window, to load our own icons for. Its rows are for IconRow. One that can't be read is left out, and
      the log says why. It has the same ones as Spots too, for PlaythroughCard, where each has its own place.
    - SaveLook.Day(owner, day, time, isLost) and SaveLook.Playtime(seconds) are only those rows.
    - SaveLook.Time(time, isLost) is the time of day as words, from minutes, or question marks if
      you'd lost track of it.
]]

local DifficultyData = require("Features.Difficulty.DifficultyData")
local Icons = require("Framework.Icons")
local Picture = require("Framework.Picture")
local PlaythroughNames = require("Features.SaveSystem.PlaythroughNames")
local RunInfo = require("Features.SaveCard.RunInfo")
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

-- A dash if we don't know when.
local function When(icon, format, date)
    return { Icon = Icons.Path(icon), Value = date and os.date(format, date) or Text("Saves.Unknown") }
end

-- Three lines of three. A spot is false if there's nothing for it.
local function Spots(day, run, playtime, last, started)
    local funds = run.Funds
    local money = funds and funds.More or {} -- there's only room for two kinds
    return {
        { day, funds and { Icon = funds.Icon, Value = Text("Saves.Funds") } or false, playtime },
        { run.License or false, money[1] or false, last },
        { run.Codex or false, money[2] or false, started },
    }
end

function SaveLook.Of(owner, name, note, log)
    local run, rows = RunInfo.Named(owner, log, note), {}
    local function Add(row) rows[#rows + 1] = row end
    local date = note.Date > 0 and note.Date or nil
    local day, playtime = SaveLook.Day(owner, note.Day, note.Time, note.IsTimeLost), SaveLook.Playtime(note.Playtime)
    local last, started = When(LAST_ICON, "%Y-%m-%d %H:%M", date), When(STARTED_ICON, "%Y-%m-%d", note.Started)
    Add(day)
    Add(run.Funds)
    Add(run.License)
    Add(run.Codex)
    if date then Add(last) end
    -- It's only counted since the save system was turned on.
    if note.Playtime >= MINUTE then Add(playtime) end
    if note.Started then Add(started) end
    return { Name = PlaythroughNames.Shown(name), Rows = rows, Spots = Spots(day, run, playtime, last, started),
        IsLocked = note.IsLocked,
        Picture = DifficultyData.Picture(DifficultyData.InfoFor(note.Difficulty)) }
end

return SaveLook

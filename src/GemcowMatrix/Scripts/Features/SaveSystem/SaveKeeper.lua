--[[
    Save Keeper
    Keeps our own copy of every save the game makes. The game writes over its own, so this is what you can go back to.
    Each playthrough has a folder in GemcowSaves, beside the game's SaveGames folder, with these in it:

    - "Name - [Main]" is always the newest save, whatever kind it was.
    - "Name - Day 72 Morning" is one from pressing Save Game.
    - "Name - [Daily] Day 72" is from sleeping. Playing the same day again replaces it.
    - "Name - [Auto] Day 72 2027-12-27 1" is an automatic one. Only the newest few are kept, and the number climbs.

    Saves from before this was turned on are copied in too, the first time.
]]

local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local SaveBackup = require("Features.SaveSystem.SaveBackup")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveNames = require("Features.SaveSystem.SaveNames")
local SaveNotes = require("Features.SaveSystem.SaveNotes")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local SaveKeeper = {}

local SAVES = "/Game/AGCMC/SaveSystem/BP_SaveSubsystem.BP_SaveSubsystem_C"
local CUSTOM = "/Game/AGCMC/SaveSystem/BP_GCMCCustomSave.BP_GCMCCustomSave_C"
local EMS = "/Script/EasyMultiSave.Default__EMSFunctionLibrary"
local MATHS = "/Script/Engine.Default__KismetMathLibrary"
local WORKED = "Succeeded_" -- the start of its name, since the rest can change with an update
local MOST = { Auto = 3 } -- how many to keep of a kind. The rest have no limit
-- By the game's numbers for them. Its own name for the first is only "Day", so ours is split at noon.
local PERIODS, NOON = { [0] = "Morning", "Evening", "Night", "EarlyMorning" }, 720
local MOST_FRAMES = 300 -- to wait for the game to finish

local attempt, log, isActive
local session -- the playthrough you're in, when you started, and how long you'd played it before that

local function World() return FindFirstOf("PlayerController") end

-- The game's own save object. Leave the name out for the one you're playing.
local function Open(slot)
    local save = StaticFindObject(EMS):GetCustomSave(World(), Pieces.Class(CUSTOM), slot or "", "")
    if not Pieces.IsReal(save) then error("the save " .. (slot or "you're playing") .. " couldn't be opened", 0) end
    return save
end

local function Loaded() return SaveNames.Split(FindFirstOf("EMSObject").CurrentSaveGameName:ToString()) end

-- When one of the game's saves was made. It notes the time on your clock, so that has to be turned into a real one.
local function DateOf(slot)
    local worked, date = pcall(function()
        local info = StaticFindObject(EMS):GetNamedSlotInfo(World(), slot)
        local parts = os.date("!*t", StaticFindObject(MATHS):ToUnixTimestamp(info.SlotInfo.Timestamp))
        parts.isdst = nil -- so your computer works out if that was summer time
        return os.time(parts)
    end)
    if worked and date > 0 then return date end
    log("The date of " .. slot .. " couldn't be read: " .. tostring(date))
    return 0
end

local function PeriodOf(time)
    local worked, words = pcall(function()
        local period = PERIODS[FindFirstOf("BP_TimeSubsystem_C"):GetCurrentDayPeriod(time)]
        return Text("Saves." .. (period == PERIODS[0] and time >= NOON and "Afternoon" or period))
    end)
    return worked and words or ("%02d.%02d"):format(time // 60, time % 60)
end

local function FindNote(notes, folder)
    for i, note in ipairs(notes) do
        if note.Folder == folder then return i end
    end
    return nil
end

-- One past the highest number there is, for ones that start the same.
local function NextNumber(notes, start)
    local highest = 0
    for _, note in ipairs(notes) do
        if note.Folder:sub(1, #start) == start then
            local rest = note.Folder:sub(#start + 1)
            highest = math.max(highest, rest == "" and 1 or tonumber(rest) or 0)
        end
    end
    return highest + 1
end

local function FolderFor(playthrough, notes, note)
    local start, day = playthrough .. " - ", "Day " .. note.Day
    if note.Kind == "Daily" then return start .. "[Daily] " .. day end
    if note.Kind == "Manual" then
        local name = start .. SaveNames.ToSafe(day .. " " .. PeriodOf(note.Time))
        local number = NextNumber(notes, name)
        return number == 1 and name or name .. " " .. number
    end
    local name = ("%s[%s] %s %s "):format(start, note.Kind, day, os.date("%Y-%m-%d", note.Date))
    return name .. NextNumber(notes, name)
end

-- At the limit, the oldest one's folder is used again, since a script can't delete it.
local function MakeRoom(root, notes, note)
    local oldest, count = nil, 0
    for i, other in ipairs(notes) do
        if other.Kind == note.Kind then oldest, count = oldest or i, count + 1 end
    end
    if count < (MOST[note.Kind] or math.huge) then return end
    if SaveFiles.Rename(root .. notes[oldest].Folder, root .. note.Folder) then
        table.remove(notes, oldest)
    else
        log("The save " .. notes[oldest].Folder .. " couldn't be replaced, so it stays.")
    end
end

local function Put(notes, note)
    local old = FindNote(notes, note.Folder)
    if old then table.remove(notes, old) end
    notes[#notes + 1] = note
end

-- Copies one of the game's saves into ours. Changes the notes, but doesn't write them.
local function Keep(playthrough, slot, notes, note, isNewest)
    local root = SaveNotes.FolderOf(playthrough)
    note.Folder = FolderFor(playthrough, notes, note)
    MakeRoom(root, notes, note)
    SaveFiles.Copy(slot, root .. note.Folder)
    Put(notes, note)
    if not isNewest then return end
    local main = { Kind = "Main", Folder = playthrough .. " - [Main]" }
    for key, value in pairs(note) do main[key] = main[key] or value end
    SaveFiles.Copy(slot, root .. main.Folder)
    Put(notes, main)
end

-- The saves of a playthrough we don't have any of yet.
local function BringIn(playthrough, slots)
    local notes, count = {}, 0
    for i = #slots, 1, -1 do -- from the oldest
        local worked, problem = pcall(function()
            local _, kind = SaveNames.Split(slots[i])
            local note = SaveNotes.From(Open(slots[i]))
            note.Kind, note.Date, note.Playtime = kind, DateOf(slots[i]), 0
            Keep(playthrough, slots[i], notes, note, i == 1)
            count = count + 1
        end)
        if not worked then log(slots[i] .. " couldn't be copied: " .. tostring(problem)) end
    end
    if count == 0 then return end
    SaveNotes.Write(playthrough, notes)
    log(("Copied %d saves of %s."):format(count, playthrough))
end

local function BringInAll()
    local order, slots = {}, {}
    for _, slot in ipairs(SaveFiles.List()) do
        local playthrough = SaveNames.Split(slot)
        if not slots[playthrough] then order[#order + 1], slots[playthrough] = playthrough, {} end
        table.insert(slots[playthrough], slot)
    end
    for _, playthrough in ipairs(order) do
        if not SaveNotes.Read(playthrough) then BringIn(playthrough, slots[playthrough]) end
    end
end

local function KeepNewest()
    local started, slot = os.clock(), SaveFiles.List()[1] -- the one it just made
    local playthrough, kind = SaveNames.Split(slot)
    if playthrough ~= Loaded() then error("the newest save is " .. slot .. ", from another playthrough", 0) end
    local notes = SaveNotes.Read(playthrough)
    if not notes then return BringInAll() end
    local note = SaveNotes.From(Open())
    note.Kind, note.Date = kind, os.time()
    note.Playtime = session and session.Before + os.time() - session.At or 0
    Keep(playthrough, slot, notes, note, true)
    SaveNotes.Write(playthrough, notes)
    log(("Kept %s in %.0f ms."):format(note.Folder, (os.clock() - started) * 1000))
end

local function CanRun() return isActive() and SaveBackup.IsDone() end

-- The game says a save worked a moment before it's all done.
local function WhenDone(frames)
    ExecuteInGameThreadAfterFrames(1, function()
        local saves = FindFirstOf("BP_SaveSubsystem_C")
        if not Pieces.IsReal(saves) then return end
        if saves.InSaving and frames < MOST_FRAMES then return WhenDone(frames + 1) end
        if not CanRun() then return end
        attempt("Keeping a copy of your save", function() SaveFiles.Safely(KeepNewest) end)
    end)
end

local function OnWorked(_, request)
    if request:get():HasStarted() then WhenDone(1) end -- the game checks this too
end

local function StartSession()
    if not CanRun() then return end
    attempt("Reading how long you've played", function() SaveFiles.Safely(function()
        local playthrough, before = Loaded(), 0
        for _, note in ipairs(SaveNotes.Read(playthrough) or {}) do
            if note.Kind == "Main" then before = note.Playtime end
        end
        session = { At = os.time(), Before = before }
    end) end)
end

function SaveKeeper.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active
    local wasInMenu = false
    State.Follow(function()
        local isInMenu = State.Place() == "Main Menu"
        if isInMenu then session = nil end
        if isInMenu and not wasInMenu and CanRun() then
            attempt("Copying the saves you already have", function() SaveFiles.Safely(BringInAll) end)
        end
        wasInMenu = isInMenu
    end)
    ExecuteInGameThread(function()
        attempt("Following when the game saves", function()
            Pieces.Class(SAVES) -- so it's loaded, since it can't be followed until then
            Follow(SAVES, "LoadGame", StartSession, attempt)
            Follow(SAVES, WORKED, OnWorked, attempt)
        end)
    end)
end

return SaveKeeper

--[[
    Save Keeper
    Keeps our own copy of every save the game makes. The game writes over its own, so this is what you can go back to.
    Each playthrough has a folder in GemcowSaves, beside the game's SaveGames folder, with these in it:

    - "Name - [Main]" is always the newest save, whatever kind it was.
    - "Name - Day 72 Morning" is one from pressing Save Game. What you call it is only in its note.
    - "Name - [Daily] Day 72" is from sleeping. Playing the same day again replaces it.
    - "Name - [Auto] Day 72 2027-12-27 1" is an automatic one, and [Quick] is a quick save. The number climbs.

    The settings say how many Daily, Auto and Quick ones to keep. At the limit, a new one takes the oldest one's place.
    Any over the limit from before stay until you delete them, so changing a setting never costs you a save.

    Saves from while this was off are copied in too.

    - SaveKeeper.IsReady() is whether it's on, and has backed everything up first.
    - SaveKeeper.NameNext(name, folder) is what to call the next one you make yourself. Folder is the save it replaces,
      if you said yes to that. Without one it never replaces anything, and a name that's taken gets a number.
    - SaveKeeper.KeepAsQuick(onKept) makes the next one you make yourself a quick save, and runs onKept once we have it.
      Nil is for if it isn't coming after all.
    - SaveKeeper.CatchUp() copies in any of the game's saves that we don't have yet.
    - SaveKeeper.KeepBeforeLoading(playthrough) is for right before something else gets copied over the game's own save.
      It keeps a copy of that one, unless we have it already.
    - SaveKeeper.Resume(playthrough, playtime) is for when an older save is about to be loaded, so your playtime goes on
      from what it was then.
    - SaveKeeper.Playing() is the name of the playthrough you're in.
    - SaveKeeper.Playtime() is how long you've played this playthrough, in seconds, or nothing if it isn't counting.
    CatchUp and KeepBeforeLoading go inside SaveFiles.Safely.
]]

local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local ManualNames = require("Features.SaveSystem.ManualNames")
local Pieces = require("Framework.Pieces")
local RunInfo = require("Features.SaveCard.RunInfo")
local SaveBackup = require("Features.SaveSystem.SaveBackup")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveNames = require("Features.SaveSystem.SaveNames")
local SaveNotes = require("Features.SaveSystem.SaveNotes")
local State = require("Framework.State.State")

local SaveKeeper = {}

local SAVES = "/Game/AGCMC/SaveSystem/BP_SaveSubsystem.BP_SaveSubsystem_C"
local CUSTOM = "/Game/AGCMC/SaveSystem/BP_GCMCCustomSave.BP_GCMCCustomSave_C"
local EMS = "/Script/EasyMultiSave.Default__EMSFunctionLibrary"
local MATHS = "/Script/Engine.Default__KismetMathLibrary"
local WORKED = "Succeeded_" -- the start of its name, since the rest can change with an update
local MOST = { Quick = "3", Auto = "3", Daily = "All" } -- how many to keep of a kind, for an older config.lua
local MOST_FRAMES = 300 -- to wait for the game to finish
local MAIN = " - [Main]"

local attempt, log, isActive
local session -- when you started playing, and how long you'd played this playthrough before that
local resumed -- the playthrough of an older save that was loaded, and its playtime then, until you save
local naming -- the name for the next one you make yourself, and the folder of the one it replaces
local onQuick -- what to run once the quick save you asked for is kept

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
        local name = start .. SaveNames.ToSafe(day .. " " .. ManualNames.Period(note.Time))
        local number = NextNumber(notes, name)
        return number == 1 and name or name .. " " .. number
    end
    local name = ("%s[%s] %s %s "):format(start, note.Kind, day, os.date("%Y-%m-%d", note.Date))
    return name .. NextNumber(notes, name)
end

-- Anything that isn't a number is no limit, so a mistake in config.lua never costs you a save.
local function MostOf(kind)
    if not MOST[kind] then return math.huge end
    local settings = isActive() or {}
    return math.max(1, tonumber(settings["Keep" .. kind] or MOST[kind]) or math.huge)
end

-- At the limit, the oldest one's folder is used again, since a script can't delete it.
local function MakeRoom(root, notes, note)
    if FindNote(notes, note.Folder) then return end -- it's replacing that one already
    local oldest, count = nil, 0
    for i, other in ipairs(notes) do
        if other.Kind == note.Kind then oldest, count = oldest or i, count + 1 end
    end
    if count < MostOf(note.Kind) then return end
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
    note.Folder = note.Folder or FolderFor(playthrough, notes, note)
    MakeRoom(root, notes, note)
    SaveFiles.Copy(slot, root .. note.Folder)
    Put(notes, note)
    if not isNewest then return end
    local main = { Kind = "Main", Folder = playthrough .. MAIN }
    for key, value in pairs(note) do main[key] = main[key] or value end
    main.Name = nil
    SaveFiles.Copy(slot, root .. main.Folder)
    Put(notes, main)
end

-- Whether we have a copy of one of the game's saves.
local function HasCopy(playthrough, notes, slot)
    local root = SaveNotes.FolderOf(playthrough)
    for i = #notes, 1, -1 do -- the newest is the most likely
        if SaveFiles.IsSame(slot, root .. notes[i].Folder) then return true end
    end
    return false
end

-- The saves of a playthrough that we don't have yet: all of them the first time, and after that any that are newer than
-- our newest, such as from playing without this for a while.
local function BringIn(playthrough, slots)
    local notes, count = SaveNotes.Read(playthrough) or {}, 0
    local main = notes[FindNote(notes, playthrough .. MAIN)] or { Date = -1, Playtime = 0 }
    for i = #slots, 1, -1 do -- from the oldest
        local worked, problem = pcall(function()
            local date = DateOf(slots[i])
            if date <= main.Date or HasCopy(playthrough, notes, slots[i]) then return end
            local _, kind = SaveNames.Split(slots[i])
            local note = SaveNotes.From(Open(slots[i]))
            note.Kind, note.Date, note.Playtime, note.Started = kind, date, main.Playtime, main.Started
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
    for _, playthrough in ipairs(order) do BringIn(playthrough, slots[playthrough]) end
end

-- The rest of a playthrough's saves, newest first.
local function OthersOf(playthrough, slot)
    local others = {}
    for _, other in ipairs(SaveFiles.List()) do
        if other ~= slot and SaveNames.Split(other) == playthrough then others[#others + 1] = other end
    end
    return others
end

function SaveKeeper.Playtime() return session and session.Before + os.time() - session.At end

-- What you typed, for a save you just made yourself. It only goes in a folder that's there if you said yes to that.
local function GiveName(playthrough, notes, note)
    local given = naming
    naming = nil
    if not given then return end
    if given.Folder and FindNote(notes, given.Folder) then
        note.Name, note.Folder = given.Name, given.Folder
    else
        note.Name = ManualNames.Free(playthrough, notes, given.Name)
    end
end

local function KeepNewest()
    local clock, slot = os.clock(), SaveFiles.List()[1] -- the one it just made
    local playthrough, kind = SaveNames.Split(slot)
    if playthrough ~= Loaded() then error("the newest save is " .. slot .. ", from another playthrough", 0) end
    local notes, started = SaveNotes.Read(playthrough), nil
    if not notes then -- the first one we keep, so any it already had come before it
        local others = OthersOf(playthrough, slot)
        BringIn(playthrough, others)
        notes = SaveNotes.Read(playthrough) or {}
        if #others == 0 and session then started = session.At end -- a new game
    end
    local note = SaveNotes.From(Open())
    note.Kind, note.Date = kind == "Manual" and onQuick and "Quick" or kind, os.time()
    note.Playtime, note.IsTimeLost = SaveKeeper.Playtime() or 0, RunInfo.IsTimeLost() or nil
    local main = notes[FindNote(notes, playthrough .. MAIN)]
    note.Started = started or main and main.Started
    resumed = nil
    if note.Kind == "Manual" then GiveName(playthrough, notes, note) end
    Keep(playthrough, slot, notes, note, true)
    SaveNotes.Write(playthrough, notes)
    log(("Kept %s in %.0f ms."):format(note.Folder, (os.clock() - clock) * 1000))
    if note.Kind == "Quick" then onQuick() end
end

local function CanRun() return isActive ~= nil and isActive() ~= nil and SaveBackup.IsDone() end

-- The game says a save worked a moment before it's all done. Path is the name of the part of it that saves.
local function WhenDone(path, frames)
    ExecuteInGameThreadAfterFrames(1, function()
        local saves = ByName.Find(path)
        if not saves then return log("The part of the game that saves is gone, so that save wasn't kept.") end
        if saves.InSaving and frames < MOST_FRAMES then return WhenDone(path, frames + 1) end
        if not CanRun() then return end
        attempt("Keeping a copy of your save", function() SaveFiles.Safely(KeepNewest) end)
    end)
end

local function OnWorked(saves, request)
    if request:get():HasStarted() then WhenDone(ByName.PathOf(saves), 1) end -- the game checks this too
end

local function StartSession()
    if not CanRun() then return end
    attempt("Reading how long you've played", function() SaveFiles.Safely(function()
        local playthrough, before = Loaded(), 0
        for _, note in ipairs(SaveNotes.Read(playthrough) or {}) do
            if note.Kind == "Main" then before = note.Playtime end
        end
        if resumed and resumed.Playthrough == playthrough then before = resumed.Playtime end
        session = { At = os.time(), Before = before }
    end) end)
end

SaveKeeper.IsReady, SaveKeeper.CatchUp = CanRun, BringInAll

function SaveKeeper.KeepBeforeLoading(playthrough)
    local notes = SaveNotes.Read(playthrough) or {}
    if not SaveFiles.Exists(playthrough) or HasCopy(playthrough, notes, playthrough) then return end
    if SaveNotes.IsDeleted(notes, playthrough) then return end
    local note = SaveNotes.From(Open(playthrough))
    note.Kind, note.Date, note.Playtime = "Manual", DateOf(playthrough), 0
    Keep(playthrough, playthrough, notes, note, false)
    SaveNotes.Write(playthrough, notes)
    log(("Kept %s before loading another save."):format(note.Folder))
end

function SaveKeeper.NameNext(name, folder) naming = name and { Name = name, Folder = folder } end

function SaveKeeper.Playing() return (Loaded()) end

function SaveKeeper.KeepAsQuick(onKept) onQuick = onKept end

function SaveKeeper.Resume(playthrough, playtime) resumed = { Playthrough = playthrough, Playtime = playtime } end

function SaveKeeper.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active
    local wasInMenu = false
    State.Follow(function()
        local isInMenu = State.Place() == "Main Menu"
        if isInMenu then session = nil end
        if not isInMenu and not session then StartSession() end -- a new game doesn't always load anything
        if isInMenu and not wasInMenu and CanRun() then
            attempt("Copying the saves we don't have yet", function() SaveFiles.Safely(BringInAll) end)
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

--[[
    Save Backup
    Copies all of the game's saves to a folder beside them, before our save system touches anything, so you can always
    get them back. It makes one each time the save system is switched on, and when the game has updated. Each one's
    folder says when and why.

    It keeps the newest few. The very first one, from before the save system ever ran, is extra and always stays.
    To use one, copy a save's folder from it into the game's SaveGames folder.

    - SaveBackup.IsDone() is whether the saves are backed up. The rest of the save system waits for that.
]]

local BackupNotice = require("Features.SaveSystem.BackupNotice")
local Pieces = require("Framework.Pieces")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local State = require("Framework.State.State")

local SaveBackup = {}

local FOLDER = "../GemcowBackups/"
local RECORD = FOLDER .. "backups.lua" -- what's in there. It's with them, so they stay together if the mod is replaced
local MOST = 5 -- not counting the first
local GAME, SAVING = "/Script/GCMC.Default__GCMCFunctionLibrary", "BP_SaveSubsystem_C"
local WAIT = 30 -- frames, before trying again while the game is saving

local attempt, log, isActive
local isDone, isWaiting = false, false

function SaveBackup.IsDone() return isDone end

-- Version is the game's when it was last checked, IsOn is whether the save system was on then, and Backups is each
-- one's Name and its Saves, from the first to the newest.
local function ReadRecord()
    local text = SaveFiles.Read(RECORD)
    local made = text and load(text, "backups.lua", "t", {})
    local worked, record = pcall(made or error)
    if worked and type(record) == "table" and type(record.Backups) == "table" then return record end
    if text then log("backups.lua couldn't be read, so it starts a new one. The backups are all still there.") end
    return { Backups = {} }
end

local function WriteRecord(record)
    local lines = { "-- Gemcow Matrix keeps track of your backups here.", "return {",
        ("    Version = %q, IsOn = %s,"):format(record.Version, tostring(record.IsOn)), "    Backups = {" }
    for _, backup in ipairs(record.Backups) do
        local saves = {}
        for i, save in ipairs(backup.Saves) do saves[i] = ("%q"):format(save) end
        lines[#lines + 1] = ("        { Name = %q, Saves = { %s } },"):format(backup.Name, table.concat(saves, ", "))
    end
    lines[#lines + 1] = "    },\n}\n"
    SaveFiles.Write(RECORD, table.concat(lines, "\n"))
end

-- Such as "2026-12-27 Switched On". If there's one already, it gets a number that's one past the highest.
local function NameFor(record, why)
    local name, number = os.date("%Y-%m-%d") .. " " .. why, 1
    for _, backup in ipairs(record.Backups) do
        local start, rest = backup.Name:sub(1, #name), backup.Name:sub(#name + 1)
        if start == name then number = math.max(number, (tonumber(rest) or 1) + 1) end
    end
    local full
    repeat -- also past any that aren't in the record
        full = number > 1 and name .. " " .. number or name
        number = number + 1
    until not SaveFiles.Read(FOLDER .. full .. "/done.txt")
    return full
end

-- The oldest one's folder is used again for the new one, since a script can't delete it.
local function ReuseOldest(record, name)
    if #record.Backups <= MOST then return end
    local oldest = table.remove(record.Backups, 2) -- the first one stays
    if not SaveFiles.Rename(FOLDER .. oldest.Name, FOLDER .. name) then
        return log("The backup " .. oldest.Name .. " couldn't be replaced, so it stays.")
    end
    for _, save in ipairs(oldest.Saves) do SaveFiles.Empty(FOLDER .. name .. "/" .. save) end
end

local function MakeBackup(record, why)
    local saves = SaveFiles.List()
    if #saves == 0 then return log("There are no saves to back up yet.") end
    local name, started = NameFor(record, why), os.clock()
    ReuseOldest(record, name)
    for _, save in ipairs(saves) do SaveFiles.Copy(save, FOLDER .. name .. "/" .. save) end
    SaveFiles.Write(FOLDER .. name .. "/done.txt", "Every save in here was copied and checked.\n")
    record.Backups[#record.Backups + 1] = { Name = name, Saves = saves }
    log(("Backed up %d saves to %s in %.0f ms."):format(#saves, name, (os.clock() - started) * 1000))
    BackupNotice.Made(#saves, name, SaveFiles.Where(FOLDER .. name))
end

local function Check()
    local record = ReadRecord()
    local version = StaticFindObject(GAME):GetAppVersion():ToString()
    local why = #record.Backups == 0 and "First Backup" or not record.IsOn and "Switched On"
        or record.Version ~= version and "Before " .. version:gsub("[^%w%.%-]", " ") or nil
    if why then MakeBackup(record, why) end
    if #record.Backups > 0 then
        record.Version, record.IsOn = version, true
        if why then WriteRecord(record) end
    end
    isDone = true
end

local function NoteOff()
    local record = ReadRecord()
    if not record.IsOn then return end
    record.IsOn = false
    WriteRecord(record)
end

local function IsSaving()
    local saves = FindFirstOf(SAVING)
    return not Pieces.IsReal(saves) or saves.InSaving
end

local function Update()
    if isWaiting then return end
    if isDone and isActive() then return end
    if not isActive() then
        isDone = false
        return attempt("Noting that the save system is off", function() SaveFiles.Safely(NoteOff) end)
    end
    if IsSaving() then
        isWaiting = true
        return ExecuteInGameThreadAfterFrames(WAIT, function()
            isWaiting = false
            Update()
        end)
    end
    if not attempt("Backing up your saves", function() SaveFiles.Safely(Check) end) then
        log("The save system stays off, so nothing touches your saves.")
        BackupNotice.Failed()
    end
end

function SaveBackup.OnSettingsChanged() ExecuteInGameThread(Update) end

function SaveBackup.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active
    BackupNotice.Start(attempt)
    local wasInMenu = false
    State.Follow(function()
        local isInMenu = State.Place() == "Main Menu"
        if isInMenu and not wasInMenu then Update() end
        wasInMenu = isInMenu
    end)
end

return SaveBackup

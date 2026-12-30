--[[
    PatchNoteLogger
    Writes what the game's patch notes are made of. The first time the window opens, that's every note it has, with its
    sections and how many lines each one has. After that, only which note is showing, and whether there's one before or
    after it. It only looks. Lines start with NOTES.
]]

local Shared = require("Shared")

local PatchNoteLogger = {}

local CLASS = "/Game/AGCMC/MenuAndSetting/PatchNotes/WBP_PatchNotes.WBP_PatchNotes_C"
local SHOWS = CLASS .. ":PresentAnnouncement" -- what the game runs each time it shows a note
local KEEPER = "GCMCPatchNoteSubsystem" -- the part of the game that has all of them
local LISTS = { "Catalog", "CookedCatalog" }
local SAMPLE = 70 -- how many letters of a line to write

local context
local connected -- the address of the function that's being followed
local hasListed = false

local function Log(text) context.Log("NOTES " .. text) end

-- One thing about it, or why it couldn't be read.
local function Ask(fn)
    local worked, answer = pcall(fn)
    return worked and tostring(answer) or "? (" .. tostring(answer):sub(1, 120) .. ")"
end

local function WriteSection(section)
    local lines, longest = section.Entries, 0
    local count = #lines
    for i = 1, count do longest = math.max(longest, #lines[i]:ToString()) end
    Log(('    "%s", %d lines, the longest has %d letters. First: %s'):format(section.Heading:ToString(), count, longest,
        count > 0 and lines[1]:ToString():sub(1, SAMPLE) or "none"))
end

local function WriteNote(note, place)
    Log(('  %d. "%s", version %s, called %s, only a test: %s, %s sections'):format(place,
        Ask(function() return note.Title:ToString() end), Ask(function() return note.VersionLabel:ToString() end),
        Ask(function() return note.AnnouncementId:ToString() end), Ask(function() return note.bTestOnly end),
        Ask(function() return #note.Sections end)))
    local worked, problem = pcall(function()
        for i = 1, #note.Sections do WriteSection(note.Sections[i]) end
    end)
    if not worked then Log("    its sections couldn't be read: " .. tostring(problem)) end
end

local function WriteAll()
    local keeper = FindFirstOf(KEEPER)
    if not Shared.IsReal(keeper) then return Log("the game's list wasn't found.") end
    for _, name in ipairs(LISTS) do
        local worked, problem = pcall(function()
            local list = keeper[name]
            if not Shared.IsReal(list) then return Log(name .. " is empty.") end
            Log(("%s is %s, with %d notes, and shows by itself: %s"):format(name, list:GetFName():ToString(),
                #list.Announcements, tostring(list.bAutoShow)))
            for i = 1, #list.Announcements do WriteNote(list.Announcements[i], i) end
        end)
        if not worked then Log(name .. " couldn't be read: " .. tostring(problem)) end
    end
end

local function OnShows(self, _, body, hasPrevious, hasNext)
    local window = self:get()
    Log(('showing "%s". One before it: %s, one after it: %s. All of its text has %s letters.'):format(
        Ask(function() return window.DisplayedNote.Title:ToString() end), Shared.Read(hasPrevious),
        Shared.Read(hasNext), Ask(function() return #body:get():ToString() end)))
    if hasListed then return end
    hasListed = true
    ExecuteInGameThreadAfterFrames(1, function()
        local worked, problem = pcall(WriteAll)
        if not worked then Log("couldn't be listed: " .. tostring(problem)) end
    end)
end

local function Connect()
    if not Shared.IsReal(StaticFindObject(CLASS)) then LoadAsset(CLASS:match("^[^.]+")) end
    local shows = StaticFindObject(SHOWS)
    if not Shared.IsReal(shows) or connected == shows:GetAddress() then return end
    connected = shows:GetAddress()
    RegisterHook(SHOWS, function(...)
        if not context.IsOn() then return end
        local worked, problem = pcall(OnShows, ...)
        if not worked then Log("couldn't be read: " .. tostring(problem)) end
    end)
end

function PatchNoteLogger.Start(given)
    context = given
    Shared.OnController(function()
        local worked, problem = pcall(Connect)
        if not worked then Log("couldn't be followed: " .. tostring(problem)) end
    end)
end

return PatchNoteLogger

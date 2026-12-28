--[[
    Backup Notice
    A window that says your saves were backed up and where, with a button to open the folder. Or that they couldn't be.

    It needs you to have a mouse, so it only shows on the main menu or the pause menu, or waits for the next time you're
    on one. It goes away with the pause menu.

    - BackupNotice.Start(attempt) gets it ready.
    - BackupNotice.Made(count, name, path) is for a backup that worked. Name is its folder, and path is where that is.
    - BackupNotice.Failed() is for one that didn't. That only shows once each time you play.
]]

local OwnQuestion = require("Framework.OwnQuestion")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local BackupNotice = {}

local SYSTEM = "/Script/Engine.Default__KismetSystemLibrary"
local LAYER = 50 -- over both menus and the game's own windows on them
local WAIT = 60 -- frames, so the main menu is there first when the game starts. The pause menu already is
local FOLDER_ICON, OK_ICON = "JewelryDesign_OpenFolder", "Talent_灵巧手腕_OK"

local attempt
local waiting, question -- the one to show next, and the one that's up
local isComing, saidFailed = false, false

local function HasMouse() return State.Place() == "Main Menu" or State.IsIn("Pause Menu") end

-- Windows opens a file:/// link to a folder in File Explorer.
local function OpenFolder(path)
    local link = path:gsub("[%% #]", function(letter) return ("%%%02X"):format(letter:byte()) end)
    StaticFindObject(SYSTEM):LaunchURL("file:///" .. link)
end

local function Close()
    if question then question:Close() end
    question = nil
end

local function Show()
    local look = waiting
    if not look or not HasMouse() then return end
    Close()
    waiting = nil
    look.Layer, look.NoWords, look.NoIcon = LAYER, Text("Backup.OK"), OK_ICON
    look.OnNo = function() question = nil end
    question = OwnQuestion.Ask(FindFirstOf("PlayerController"), look, attempt)
end

local function ShowSoon()
    if isComing or not waiting or not HasMouse() then return end
    isComing = true
    ExecuteInGameThreadAfterFrames(State.IsIn("Pause Menu") and 1 or WAIT, function()
        isComing = false
        attempt("Showing the backup window", Show)
    end)
end

function BackupNotice.Made(count, name, path)
    local words = count == 1 and Text("Backup.MadeOne") or Text("Backup.Made", { count = count })
    waiting = { Words = words .. "\n\n" .. Text("Backup.Where", { folder = "GemcowBackups\\" .. name }),
        YesWords = Text("Backup.Open"), YesIcon = FOLDER_ICON, OnYes = function()
            question = nil
            OpenFolder(path)
        end }
    ShowSoon()
end

function BackupNotice.Failed()
    if saidFailed then return end
    saidFailed, waiting = true, { Words = Text("Backup.Failed") }
    ShowSoon()
end

function BackupNotice.Start(toAttempt)
    attempt = toAttempt
    State.Follow(function()
        if not HasMouse() then attempt("Closing the backup window", Close) end
        ShowSoon()
    end)
end

return BackupNotice

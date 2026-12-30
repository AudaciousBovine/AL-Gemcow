--[[
    Patch Notes
    Our own look for the game's patch notes. The game's window stays open behind ours, where it can't be seen, and
    our buttons press its buttons. So it also works for the one that opens by itself after an update.

    - The game keeps each note in sections, and only joins them into one long text to show it. This takes the sections.
    - Previous goes to an older note and Next to a newer one. The game has those the other way around.
    - The headings are in the game's language. They're always the same four in the same order, so a note that has all of
      them tells which is which. One that's still not known gets a plain icon.
    - However the game's one closes, ours goes with it. If ours can't be shown, the game's is.

    PatchNotes.AddBehind(fade, refresh) is for the menu it opens over. Fade(isSeen) fades that out and back in, so the
    scene behind it still shows. Refresh() is for when the language has changed.

    Shares the on/off switch of our main menu, Gemcow Menus. NotesWindow is the window itself.
]]

local Actions = require("Framework.Actions")
local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local GameClick = require("Framework.GameClick")
local NotesWindow = require("Framework.NotesWindow")
local OverGame = require("Framework.OverGame")
local Pieces = require("Framework.Pieces")
local QuestionKeys = require("Framework.QuestionKeys")
local QuestionKind = require("Framework.QuestionKind")
local Soon = require("Framework.Soon")
local State = require("Framework.State.State")
local WhenGone = require("Framework.WhenGone")

local PatchNotes = {}

local CLASS = "/Game/AGCMC/MenuAndSetting/PatchNotes/WBP_PatchNotes.WBP_PatchNotes_C"
local SHOWS = "PresentAnnouncement" -- what the game runs each time it shows a note
local KEEPER = "GCMCPatchNoteSubsystem" -- the part of the game that has all of them
local SHADER = "PendingWidgetManager" -- the part that opens the window, and darkens what's behind it
-- The game's buttons. Two are named after something else.
local PREVIOUS, NEXT, GOT_IT = "Button_Disable", "Button_Next_0", "Button_Enable"

-- For Highlights, New Features, Improvements and Fixes.
local ICONS = { "LightSoftness", "CutDiamond", "Upgrade2",
    "/Game/AGCMC/CharacterAndItem/ItemSystem/Textures/T_Icon_AnvilImpact" }
local PLAIN_ICON = "Star"
local FRAMES_TO_SETTLE = 2 -- after the language has changed
local LONGEST_WAIT = 60 -- frames for the game's window to be on the screen

local attempt, log, isActive
local fadeMenu, refreshMenu = function() end, function() end
local open -- the name of the game's window, what hides it, the note to show, and ours once it's up

local function LearnFrom(note, icons)
    if #note.Sections ~= #ICONS then return end
    for i, icon in ipairs(ICONS) do icons[note.Sections[i].Heading:ToString()] = icon end
end

-- The icon for each heading, in the language that's on now.
local function IconsByHeading(note)
    local icons = {}
    attempt("Finding what the patch notes call their sections", function()
        local list = FindFirstOf(KEEPER).Catalog
        if not Pieces.IsReal(list) then return end
        for i = 1, #list.Announcements do LearnFrom(list.Announcements[i], icons) end
    end)
    LearnFrom(note, icons)
    return icons
end

-- The game's newest is first, so what it calls the one before is newer.
local function Read(window, hasNewer, hasOlder)
    local note = window.DisplayedNote
    local icons = IconsByHeading(note)
    local mine = { Title = note.Title:ToString(), HasNewer = hasNewer, HasOlder = hasOlder, Sections = {} }
    for i = 1, #note.Sections do
        local section, entries = note.Sections[i], {}
        for j = 1, #section.Entries do entries[j] = section.Entries[j]:ToString() end
        local heading = section.Heading:ToString()
        mine.Sections[i] = { Heading = heading, Icon = icons[heading] or PLAIN_ICON, Entries = entries }
    end
    return mine
end

-- Also brings the menu back, only once each time.
local function CloseOurs(mine)
    if mine.Ours then mine.Ours:Close() end
    if mine.IsFaded then fadeMenu(true) end
    mine.IsFaded = false
end

local function TakeDown()
    local mine = open
    open = nil
    if mine then CloseOurs(mine) end
    return mine
end

local function GiveBack()
    local mine = TakeDown()
    if not mine then return end
    mine.Over:Show()
    log("The game's own patch notes are back.")
end

local function Press(mine, button)
    local worked = attempt("Pressing a button on the game's patch notes", function()
        local window = mine.Over:Window()
        if not (window and GameClick(window, button)) then error("the game's button is gone", 0) end
    end)
    if not worked then GiveBack() end
end

-- The game darkens the whole screen with a window of its own, and uses that one again for others. So it's put back once
-- it's off the screen.
local function HideShade()
    local keeper = FindFirstOf(SHADER)
    local shade = Pieces.IsReal(keeper) and keeper.BackgroundWidget
    if not (shade and Pieces.IsReal(shade)) then return log("Patch notes: the game's shade wasn't found.") end
    local path, was = ByName.PathOf(shade), shade:GetVisibility()
    if was == Pieces.HIDDEN then return end
    shade:SetVisibility(Pieces.HIDDEN)
    WhenGone(shade, function()
        local now = ByName.Find(path)
        if now then now:SetVisibility(was) end
    end)
end

local function OnLanguage()
    local mine, window = open, open and open.Over:Window()
    if not window then return end
    attempt("Changing the patch notes' language", function()
        local before = mine.Note.Title
        mine.Note = Read(window, mine.Note.HasNewer, mine.Note.HasOlder)
        mine.Ours:SetWords(window[PREVIOUS].Text:ToString(), window[NEXT].Text:ToString(),
            window[GOT_IT].Text:ToString())
        mine.Ours:Show(mine.Note)
        log(('Patch notes: the language changed. "%s" is "%s" now.'):format(before, mine.Note.Title))
    end)
    refreshMenu()
end

local function PutUp(mine, window)
    local function Look(words, presses, keys, isLast)
        return { Words = window[words].Text:ToString(), Keys = keys, OnClick = function()
            if isLast then CloseOurs(mine) end
            Press(mine, presses)
        end }
    end
    mine.Ours = NotesWindow.New(window:GetOwningPlayer(), { Layer = QuestionKind.LayerOf(window),
        Older = Look(PREVIOUS, NEXT, Actions.AllKeysOfRow("LeftKey")),
        Newer = Look(NEXT, PREVIOUS, Actions.AllKeysOfRow("RightKey")),
        Close = Look(GOT_IT, GOT_IT, QuestionKeys.Yes(true), true),
        OnLanguage = Soon(FRAMES_TO_SETTLE, OnLanguage), Window = mine.Over.Path }, attempt)
    mine.Ours:Show(mine.Note)
    mine.IsFaded = true
    fadeMenu(false)
    attempt("Hiding the game's shade", HideShade)
    WhenGone(window, function()
        if open == mine then TakeDown() end
        mine.Over:Show() -- in case the game uses the same window again
    end)
end

-- Ours can only go over the game's once that's on the screen.
local function PutUpSoon(mine, frames)
    ExecuteInGameThreadAfterFrames(1, function()
        if open ~= mine then return end
        local window = ByName.OnScreen(mine.Over.Path)
        if not window and frames < LONGEST_WAIT then return PutUpSoon(mine, frames + 1) end
        if window and attempt("Showing our patch notes", function() PutUp(mine, window) end) then return end
        GiveBack()
    end)
end

local function OnShows(window, _, _, hasPrevious, hasNext)
    if not isActive() then return GiveBack() end
    if open and (not open.Over:Is(window) or open.Ours and open.Ours.IsClosed) then TakeDown() end
    local isNew = not open
    open = open or { Over = OverGame.New(window) }
    local mine = open
    -- Right away, so the game's never flashes up first.
    mine.Over:Hide(window.WidgetTree.RootWidget, Pieces.ONLY_INSIDE)
    local worked = attempt("Reading the patch notes", function()
        mine.Note = Read(window, hasPrevious:get(), hasNext:get())
        if mine.Ours then mine.Ours:Show(mine.Note) end
    end)
    if not worked then return GiveBack() end
    if isNew then PutUpSoon(mine, 1) end
end

function PatchNotes.AddBehind(fade, refresh) fadeMenu, refreshMenu = fade, refresh end

function PatchNotes.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active
    local function Connect()
        attempt("Following the patch notes", function()
            Pieces.Class(CLASS) -- so it's loaded, since it can't be followed until then
            Follow(CLASS, SHOWS, OnShows, attempt)
        end)
    end
    State.Follow(function()
        if State.Place() == "Main Menu" then Connect() end
    end)
    ExecuteInGameThread(Connect)
end

return PatchNotes

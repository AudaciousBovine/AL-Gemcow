--[[
    Save Name Window
    Asks what to call a save, after you press Save Game. The box starts with the day and time, so Enter is enough. If
    you've used the name before, it asks if you want to replace that save, and saying no comes back with what you typed.

    - SaveNameWindow.New(look, attempt) is for one pause menu. Look has the Menu (see MenuPieces), the Player, and the
      Layer the menu is on.
    - naming:Ask(words, onSave) puts it up. Words are for the button that saves. SaveKeeper is told the name right
      before onSave runs, which has the game save. Cancel and Escape go back without saving.
    - naming:Close() is for when the menu closes, in case it's still up.
    - It goes in the list for OwnButton.Watch, like a button, to notice Enter and Escape.
]]

local EscapeGuard = require("Framework.EscapeGuard")
local ManualNames = require("Features.SaveSystem.ManualNames")
local NameWindow = require("Framework.NameWindow")
local OwnQuestion = require("Framework.OwnQuestion")
local Presses = require("Framework.Presses")
local RunInfo = require("Features.SaveCard.RunInfo")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveNotes = require("Features.SaveSystem.SaveNotes")
local Text = require("Framework.Localization").Text

local SaveNameWindow = {}
SaveNameWindow.__index = SaveNameWindow

local SAVE_ICON, CANCEL_ICON = "Save", "CrossFinger_Skip"
-- Enter takes the cursor out of the box, but not while it's picking a word in a language like Japanese. A script hears
-- about the key a little before or after that, so it counts if the cursor is gone this many frames later.
local NEAR = 8

local EnterCount = Presses.Of("RETURN")

function SaveNameWindow.New(look, attempt)
    local menu = look.Menu
    return setmetatable({ Player = look.Player, Layer = look.Layer + 1, Attempt = attempt,
        Guard = EscapeGuard.New(menu:Holder(), menu.Canvas, menu.Window) }, SaveNameWindow)
end

-- Whichever of the two is up.
local function CloseWindows(self)
    if self.Window then self.Window:Close() end
    if self.Question then self.Question:Close() end
    self.Window, self.Question = nil, nil
end

local function Save(self, name, folder)
    local onSave = self.OnSave
    self:Close()
    SaveKeeper.NameNext(name, folder)
    onSave()
end

local ShowBox -- needs Submit, which needs this

local function GoBackToBox(self, name)
    if not self.Attempt("Going back to the name", function() ShowBox(self, name) end) then self:Close() end
end

local function AskToReplace(self, name, folder)
    CloseWindows(self)
    self.Typed = name
    self.Question = OwnQuestion.Ask(self.Player, { Layer = self.Layer, Words = Text("SaveName.Taken", { name = name }),
        YesWords = Text("SaveName.Replace"), YesIcon = SAVE_ICON, NoWords = Text("Saves.Return"),
        OnNo = function() GoBackToBox(self, name) end,
        OnYes = function() Save(self, name, folder) end }, self.Attempt)
end

local function Submit(self)
    if not self.Window then return end -- the button and Enter at once
    local typed = self.Window.Box:Trimmed()
    local name = typed ~= "" and typed or self.Default
    local used = ManualNames.Find(self.Playthrough, self.Notes, name)
    if not used then return Save(self, name) end
    if not self.Attempt("Asking to replace a save", function() AskToReplace(self, name, used.Folder) end) then
        self:Close()
    end
end

function ShowBox(self, words)
    CloseWindows(self)
    self.Enters, self.SinceEnter = EnterCount(), math.huge
    self.Window = NameWindow.New(self.Player, { Layer = self.Layer, IsDark = true, PicksAll = true, Words = words,
        Most = ManualNames.MOST,
        No = { Words = Text("NewGame.Cancel"), Icon = CANCEL_ICON, OnClick = function() self:Close() end },
        Yes = { Words = self.YesWords, Icon = SAVE_ICON, OnClick = function() Submit(self) end },
        OnProblem = function() self:Close() end }, self.Attempt)
end

function SaveNameWindow:Ask(words, onSave)
    self:Close()
    local playthrough = RunInfo.Playthrough()
    self.Playthrough, self.YesWords, self.OnSave = playthrough, words, onSave
    self.Notes = SaveFiles.Safely(function() return SaveNotes.Read(playthrough) end) or {}
    self.Default = ManualNames.Free(playthrough, self.Notes, ManualNames.Default())
    ShowBox(self, self.Default)
    self.Guard:Block(true)
end

local function IsEntered(self)
    local enters = EnterCount()
    self.SinceEnter = enters ~= self.Enters and 0 or self.SinceEnter + 1
    self.Enters = enters
    return self.SinceEnter <= NEAR and not self.Window.Box:HasCursor()
end

function SaveNameWindow:Look()
    if not (self.Window or self.Question) then return false end
    if self.Guard:WasPressed() then
        if self.Question then GoBackToBox(self, self.Typed) else self:Close() end
    elseif self.Window and self.Window:Holder() and IsEntered(self) then
        Submit(self)
    end
    return false
end

function SaveNameWindow:Close()
    CloseWindows(self)
    self.Guard:Block(false)
end

return SaveNameWindow

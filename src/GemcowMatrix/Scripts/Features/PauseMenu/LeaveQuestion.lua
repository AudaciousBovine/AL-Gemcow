--[[
    Leave Question
    Our own question before leaving the save you're playing. It says how long ago you last saved.

    - LeaveQuestion.New(look, attempt) is for one pause menu. Look has the Menu (see MenuPieces), the Player, and the
      Layer the menu is on.
    - leave:Ask(words, icon, onYes) puts the question up. Words and icon are for the button that leaves, and onYes is
      what it does. The other button and Escape go back.
    - leave:Close() is for when the menu closes, in case it's still up.
    - It goes in the list for OwnButton.Watch, like a button, to notice Escape.
]]

local EscapeGuard = require("Framework.EscapeGuard")
local LastSaved = require("Features.PauseMenu.LastSaved")
local OwnQuestion = require("Framework.OwnQuestion")
local Text = require("Framework.Localization").Text

local LeaveQuestion = {}
LeaveQuestion.__index = LeaveQuestion

function LeaveQuestion.New(look, attempt)
    local menu = look.Menu
    return setmetatable({ Player = look.Player, Layer = look.Layer + 1, Attempt = attempt,
        Guard = EscapeGuard.New(menu:Holder(), menu.Canvas, menu.Window) }, LeaveQuestion)
end

function LeaveQuestion:Ask(words, icon, onYes)
    self:Close()
    self.Question = OwnQuestion.Ask(self.Player, { Layer = self.Layer,
        Words = Text("Leave.Ask") .. "\n\n" .. LastSaved.Words(), YesWords = words, YesIcon = icon,
        NoWords = Text("NewGame.Cancel"), OnNo = function() self:Close() end, OnYes = function()
            self:Close()
            onYes()
        end }, self.Attempt)
    self.Guard:Block(true)
end

function LeaveQuestion:Look()
    if self.Question and self.Guard:WasPressed() then self:Close() end
    return false
end

function LeaveQuestion:Close()
    if not self.Question then return end
    self.Question:Close()
    self.Question = nil
    self.Guard:Block(false)
end

return LeaveQuestion

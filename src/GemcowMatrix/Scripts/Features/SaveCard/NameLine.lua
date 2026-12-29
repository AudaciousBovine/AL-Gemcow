--[[
    Name Line
    The name at the top of a save card. It can have a quill beside it, and clicking that turns the name into a box to
    type a new one in. Enter keeps the new name. Escape, or clicking anywhere else, leaves it how it was.

    - NameLine.New(owner, look) is one. Look has its Name and its Width. With OnRename(name) it has the quill, and
      that runs with the new name. Then look needs Most too, for how many characters it can have.
    - line.Piece is what goes on the screen, and line:Look(seconds) goes with OwnButton's. If it was clicked, run
      line.OnClick.
    - line:Cancel() stops typing. Gives back whether there was anything to stop, so Escape can do that first.
]]

local Icons = require("Framework.Icons")
local OwnButton = require("Framework.OwnButton")
local OwnTextBox = require("Framework.OwnTextBox")
local Pieces = require("Framework.Pieces")
local Presses = require("Framework.Presses")
local ScrollWords = require("Framework.ScrollWords")
local Style = require("Framework.Style")

local NameLine = {}
NameLine.__index = NameLine

local QUILL, QUILL_ICON, GAP = Style.Button.Row.Reset, "QuillAndInk", Style.Space.Small
local UNTIL_TYPING = 2 -- frames until the typing cursor can go in the box
-- Enter takes the cursor out of the box, the same as clicking somewhere else, and a script hears about the key a little
-- before or after that. So they count as one if they're this many frames apart.
local NEAR = 8

local EnterCount = Presses.Of("RETURN")

local function ShowName(self)
    local owner, look = self.Owner, self.Info
    local line = Pieces.Plain("HorizontalBox", owner)
    local width = look.OnRename and look.Width - QUILL.Width - GAP or look.Width
    self.Box = nil
    self.Words = ScrollWords.New(owner, look.Name, Style.Text.Title, Style.Colour.Icon, width)
    Pieces.NextInLine(line, self.Words.Piece, 0)
    if look.OnRename then
        self.Quill = OwnButton.Make(owner, { Kind = QUILL, Icon = Icons.Path(QUILL_ICON) })
        Pieces.NextInLine(line, self.Quill.Piece, GAP)
    end
    line:SetVisibility(Pieces.ONLY_INSIDE)
    self.Piece:SetContent(line)
end

local function ShowBox(self)
    self.Quill, self.Words = nil, nil
    self.Box = OwnTextBox.Make(self.Owner, { Width = self.Info.Width, Words = self.Info.Name, Most = self.Info.Most,
        PicksAll = true })
    self.Piece:SetContent(self.Box.Piece)
    self.Frames, self.HadCursor, self.SinceCursor = 0, false, 0
    self.Enters, self.SinceEnter = EnterCount(), math.huge
end

function NameLine.New(owner, look)
    local self = setmetatable({ Owner = owner, Info = look }, NameLine)
    self.Piece = Pieces.Plain("SizeBox", owner)
    self.Piece:SetWidthOverride(look.Width)
    self.Piece:SetVisibility(Pieces.VISIBLE) -- so it notices the mouse, for a long name
    self.OnClick = function() ShowBox(self) end
    ShowName(self)
    return self
end

function NameLine:Cancel()
    if not self.Box then return false end
    ShowName(self)
    return true
end

local function Keep(self)
    local name = self.Box:Words():gsub("%c", " "):match("^%s*(.-)%s*$")
    local isNew = name ~= "" and name ~= self.Info.Name
    self:Cancel()
    if isNew then self.Info.OnRename(name) end
end

-- What happens while the box is there.
local function Watch(self)
    self.Box:Look()
    self.Frames = self.Frames + 1
    if self.Frames == UNTIL_TYPING then self.Box:Focus() end
    local enters = EnterCount()
    self.SinceEnter = enters ~= self.Enters and 0 or self.SinceEnter + 1
    self.Enters = enters
    if self.Box:HasCursor() then
        self.HadCursor, self.SinceCursor = true, 0
        return
    end
    if not self.HadCursor then return end
    self.SinceCursor = self.SinceCursor + 1
    if self.SinceEnter <= NEAR then return Keep(self) end
    if self.SinceCursor > NEAR then self:Cancel() end
end

function NameLine:Look(seconds)
    if self.Box then
        Watch(self)
        return false
    end
    self.Words:Look(seconds, self.Piece:IsHovered())
    return self.Quill ~= nil and self.Quill:Look(seconds)
end

return NameLine

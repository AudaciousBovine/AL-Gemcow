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
local MouseOn = require("Framework.MouseOn")
local OwnButton = require("Framework.OwnButton")
local Pieces = require("Framework.Pieces")
local ScrollWords = require("Framework.ScrollWords")
local Style = require("Framework.Style")
local TypeInPlace = require("Framework.TypeInPlace")

local NameLine = {}
NameLine.__index = NameLine

local QUILL, QUILL_ICON, GAP = Style.Button.Row.Reset, "QuillAndInk", Style.Space.Small

local function ShowName(self)
    local owner, look = self.Owner, self.Info
    local line = Pieces.Plain("HorizontalBox", owner)
    local width = look.OnRename and look.Width - QUILL.Width - GAP or look.Width
    self.Typing = nil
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
    self.Typing = TypeInPlace.New(self.Owner, { Width = self.Info.Width, Words = self.Info.Name,
        Most = self.Info.Most })
    self.Piece:SetContent(self.Typing.Piece)
end

function NameLine.New(owner, look)
    local self = setmetatable({ Owner = owner, Info = look, Mouse = MouseOn.New() }, NameLine)
    self.Piece = Pieces.Plain("SizeBox", owner)
    self.Piece:SetWidthOverride(look.Width)
    self.Piece:SetVisibility(Pieces.VISIBLE) -- so it notices the mouse, for a long name
    self.OnClick = function() ShowBox(self) end
    ShowName(self)
    return self
end

function NameLine:Cancel()
    if not self.Typing then return false end
    ShowName(self)
    return true
end

local function Keep(self)
    local name = self.Typing:Words()
    local isNew = name ~= "" and name ~= self.Info.Name
    self:Cancel()
    if isNew then self.Info.OnRename(name) end
end

function NameLine:Look(seconds)
    if self.Typing then
        local ended = self.Typing:Look()
        if ended == "Keep" then Keep(self) elseif ended == "Stop" then self:Cancel() end
        return false
    end
    self.Words:Look(seconds, self.Mouse:Look(self.Piece))
    return self.Quill ~= nil and self.Quill:Look(seconds)
end

return NameLine

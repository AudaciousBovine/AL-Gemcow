--[[
    Name Window
    A window of ours with a quill and a box to type a name in, and two buttons under it.

    - NameWindow.New(player, look, attempt) puts one up, with the typing cursor in the box. Look has its Layer, the
      Words that are in the box already, Most, which is how many characters it can have, and its buttons, No and Yes.
      Each has its Words, an Icon, and OnClick. PicksAll selects the whole name, so typing replaces it. IsDark darkens
      everything behind it, which can't be clicked then. OnProblem is for when it stops working.
    - window.Box is the box (see OwnTextBox), window:Holder() is nil once it's gone, and window:Close() fades it out.
]]

local Icons = require("Framework.Icons")
local OwnButton = require("Framework.OwnButton")
local OwnTextBox = require("Framework.OwnTextBox")
local OwnWindow = require("Framework.OwnWindow")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local NameWindow = {}
NameWindow.__index = NameWindow

local WIDTH, EDGE = 640, Style.Space.Medium
-- The quill and the name are measured from the middle to their middles, and together they're centred.
local QUILL_SIZE, QUILL_GAP, NAME_WIDTH, NAME_HEIGHT = Style.Icon.Huge, 4, 500, Style.TextBox.Height
local QUILL = { OwnWindow.MIDDLE, -(NAME_WIDTH + QUILL_GAP) / 2, EDGE + (NAME_HEIGHT - QUILL_SIZE) / 2,
    QUILL_SIZE, QUILL_SIZE }
local NAME = { OwnWindow.MIDDLE, (QUILL_SIZE + QUILL_GAP) / 2, EDGE, NAME_WIDTH, NAME_HEIGHT }
-- The buttons are in the bottom corners, and grow towards each other if their words are longer. The widths are the
-- smallest they can be. If they'd get closer than the edge's space, the window gets wider.
local NO_WIDTH, YES_WIDTH = 180, 340
local BUTTON_TOP = EDGE + NAME_HEIGHT + Style.Space.Large
local HEIGHT = BUTTON_TOP + Style.Button.Window.Height + EDGE
local FRAMES_UNTIL_TYPING = 2

local function Draw(self, player, look, attempt)
    local holder = self:Holder()
    if look.IsDark then self.Window:Darken() end
    local function Put(piece, place) self.Window:Put(piece, table.unpack(place)) end
    local function Button(info, side, width)
        local button = OwnButton.Make(holder, { Words = info.Words, Icon = Icons.Path(info.Icon), Kind = "Window",
            Width = width, OnClick = info.OnClick })
        Put(button.Piece, { side, EDGE, BUTTON_TOP })
        return button
    end
    self.Box = OwnTextBox.Make(holder, { Width = NAME_WIDTH, Most = look.Most, Words = look.Words,
        PicksAll = look.PicksAll })
    Put(Pieces.Picture(holder, Icons.Path("QuillAndInk"), Style.Colour.Icon), QUILL)
    Put(self.Box.Piece, NAME)
    local no, yes = Button(look.No, OwnWindow.LEFT, NO_WIDTH), Button(look.Yes, OwnWindow.RIGHT, YES_WIDTH)
    self.Window:Widen(math.max(WIDTH, EDGE * 3 + no:Fit() + yes:Fit()))
    OwnButton.Watch(holder, { no, yes, self.Box }, player, attempt, look.OnProblem)
    ExecuteInGameThreadAfterFrames(FRAMES_UNTIL_TYPING, function()
        if self.IsClosed or not self:Holder() then return end
        attempt("Putting the typing cursor in the name", function() self.Box:Focus() end)
    end)
end

function NameWindow.New(player, look, attempt)
    local self = setmetatable({ Window = OwnWindow.New(player, WIDTH, HEIGHT, look.Layer) }, NameWindow)
    local worked, problem = pcall(Draw, self, player, look, attempt)
    if not worked then -- half of one would only be in the way
        self:Close()
        error(problem, 0)
    end
    return self
end

function NameWindow:Holder() return self.Window:Holder() end

function NameWindow:Close()
    self.IsClosed = true
    self.Window:Close()
end

return NameWindow

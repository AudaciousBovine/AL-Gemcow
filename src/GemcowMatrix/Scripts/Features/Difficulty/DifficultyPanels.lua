--[[
    Difficulty Panels
    The two panels that say what a difficulty does: a small one for the card under the mouse, and a big one for the card
    that's been picked. Both start hidden.

    - DifficultyPanels.Small(owner, look, place) has its Name and its Rows.
    - DifficultyPanels.Big(owner, look, words, onAccept, place) has more: its Words, which is a line or two about it,
      and its Details. Those are rows too, as many as you like, since the list scrolls. Without any it shows the Rows
      again. The other words are what's on its button.

    A row has a Label and a Value, and maybe an Icon before the label and a ValueIcon before the value.
    Place(piece, width, height) puts the panel on the screen and gives back its slot. That's first, since words can only
    be measured once they're on the screen.
    DifficultyPanels.Rows(owner, rows, width, preset) is only the list, for somewhere else. Preset is from Style.Text.
    The other two give back a panel. panel:Show(isShown) fades it, and panel:Look(seconds) moves that along. The big one
    has its Button.
]]

local Icons = require("Framework.Icons")
local OwnButton = require("Framework.OwnButton")
local OwnScroll = require("Framework.OwnScroll")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Slide = require("Framework.Slide")
local Style = require("Framework.Style")

local DifficultyPanels = {}
local Shared = {}
Shared.__index = Shared

local SPACE, TEXT, COLOURS = Style.Space, Style.Text, Style.Colour
local EDGE = 48 -- past where the panel fades out at the sides
local SMALL_WIDTH, BIG_WIDTH, BIG_HEIGHT = 560, 720, 560
local ACCEPT_WIDTH, ACCEPT_ICON = 240, "JewelryDesign_KeyGem"
local ICON = Style.Icon.Small
local VALUE_ROOM = 160 -- beside a label, before it wraps
local ON_TOP = 2 -- over the cards

function Shared:Show(isShown)
    if isShown then self.Piece:SetVisibility(Pieces.ONLY_INSIDE) end
    self.Fade:To({ Opacity = isShown and 1 or 0 }, isShown and Style.Fade.In or Style.Fade.Out, 0, not isShown
        and function() self.Piece:SetVisibility(Pieces.HIDDEN) end or nil)
end

function Shared:Look(seconds) self.Fade:Look(seconds) end

local function New(owner, place, width, height)
    local self = setmetatable({}, Shared)
    self.Piece, self.Inside = Panel.Make(owner)
    self.Slot = place(self.Piece, width, height)
    self.Slot:SetZOrder(ON_TOP)
    self.Fade = Slide.New(function(now) self.Piece:SetRenderOpacity(now.Opacity) end, { Opacity = 0 })
    return self
end

local function Put(self, piece, x, y, width, height)
    local slot = self.Inside:AddChildToCanvas(piece)
    slot:SetPosition({ X = x, Y = y })
    if width then slot:SetSize({ X = width, Y = height }) else slot:SetAutoSize(true) end
    return slot
end

local function TallOf(piece)
    piece:ForceLayoutPrepass() -- so the engine works out its size now
    return math.ceil(piece:GetDesiredSize().Y / Style.STEP) * Style.STEP
end

function DifficultyPanels.Rows(owner, rows, width, preset)
    local list = Pieces.Plain("VerticalBox", owner)
    local function AddIcon(side, icon)
        Pieces.NextInLine(side, Pieces.InBox(owner, Pieces.Picture(owner, icon, COLOURS.Icon), ICON, ICON), 0)
    end
    for i, row in ipairs(rows) do
        local line = Pieces.Plain("Overlay", owner)
        local left, right = Pieces.Plain("HorizontalBox", owner), Pieces.Plain("HorizontalBox", owner)
        local label = Pieces.Words(owner, row.Label, preset, COLOURS.Text)
        label.WrapTextAt = width - VALUE_ROOM - (row.Icon and ICON + SPACE.Medium or 0)
        if row.Icon then AddIcon(left, row.Icon) end
        Pieces.NextInLine(left, label, row.Icon and SPACE.Medium or 0)
        Pieces.Layer(line, left, Pieces.LEFT, Pieces.MIDDLE)
        if row.ValueIcon then AddIcon(right, row.ValueIcon) end
        local value = Pieces.Words(owner, row.Value, preset, COLOURS.Icon)
        Pieces.NextInLine(right, value, row.ValueIcon and SPACE.Small or 0)
        Pieces.Layer(line, right, Pieces.RIGHT, Pieces.MIDDLE)
        list:AddChildToVerticalBox(Pieces.InBox(owner, line, width)):SetPadding({ Left = 0,
            Top = i > 1 and SPACE.Medium or 0, Right = 0, Bottom = 0 })
    end
    return list
end

function DifficultyPanels.Small(owner, look, place)
    local self = New(owner, place, SMALL_WIDTH)
    local width = SMALL_WIDTH - EDGE * 2
    local name = Pieces.Words(owner, look.Name, TEXT.Header, COLOURS.Icon)
    local rows = DifficultyPanels.Rows(owner, look.Rows, width, TEXT.Medium)
    name:SetJustification(1) -- in the middle
    Put(self, Pieces.InBox(owner, name, width), EDGE, SPACE.Medium)
    local top = SPACE.Medium + TallOf(name) + SPACE.Small
    Put(self, rows, EDGE, top)
    self.Slot:SetSize({ X = SMALL_WIDTH, Y = top + TallOf(rows) + SPACE.Large })
    self.Piece:SetVisibility(Pieces.HIDDEN)
    return self
end

function DifficultyPanels.Big(owner, look, words, onAccept, place)
    local self = New(owner, place, BIG_WIDTH, BIG_HEIGHT)
    local width, top = BIG_WIDTH - EDGE * 2, SPACE.Large
    local function AddWords(text, preset, colour)
        local piece = Pieces.Words(owner, text, preset, colour)
        piece.WrapTextAt = width
        Put(self, piece, EDGE, top)
        top = top + TallOf(piece) + SPACE.Medium
    end
    AddWords(look.Name, TEXT.Title, COLOURS.Icon)
    if look.Words then AddWords(look.Words, TEXT.Medium, COLOURS.Text) end
    Put(self, Panel.Line(owner), EDGE, top, width, 2)
    top = top + SPACE.Large

    local button = OwnButton.Make(owner, { Words = words, Icon = Icons.Path(ACCEPT_ICON), Kind = "Window",
        Width = ACCEPT_WIDTH, OnClick = onAccept })
    local buttonTop = BIG_HEIGHT - SPACE.Large - Style.Button.Window.Height
    local slot = Put(self, button.Piece, 0, buttonTop)
    slot:SetPosition({ X = BIG_WIDTH - EDGE - button:Fit(), Y = buttonTop }) -- it has to be there to know its width
    self.Button = button

    local scroll = OwnScroll.Make(owner)
    scroll:AddChild(DifficultyPanels.Rows(owner, look.Details or look.Rows, width, TEXT.Large))
    Put(self, scroll, EDGE, top, width + OwnScroll.WIDTH, buttonTop - SPACE.Large - top) -- its bar is beside the rows
    self.Piece:SetVisibility(Pieces.HIDDEN)
    return self
end

return DifficultyPanels

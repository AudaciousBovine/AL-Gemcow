--[[
    Notes Window
    A tall window of ours for patch notes: a title, a frame with the notes in it that scrolls, and three buttons under
    it. It doesn't know whose notes they are, so it's for the game's and for our own.

    - NotesWindow.New(player, look, attempt) puts one up, still empty. Look has its Layer and three buttons: Older,
      Newer and Close. Each has its Words, OnClick, and Keys, a list of what else presses it (see Presses.Any). It
      also has OnLanguage, for when the language is changed on it, and Window, the one that Escape closes.
    - Nothing behind it can be clicked, but it isn't darkened. Whatever's there has to fade away by itself.
    - notes:Show(note) puts one in it, and fades from the one before. Note has its Title, HasOlder, HasNewer, and
      Sections. Each of those has a Heading, an Icon (see Icons) and Entries, a list of its lines.
    - notes:SetWords(older, newer, close) changes what the buttons say.
    - notes:Close() fades it out. Neither button for another note closes it.
]]

local FadeSwap = require("Framework.FadeSwap")
local Icons = require("Framework.Icons")
local Keycap = require("Framework.Keycap")
local LanguageBar = require("Framework.LanguageBar")
local OwnButton = require("Framework.OwnButton")
local OwnScroll = require("Framework.OwnScroll")
local OwnWindow = require("Framework.OwnWindow")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local Presses = require("Framework.Presses")
local Style = require("Framework.Style")

local NotesWindow = {}
NotesWindow.__index = NotesWindow

local SPACE, COLOURS = Style.Space, Style.Colour
local WIDTH, HEIGHT = 896, 936 -- as much as fits, without its buttons going under the language bar
local SIDE = SPACE.Large * 2 -- the window fades out at its sides
local TITLE_HEIGHT, TITLE_TOP = 48, SPACE.Large
local FRAME_TOP = TITLE_TOP + TITLE_HEIGHT + SPACE.Medium
local BUTTON_TOP = HEIGHT - SPACE.Large - Style.Button.Window.Height
local FRAME = { Width = WIDTH - SIDE * 2, Height = BUTTON_TOP - SPACE.Large - FRAME_TOP, Edge = 32 }
local LIST = { Width = FRAME.Width - FRAME.Edge * 2, Height = FRAME.Height - FRAME.Edge * 2 }
local BUTTON_WIDTH, KEY_SCALE = 256, 1.25 -- three of them fill the space under the frame
-- The diamond in front of an entry, and how far down it is, so it's level with the first line.
local DOT, DOT_TOP = 8, 11
local WRAP_AT = LIST.Width - OwnScroll.WIDTH - DOT - SPACE.Medium * 3 -- with a gap before the scroll bar

local function Heading(owner, section)
    local line = Pieces.Plain("HorizontalBox", owner)
    local icon = section.Icon and Icons.Picture(owner, section.Icon)
    if icon then
        local size = Style.Icon.Medium
        Pieces.NextInLine(line, Pieces.InBox(owner, Pieces.Picture(owner, icon, COLOURS.Icon), size, size), 0)
    end
    Pieces.NextInLine(line, Pieces.Words(owner, section.Heading, Style.Text.Header, COLOURS.Icon),
        icon and SPACE.Medium or 0)
    return line
end

-- The lines after the first start under its words, not under the diamond.
local function Entry(owner, words)
    local line, dot = Pieces.Plain("HorizontalBox", owner), Pieces.Block(owner, COLOURS.Diamond)
    dot:SetRenderTransformAngle(45)
    local dotSlot = Pieces.NextInLine(line, Pieces.InBox(owner, dot, DOT, DOT), 0)
    dotSlot:SetVerticalAlignment(Pieces.UP)
    dotSlot:SetPadding(Place.Edges(SPACE.Small, DOT_TOP))
    local text = Pieces.Words(owner, words, Style.Text.Medium, COLOURS.Text)
    text.WrapTextAt = WRAP_AT
    Pieces.NextInLine(line, text, SPACE.Medium):SetVerticalAlignment(Pieces.UP)
    return line
end

local function Fill(self, note)
    local owner = self.Window:Holder()
    if not owner then return false end
    self.Title:SetText(FText(note.Title))
    self.List:ClearChildren()
    for i, section in ipairs(note.Sections) do
        Place.Under(self.List, Heading(owner, section), i > 1 and SPACE.Large or 0)
        Place.Under(self.List, Panel.Line(owner), SPACE.Small)
        for _, words in ipairs(section.Entries) do Place.Under(self.List, Entry(owner, words), SPACE.Small) end
    end
    self.Scroll:SetScrollOffset(0)
end

-- All the same width, also when one needs more for its words.
local function FitButtons(self)
    local width = 0
    for _, button in ipairs(self.Buttons) do width = math.max(width, button:Fit()) end
    for _, button in ipairs(self.Buttons) do button:Fit(width) end
end

local function AddButton(self, owner, look, side)
    local heard = Presses.Any(look.Keys or {})
    local button = OwnButton.Make(owner, { Words = look.Words, Kind = "Window", Width = BUTTON_WIDTH,
        OnClick = function()
            if not self.IsClosed then look.OnClick() end
        end })
    if heard.Shown then button:CarryKeys(Keycap.Line(owner, heard.Shown, KEY_SCALE)) end
    self.Window:Put(button.Piece, side, side == OwnWindow.MIDDLE and 0 or SIDE, BUTTON_TOP)
    self.Watched[#self.Watched + 1] = button
    self.Watched[#self.Watched + 1] = button:KeyFor(heard, function() return not self.IsClosed end)
    return button
end

local function Draw(self, look)
    local owner = self.Window:Holder()
    self.Window.Screen:Cover(COLOURS.Clear)
    self.Title = Pieces.Words(owner, "", Style.Text.Title, COLOURS.Text)
    self.Window:Put(self.Title, OwnWindow.MIDDLE, 0, TITLE_TOP)
    self.Window:Put(Pieces.Notched(owner:GetOwningPlayer()), OwnWindow.MIDDLE, 0, FRAME_TOP, FRAME.Width, FRAME.Height)

    -- The wheel only works on something that gets the mouse, so there's an unseen piece behind all of it.
    local layers = Pieces.Plain("Overlay", owner)
    self.Scroll, self.List = OwnScroll.Make(owner), Pieces.Plain("VerticalBox", owner)
    Pieces.Layer(layers, Pieces.ClickCatcher(owner), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(layers, self.List, Pieces.FILL, Pieces.UP)
    self.List:SetVisibility(Pieces.CLICK_THROUGH)
    self.Scroll:AddChild(layers)
    self.Window:Put(self.Scroll, OwnWindow.MIDDLE, 0, FRAME_TOP + FRAME.Edge, LIST.Width, LIST.Height)

    self.Older = AddButton(self, owner, look.Older, OwnWindow.LEFT)
    self.Newer = AddButton(self, owner, look.Newer, OwnWindow.MIDDLE)
    self.Buttons = { self.Older, self.Newer, AddButton(self, owner, look.Close, OwnWindow.RIGHT) }
    FitButtons(self)
    self.Language = LanguageBar.New(owner, self.Window.Screen.Canvas, { OnPicked = look.OnLanguage,
        Window = look.Window })
    self.Watched[#self.Watched + 1] = self.Language
end

function NotesWindow.New(player, look, attempt)
    local self = setmetatable({ Window = OwnWindow.New(player, WIDTH, HEIGHT, look.Layer), Watched = {},
        Swap = FadeSwap.New(true) }, NotesWindow)
    local worked, problem = pcall(function()
        Draw(self, look)
        OwnButton.Watch(self.Window:Holder(), self.Watched, player, attempt, function() self:Close() end)
    end)
    if not worked then -- half of one would only be in the way
        self:Close()
        error(problem, 0)
    end
    return self
end

function NotesWindow:Show(note)
    self.Older:Enable(note.HasOlder)
    self.Newer:Enable(note.HasNewer)
    if not self.HasNote then -- the whole window is still fading in
        self.HasNote = true
        return Fill(self, note)
    end
    self.Swap:Run({ self.Title, self.Scroll }, function() return Fill(self, note) end)
end

function NotesWindow:SetWords(...)
    for i, words in ipairs({ ... }) do self.Buttons[i]:SetWords(words) end
    FitButtons(self)
end

function NotesWindow:Close()
    if self.IsClosed then return end
    self.IsClosed = true
    if self.Language then self.Language:Release() end
    self.Window:Close()
end

return NotesWindow

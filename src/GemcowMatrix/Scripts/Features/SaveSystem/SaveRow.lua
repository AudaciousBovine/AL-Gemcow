--[[
    Save Row
    One save on a playthrough's page: a button with an icon, and the save's name above its date. A save you made
    yourself also has a quill at the end while the mouse is on the row, which turns the name into a box to type a new
    one in. If that name is taken, the box stays, and it says so where the date was until you change it.

    - SaveRow.New(owner, look) is one. Look has its Name, Date, Icon and OnClick. With OnRename(name) it has the quill,
      and then it needs IsTaken(name) too, and Most, for how many characters a name can have.
    - row.Piece is what goes on the screen. It goes in the list for OwnButton.Watch, like a button.
    - row:Pick(isPicked) shows it as the picked one.
    - row.IsOver is whether the mouse is on it, and row:IsTyping() is whether a new name is being typed.
    - row:Cancel() stops typing. Gives back whether there was anything to stop.
]]

local FadeShow = require("Framework.FadeShow")
local Icons = require("Framework.Icons")
local OwnButton = require("Framework.OwnButton")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local ScrollWords = require("Framework.ScrollWords")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text
local TypeInPlace = require("Framework.TypeInPlace")

local SaveRow = {}
SaveRow.__index = SaveRow

local ROW, BOX, SPACE, TEXT, COLOURS = Style.Button.Save, Style.SmallTextBox, Style.Space, Style.Text, Style.Colour
local QUILL, QUILL_ICON = Style.Button.Row.Reset, "QuillAndInk"
local WORDS_LEFT = ROW.Left + ROW.Icon + SPACE.Medium
local WORDS_WIDTH = ROW.Width - WORDS_LEFT - SPACE.Medium
-- The font leaves room above the letters, so the date goes up into it, and then both go up to be in the middle.
local CLOSER = Style.STEP
local BOX_LEFT = WORDS_LEFT - BOX.Edge -- so what's typed starts where the name did
local BOX_TOP = Style.STEP -- so it isn't right on the row's top line
local DATE_NUDGE = { X = 0, Y = 2 } -- so it stays where it was too, measured on the screen
local BOX_WIDTH = ROW.Width - BOX_LEFT - SPACE.Small

local function ShowName(self)
    local owner, look = self.Owner, self.Info
    local width = look.OnRename and WORDS_WIDTH - QUILL.Width - SPACE.Small or WORDS_WIDTH
    self.Name = ScrollWords.New(owner, look.Name, TEXT.Medium, COLOURS.Icon, width)
    self.Words:ClearChildren()
    self.Words:AddChildToVerticalBox(self.Name.Piece)
    Place.Under(self.Words, Pieces.Words(owner, look.Date, TEXT.Small, COLOURS.Text), -CLOSER)
end

-- On top of the button, or a click would press that instead.
local function OnTop(self, piece, across, edges)
    edges.Bottom = ROW.Raised -- in the middle of the part that isn't its edge
    Pieces.Layer(self.Piece, piece, across, Pieces.MIDDLE, edges)
end

local function ShowBox(self)
    local owner, look = self.Owner, self.Info
    self.Typing = TypeInPlace.New(owner, { Width = BOX_WIDTH, Words = look.Name, Most = look.Most, Size = BOX })
    self.Under = Pieces.Words(owner, look.Date, TEXT.Small, COLOURS.Text)
    self.Under:SetRenderTranslation(DATE_NUDGE)
    self.Refused = nil
    self.BoxSpace:ClearChildren()
    Place.Under(self.BoxSpace, self.Typing.Piece, BOX_TOP)
    self.BoxSpace:AddChildToVerticalBox(self.Under):SetPadding(Place.Edges(BOX.Edge, -CLOSER))
    self.BoxShown:Show(true)
    self.WordsShown:Show(false)
end

function SaveRow.New(owner, look)
    local self = setmetatable({ Owner = owner, Info = look, Words = Pieces.Plain("VerticalBox", owner),
        Piece = Pieces.Plain("Overlay", owner) }, SaveRow)
    self.Button = OwnButton.Make(owner, { Kind = "Save", Icon = look.Icon, Left = true })
    self.Button:Carry(self.Words, Pieces.LEFT, { Left = WORDS_LEFT, Bottom = CLOSER })
    Pieces.Layer(self.Piece, self.Button.Piece, Pieces.FILL, Pieces.FILL)
    self.Piece:SetVisibility(Pieces.ONLY_INSIDE)
    self.Words:SetVisibility(Pieces.CLICK_THROUGH)
    ShowName(self)
    if not look.OnRename then return self end
    self.Quill = OwnButton.Make(owner, { Kind = QUILL, Icon = Icons.Path(QUILL_ICON) })
    self.BoxSpace = Pieces.Plain("VerticalBox", owner)
    self.WordsShown = FadeShow.New(self.Words, Pieces.CLICK_THROUGH, true)
    self.QuillShown = FadeShow.New(self.Quill.Piece, Pieces.ONLY_INSIDE, false)
    self.BoxShown = FadeShow.New(self.BoxSpace, Pieces.ONLY_INSIDE, false)
    OnTop(self, self.Quill.Piece, Pieces.RIGHT, { Right = SPACE.Medium })
    OnTop(self, self.BoxSpace, Pieces.LEFT, { Left = BOX_LEFT })
    return self
end

function SaveRow:Pick(isPicked) self.Button:Pick(isPicked) end

function SaveRow:IsTyping() return self.Typing ~= nil end

function SaveRow:Cancel()
    if not self.Typing then return false end
    self.Typing, self.Under = nil, nil
    self.BoxShown:Show(false, function() self.BoxSpace:ClearChildren() end)
    ShowName(self)
    self.WordsShown:Show(true)
    return true
end

local function Say(self, words, colour)
    self.Under:SetText(FText(words))
    self.Under:SetColorAndOpacity({ SpecifiedColor = colour, ColorUseRule = 0 })
end

local function Keep(self)
    local name, look = self.Typing:Words(), self.Info
    if name == "" or name == look.Name then return self:Cancel() end
    if look.IsTaken(name) then
        self.Refused = name
        Say(self, Text("Saves.NameTaken"), COLOURS.Icon)
        return self.Typing:Again()
    end
    if look.OnRename(name) then look.Name = name end
    self:Cancel()
end

local function LookAtBox(self)
    if self.Refused and self.Typing:Words() ~= self.Refused then
        self.Refused = nil
        Say(self, self.Info.Date, COLOURS.Text)
    end
    local ended = self.Typing:Look()
    if ended == "Keep" then Keep(self) elseif ended == "Stop" then self:Cancel() end
end

-- Only while the mouse is on the row, or on the quill itself.
local function ShowQuill(self, isOver)
    self.IsQuillShown = isOver and not self.Typing
    self.QuillShown:Show(self.IsQuillShown)
end

function SaveRow:Look(seconds)
    if self.Typing then LookAtBox(self) end
    local isRenaming = self.IsQuillShown and self.Quill:Look(seconds)
    local isOnQuill = self.IsQuillShown and self.Quill.IsOver
    local isClicked = self.Button:Look(seconds, isOnQuill)
    local isOver = self.Button.IsOver or isOnQuill or false
    self.IsOver = isOver
    if self.Quill then ShowQuill(self, isOver) end
    self.Name:Look(seconds, isOver)
    self.OnClick = isRenaming and function() ShowBox(self) end or self.Info.OnClick
    return isRenaming or isClicked
end

return SaveRow

--[[
    Playthrough Page
    All the saves of one playthrough: its card at the left, and three lists beside it. The card shows the save that's
    picked, with a button to load it.

    - PlaythroughPage.New(owner, canvas, playthrough, look) puts one on a "CanvasPanel". Playthrough is from SaveNotes.
      Look has its Height, From, which is where the card slides in from (X and Y, from its own place), OnLoad(note),
      OnRenamed(), Attempt, and the Log.
    - page:Cancel() stops typing a new name. Gives back whether there was anything to stop.
    - PlaythroughPage.WIDTH is how wide it is.
    - page.Buttons are for OwnButton.Watch, along with the page itself, which moves the card.
]]

local Icons = require("Framework.Icons")
local ManualNames = require("Features.SaveSystem.ManualNames")
local OwnButton = require("Framework.OwnButton")
local OwnScroll = require("Framework.OwnScroll")
local Panel = require("Framework.Panel")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local PlaythroughNames = require("Features.SaveSystem.PlaythroughNames")
local SaveCard = require("Features.SaveCard.SaveCard")
local SaveLook = require("Features.SaveCard.SaveLook")
local ScrollWords = require("Framework.ScrollWords")
local Slide = require("Framework.Slide")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text

local PlaythroughPage = {}
PlaythroughPage.__index = PlaythroughPage

-- Each list, and the kinds of saves on it, from the top.
local LISTS = {
    { Tag = "Saves.Main.List", "Main", "Manual" },
    { Tag = "Saves.Daily.List", "Daily" },
    { Tag = "Saves.Auto.List", "Auto", "Quick" },
}
local ICONS = { Main = "BookCover", Manual = "IllustrationHandbook", Daily = "Sun", Auto = "Talent_ProcessTime",
    Quick = "Talent_Deadline" }
local OUR_ICONS = { Daily = "Icons/UI_Icon_DayDawn" } -- instead of those, if they can be loaded
local LOAD_ICON = "BookCover"

local ROW, SPACE, TEXT, COLOURS = Style.Button.Save, Style.Space, Style.Text, Style.Colour
local LIST_WIDTH, LIST_GAP = ROW.Width + OwnScroll.WIDTH, SPACE.Medium
local TITLE_HEIGHT, LINE_HEIGHT = 48, 2
local LIST_TOP = TITLE_HEIGHT + LINE_HEIGHT + SPACE.Medium
local WORDS_LEFT = ROW.Left + ROW.Icon + SPACE.Medium
local WORDS_WIDTH = ROW.Width - WORDS_LEFT - SPACE.Medium
local GLIDE = 0.35 -- seconds, for the card to get to its place

PlaythroughPage.WIDTH = Style.SaveCard.Width + (LIST_GAP + LIST_WIDTH) * #LISTS

local function NameOf(playthrough, note)
    if note.Kind == "Main" then return Text("Saves.Main") end
    if note.Kind == "Daily" then return Text("Saves.OnDay", { day = note.Day }) end
    if note.Kind == "Manual" then return ManualNames.Of(playthrough.Name, note) end
    return Text("Saves.DayAt", { day = note.Day, time = SaveLook.Time(note.Time, note.IsTimeLost) })
end

local function DateOf(note)
    return note.Date > 0 and os.date("%Y-%m-%d %H:%M", note.Date) or Text("Saves.NoDate")
end

-- The ones of a kind, newest first.
local function OfKind(playthrough, kind)
    local found = {}
    for i, note in ipairs(playthrough.Notes) do
        if note.Kind == kind then found[#found + 1] = { Note = note, Place = i } end
    end
    table.sort(found, function(a, b)
        if a.Note.Date ~= b.Note.Date then return a.Note.Date > b.Note.Date end
        return a.Place > b.Place
    end)
    return found
end

local function DrawCard(self)
    local note, playthrough = self.Picked, self.Playthrough.Name
    local save = SaveLook.Of(self.Owner, playthrough, note, self.Log)
    save.Buttons = { { Words = Text("Saves.Load"), Icon = LOAD_ICON, OnClick = function() self.OnLoad(note) end } }
    save.Most = PlaythroughNames.MOST
    save.OnRename = function(name)
        if not self.Attempt("Renaming " .. playthrough, function() PlaythroughNames.Set(playthrough, name) end) then
            return
        end
        self.OnRenamed()
        DrawCard(self)
    end
    self.Card:Draw(save)
end

function PlaythroughPage:Pick(note)
    if self.Picked == note then return end
    self.Picked = note
    for button, its in pairs(self.Rows) do button:Pick(its == note) end
    DrawCard(self)
end

local function MakeRow(self, note)
    local owner = self.Owner
    local ours = OUR_ICONS[note.Kind] and Picture.Load(owner, OUR_ICONS[note.Kind])
    local button = OwnButton.Make(owner, { Kind = "Save", Icon = ours or Icons.Path(ICONS[note.Kind]), Left = true,
        OnClick = function() self:Pick(note) end })
    local words = Pieces.Plain("VerticalBox", owner)
    local name = ScrollWords.New(owner, NameOf(self.Playthrough, note), TEXT.Medium, COLOURS.Icon, WORDS_WIDTH)
    if name.Words then self.Long[button] = name end -- only those can slide
    words:AddChildToVerticalBox(name.Piece)
    words:AddChildToVerticalBox(Pieces.Words(owner, DateOf(note), TEXT.Small, COLOURS.Text))
    words:SetVisibility(Pieces.CLICK_THROUGH)
    button:Carry(words, Pieces.LEFT, { Left = WORDS_LEFT })
    self.Rows[button], self.Buttons[#self.Buttons + 1] = note, button
    return button.Piece
end

local function MakeList(self, info, left, height)
    local owner = self.Owner
    local function Put(piece, y, tall)
        Place.At(self.Canvas, piece, left, y, tall and LIST_WIDTH or ROW.Width, tall or LINE_HEIGHT)
        self.Fading[#self.Fading + 1] = piece
    end
    local title = Pieces.Words(owner, Text(info.Tag), TEXT.Header, COLOURS.Icon)
    title:SetJustification(1) -- in the middle
    title:SetVisibility(Pieces.CLICK_THROUGH)
    Put(Pieces.InBox(owner, title, ROW.Width), 0, TITLE_HEIGHT)
    Put(Panel.Line(owner), TITLE_HEIGHT)
    local scroll, count = OwnScroll.Make(owner), 0
    local function Add(piece)
        count = count + 1
        local slot = scroll:AddChild(piece)
        slot:SetHorizontalAlignment(Pieces.LEFT)
        slot:SetPadding(Place.Edges(0, count > 1 and SPACE.Small or 0))
    end
    for _, kind in ipairs(info) do
        for _, found in ipairs(OfKind(self.Playthrough, kind)) do Add(MakeRow(self, found.Note)) end
    end
    if count == 0 then
        local none = Pieces.Words(owner, Text("Saves.None"), TEXT.Medium, COLOURS.Text)
        none:SetJustification(1)
        Add(Pieces.InBox(owner, none, ROW.Width))
    end
    Put(scroll, LIST_TOP, height - LIST_TOP)
end

function PlaythroughPage.New(owner, canvas, playthrough, look)
    local self = setmetatable({ Owner = owner, Canvas = canvas, Playthrough = playthrough, OnLoad = look.OnLoad,
        OnRenamed = look.OnRenamed, Attempt = look.Attempt, Log = look.Log, Rows = {}, Buttons = {},
        Long = {}, Fading = {} }, PlaythroughPage)
    for i, info in ipairs(LISTS) do
        MakeList(self, info, Style.SaveCard.Width + LIST_GAP + (i - 1) * (LIST_WIDTH + LIST_GAP), look.Height)
    end
    self.Card = SaveCard.New(owner)
    self.Buttons[#self.Buttons + 1] = self.Card
    Place.At(canvas, self.Card.Piece, 0, 0)
    self:Pick(playthrough.Main)
    self.CardMove = Slide.Piece(self.Card.Piece, look.From)
    self.CardMove:To({ X = 0, Y = 0 }, GLIDE)
    self.ListFade = Slide.New(function(now)
        for _, piece in ipairs(self.Fading) do piece:SetRenderOpacity(now.Opacity) end
    end, { Opacity = 0 })
    self.ListFade:To({ Opacity = 1 }, GLIDE)
    return self
end

-- Only moves things. It's never clicked itself.
function PlaythroughPage:Look(seconds)
    self.CardMove:Look(seconds)
    self.ListFade:Look(seconds)
    for button, name in pairs(self.Long) do name:Look(seconds, button.IsOver) end
    return false
end

function PlaythroughPage:Cancel() return self.Card:Cancel() end

return PlaythroughPage

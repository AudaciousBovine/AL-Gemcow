--[[
    Playthrough Page
    All the saves of one playthrough: its card at the left, and three lists beside it. The card shows the save that's
    picked, with a button to load it.

    - PlaythroughPage.New(owner, canvas, playthrough, look) puts one on a "CanvasPanel". Playthrough is from SaveNotes.
      Look has its Height, From, which is where the card slides in from (X and Y, from its own place), OnLoad(note),
      OnRenamed(), OnDelete(note, name), which should ask first, IsAsking() for while something's being asked, Attempt,
      and the Log. With OnDeleteAll() it has a button to delete the whole playthrough.
    - page:Forget(note) takes a save off its list, once it's been deleted. Its Buttons are different after that.
    - page:TakeOff() fades it out and takes it off the canvas.
    - page:Cancel() stops typing a new name. Gives back whether there was anything to stop.
    - PlaythroughPage.WIDTH is how wide it is.
    - page.Buttons are for OwnButton.Watch, along with the page itself, which moves the card.
]]

local DeleteKeys = require("Features.SaveSystem.DeleteKeys")
local FadeShow = require("Framework.FadeShow")
local Icons = require("Framework.Icons")
local KeyHint = require("Framework.KeyHint")
local ManualNames = require("Features.SaveSystem.ManualNames")
local OwnButton = require("Framework.OwnButton")
local OwnScroll = require("Framework.OwnScroll")
local Panel = require("Framework.Panel")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local PlaythroughNames = require("Features.SaveSystem.PlaythroughNames")
local RightClick = require("Framework.RightClick")
local SaveCard = require("Features.SaveCard.SaveCard")
local SaveLook = require("Features.SaveCard.SaveLook")
local SaveRow = require("Features.SaveSystem.SaveRow")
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
local LOAD_ICON, DELETE_ICON = "BookCover", "TrashCan"

local ROW, SPACE, TEXT, COLOURS = Style.Button.Save, Style.Space, Style.Text, Style.Colour
local LIST_WIDTH, LIST_GAP = ROW.Width + OwnScroll.WIDTH, SPACE.Medium
local TITLE_HEIGHT, LINE_HEIGHT = 48, 2
local LIST_TOP = TITLE_HEIGHT + LINE_HEIGHT + SPACE.Medium
local DELETE_WIDTH, CORNER, RIGHT_MIDDLE = 240, { X = 1.0, Y = 1.0 }, { X = 1.0, Y = 0.5 }
local GLIDE = 0.35 -- seconds, for the card to get to its place

PlaythroughPage.WIDTH = Style.SaveCard.Width + (LIST_GAP + LIST_WIDTH) * #LISTS

-- Where a list starts, by its number.
local function LeftOf(number) return Style.SaveCard.Width + LIST_GAP + (number - 1) * (LIST_WIDTH + LIST_GAP) end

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
    save.Buttons = { { Words = Text("Saves.Load"), Icon = LOAD_ICON,
        OnClick = function() self.OnLoad(self.Picked) end } }
    save.Most = PlaythroughNames.MOST
    save.OnRename = function(name)
        if not self.Attempt("Renaming " .. playthrough, function() PlaythroughNames.Set(playthrough, name) end) then
            return
        end
        self.OnRenamed()
        self.IsDrawn = false -- the name's on it too, so all of it is made again
        DrawCard(self)
    end
    if self.IsDrawn then return self.Card:Change(save) end
    self.IsDrawn = true
    self.Card:Draw(save)
end

function PlaythroughPage:Pick(note)
    if self.Picked == note then return end
    self.Picked = note
    for row, its in pairs(self.Rows) do row:Pick(its == note) end
    DrawCard(self)
end

local function MakeRow(self, note)
    local playthrough = self.Playthrough.Name
    local ours = OUR_ICONS[note.Kind] and Picture.Load(self.Owner, OUR_ICONS[note.Kind])
    local look = { Name = NameOf(self.Playthrough, note), Date = DateOf(note),
        Icon = ours or Icons.Path(ICONS[note.Kind]), OnClick = function() self:Pick(note) end }
    if note.Kind == "Manual" then
        look.Most = ManualNames.MOST
        look.IsTaken = function(name) return ManualNames.Find(playthrough, self.Playthrough.Notes, name) ~= nil end
        look.OnRename = function(name)
            return self.Attempt("Renaming " .. note.Folder, function() ManualNames.Set(playthrough, note, name) end)
        end
    end
    local row = SaveRow.New(self.Owner, look)
    row.RightClick = RightClick.New()
    self.Rows[row] = note
    return row
end

local function FillList(self, list)
    for _, row in ipairs(list.Rows) do self.Rows[row] = nil end
    list.Rows = {}
    list.Scroll:ClearChildren()
    local function Add(piece, isFirst)
        local slot = list.Scroll:AddChild(piece)
        slot:SetHorizontalAlignment(Pieces.LEFT)
        slot:SetPadding(Place.Edges(0, isFirst and 0 or SPACE.Small))
    end
    for _, kind in ipairs(list.Info) do
        for _, found in ipairs(OfKind(self.Playthrough, kind)) do
            local row = MakeRow(self, found.Note)
            list.Rows[#list.Rows + 1] = row
            Add(row.Piece, #list.Rows == 1)
        end
    end
    if #list.Rows > 0 then return end
    local none = Pieces.Words(self.Owner, Text("Saves.None"), TEXT.Medium, COLOURS.Text)
    none:SetJustification(1)
    Add(Pieces.InBox(self.Owner, none, ROW.Width), true)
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
    local list = { Info = info, Scroll = OwnScroll.Make(owner), Rows = {} }
    self.Lists[#self.Lists + 1] = list
    FillList(self, list)
    Put(list.Scroll, LIST_TOP, height - LIST_TOP)
end

local function ListButtons(self)
    self.Buttons = {}
    for _, list in ipairs(self.Lists) do
        for _, row in ipairs(list.Rows) do self.Buttons[#self.Buttons + 1] = row end
    end
    self.Buttons[#self.Buttons + 1] = self.Card
    self.Buttons[#self.Buttons + 1] = self.DeleteAll
end

-- In the bottom right corner, in line with the Return button.
local function AddDeleteAll(self, onClick)
    self.DeleteAll = OwnButton.Make(self.Owner, { Words = Text("Saves.DeletePlaythrough"),
        Icon = Icons.Path(DELETE_ICON), Kind = "Window", Width = DELETE_WIDTH, OnClick = onClick })
    Place.From(self.Canvas, self.DeleteAll.Piece, CORNER, RIGHT_MIDDLE, -OwnScroll.WIDTH,
        SPACE.Large + Style.Button.Square.Height / 2)
    self.DeleteAll:Fit()
end

-- Under the lists, in line with the Return button. One starts under each of the first two lists.
local function AddHints(self, height)
    local top = height + SPACE.Large + (Style.Button.Square.Height - KeyHint.HEIGHT) / 2
    local function Add(keys, words, column)
        local hint = KeyHint.New(self.Owner, keys, words)
        if hint then Place.At(self.Canvas, hint.Piece, LeftOf(column), top) end
        return hint
    end
    self.PointedHint = Add(self.PointedKeys.Shown, Text("Saves.Delete"), 1)
    self.PickedHint = Add(self.PickedKeys.Shown, Text("Saves.DeletePicked"), 2)
end

function PlaythroughPage.New(owner, canvas, playthrough, look)
    local space = Pieces.Plain("CanvasPanel", owner) -- its own, so it can fade out while something else comes in
    Place.Everywhere(canvas, space)
    local self = setmetatable({ Owner = owner, Canvas = space, Playthrough = playthrough, OnLoad = look.OnLoad,
        OnRenamed = look.OnRenamed, Attempt = look.Attempt, Log = look.Log, OnDelete = look.OnDelete,
        IsAsking = look.IsAsking, Rows = {}, Lists = {}, Fading = {}, PointedKeys = DeleteKeys.ForPointed(),
        PickedKeys = DeleteKeys.ForPicked() }, PlaythroughPage)
    for i, info in ipairs(LISTS) do
        MakeList(self, info, LeftOf(i), look.Height)
    end
    self.Card = SaveCard.New(owner)
    if look.OnDeleteAll then AddDeleteAll(self, look.OnDeleteAll) end
    ListButtons(self)
    AddHints(self, look.Height)
    Place.At(space, self.Card.Piece, 0, 0)
    self:Pick(playthrough.Main)
    self.CardMove = Slide.Piece(self.Card.Piece, look.From)
    self.CardMove:To({ X = 0, Y = 0 }, GLIDE)
    self.ListFade = Slide.New(function(now)
        for _, piece in ipairs(self.Fading) do piece:SetRenderOpacity(now.Opacity) end
    end, { Opacity = 0 })
    self.ListFade:To({ Opacity = 1 }, GLIDE)
    self.Shown = FadeShow.New(space, Pieces.ONLY_INSIDE, false)
    self.Shown:Show(true)
    return self
end

function PlaythroughPage:TakeOff() self.Shown:Away() end

-- The one under the mouse, the picked one and the one that was just right clicked, if they can be deleted. None while
-- you're typing, since the same keys are for that then, or while something's being asked. Last is whether that's so.
local function RowsToDelete(self)
    local pointed, picked, clicked
    local isBusy = self.Card:IsTyping() or self.IsAsking()
    for row, note in pairs(self.Rows) do
        local isClicked = row.RightClick:Look(row.IsOver) -- also while busy, so it doesn't count later
        isBusy = isBusy or row:IsTyping()
        if note.Kind ~= "Main" then
            pointed = row.IsOver and row or pointed
            picked = note == self.Picked and row or picked
            clicked = isClicked and row or clicked
        end
    end
    if isBusy then return nil, nil, nil, true end
    return pointed, picked, clicked, false
end

-- Moves things, and counts as clicked when a save should be deleted.
function PlaythroughPage:Look(seconds)
    self.CardMove:Look(seconds)
    self.ListFade:Look(seconds)
    local pointed, picked, clicked, isBusy = RowsToDelete(self)
    if self.PointedHint then self.PointedHint:Show(pointed ~= nil) end
    if self.PickedHint then self.PickedHint:Show(picked ~= nil) end
    local isForPointed, isForPicked = self.PointedKeys:WasPressed(), self.PickedKeys:WasPressed()
    if isForPointed and not clicked and not isBusy then
        self.Log("That right click wasn't on a save that can be deleted.")
    end
    local row = clicked or isForPicked and picked
    if not row then return false end
    self.OnClick = function() self.OnDelete(self.Rows[row], row.Info.Name) end
    return true
end

function PlaythroughPage:Forget(note)
    local notes = self.Playthrough.Notes
    for i = #notes, 1, -1 do
        if notes[i] == note then table.remove(notes, i) end
    end
    for _, list in ipairs(self.Lists) do
        for _, kind in ipairs(list.Info) do
            if kind == note.Kind then FillList(self, list) end
        end
    end
    ListButtons(self)
    local picked = self.Picked == note and self.Playthrough.Main or self.Picked
    self.Picked = nil -- so it's shown as picked again
    self:Pick(picked)
end

function PlaythroughPage:Cancel()
    for row in pairs(self.Rows) do
        if row:Cancel() then return true end
    end
    return self.Card:Cancel()
end

return PlaythroughPage

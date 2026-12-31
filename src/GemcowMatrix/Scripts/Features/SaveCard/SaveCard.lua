--[[
    Save Card
    Shows one save: the tarot card of its difficulty at the left, and beside it the save's name and how it's going.
    While the mouse is on the tarot card, what that difficulty does shows there instead. It only draws. What's on it
    comes from somewhere else, such as PauseCard or SaveLook.

    - SaveCard.New(owner) is an empty one. card.Piece is what goes on the screen.
    - card:Draw(save) fills it, again each time something changed. It has to be on the screen by then. Save has:
      - Name, and Rows, which are for IconRow. With OnRename(name) the name can be changed (see NameLine), and Most is
        how many characters it can have.
      - Picture, the tarot card's, and maybe Does, which has the Name and Rows for what the difficulty does.
        Those rows are for DifficultyPanels.Rows, since they need their words.
      - IsLocked puts a small lock on the tarot card.
      - Buttons along the bottom, if any. Each has its Words, Icon and OnClick.
    - card:Change(save) is for another save of the same playthrough. Only the values that are different fade over to
      the new ones, and the tarot card if that's different. The name and the buttons stay, so nothing flickers.
    - It goes in the list for OwnButton.Watch, like a button.
    - card:Cancel() stops typing a new name. Gives back whether there was anything to stop.
    - card:IsTyping() is whether a new name is being typed.
    - SaveCard.Tarot(owner, save) is only the tarot card with its lock, for another kind of card. Gives back the part
      that notices the mouse too.
]]

local DifficultyPanels = require("Features.Difficulty.DifficultyPanels")
local FadeShow = require("Framework.FadeShow")
local IconRow = require("Features.SaveCard.IconRow")
local Icons = require("Framework.Icons")
local MouseOn = require("Framework.MouseOn")
local NameLine = require("Features.SaveCard.NameLine")
local OneLine = require("Framework.OneLine")
local OwnButton = require("Framework.OwnButton")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local Slide = require("Framework.Slide")
local Style = require("Framework.Style")

local SaveCard = {}
SaveCard.__index = SaveCard

local SIZE, SPACE, TEXT, COLOURS = Style.SaveCard, Style.Space, Style.Text, Style.Colour
local TAROT = SIZE.Tarot
local TOP = SPACE.Large
local SIDE_LEFT = SIZE.Edge + TAROT.Width + SPACE.Large
local SIDE_WIDTH = SIZE.Width - SIDE_LEFT - SIZE.Edge
local HEIGHT = TAROT.Height + TOP * 2 -- without buttons
local VALUE = { Text = TEXT.Large, Icon = Style.Icon.Medium }
local MOST_BIG = 6 -- rows that fit beside the tarot card. With more, their icons are smaller
local LOCK, LOCK_ICON = Style.Icon.Medium, "PadLock"
local LOCK_EDGES = { Top = SPACE.Small, Right = SPACE.Small }

function SaveCard.Tarot(owner, save)
    local layers, picture = Pieces.Plain("Overlay", owner), Pieces.Picture(owner, save.Picture, COLOURS.White)
    picture:SetVisibility(Pieces.VISIBLE)
    Pieces.Layer(layers, picture, Pieces.FILL, Pieces.FILL)
    if save.IsLocked then
        local lock, icon = Pieces.Plain("Overlay", owner), Pieces.Picture(owner, Icons.Path(LOCK_ICON), COLOURS.Icon)
        Pieces.Layer(lock, Pieces.Frame(owner), Pieces.FILL, Pieces.FILL)
        Pieces.Layer(lock, Pieces.InBox(owner, icon, Style.Icon.Small, Style.Icon.Small), Pieces.MIDDLE, Pieces.MIDDLE)
        lock:SetVisibility(Pieces.CLICK_THROUGH)
        Pieces.Layer(layers, Pieces.InBox(owner, lock, LOCK, LOCK), Pieces.RIGHT, Pieces.UP, LOCK_EDGES)
    end
    layers:SetVisibility(Pieces.ONLY_INSIDE)
    return layers, picture
end

-- What a row says, to tell if it's different from another one.
local function SaysOf(row)
    local words = { tostring(row.Value) }
    for _, one in ipairs(row.More or {}) do words[#words + 1] = SaysOf(one) end
    return table.concat(words, "\n")
end

-- Puts something on top of what's there already, and fades from one to the other. Gives back the new one's FadeShow.
local function SwapIn(space, piece, before)
    Pieces.Layer(space, piece, Pieces.LEFT, Pieces.UP)
    local shown = FadeShow.New(piece, Pieces.CLICK_THROUGH, before == nil, Style.Fade.Swap)
    if before then
        shown:Show(true)
        before:Away()
    end
    return shown
end

-- Each row has a space of its own, so one can change without the rest.
local function MakeValues(owner, rows)
    local list, spots = Pieces.Plain("VerticalBox", owner), {}
    local look = #rows > MOST_BIG and { Text = VALUE.Text, Icon = Style.Icon.Small } or VALUE
    for i, row in ipairs(rows) do
        local space = Pieces.Plain("Overlay", owner)
        spots[i] = { Space = space, Says = SaysOf(row), Shown = SwapIn(space, IconRow(owner, row, look)) }
        Place.Under(list, space, i > 1 and SPACE.Medium or 0)
    end
    return list, spots, look
end

-- Name is a piece that's already made.
local function MakeSide(owner, name, rows)
    local list = Pieces.Plain("VerticalBox", owner)
    Place.Under(list, name, 0)
    Place.Under(list, Panel.Line(owner), SPACE.Medium)
    Place.Under(list, rows, SPACE.Large)
    rows:SetVisibility(Pieces.CLICK_THROUGH)
    list:SetVisibility(Pieces.ONLY_INSIDE)
    return Pieces.InBox(owner, list, SIDE_WIDTH)
end

local function MakeButtons(owner, looks)
    local line, made = Pieces.Plain("HorizontalBox", owner), {}
    local width = (SIZE.Width - SIZE.Edge * 2 - SPACE.Large * (#looks - 1)) // #looks
    for i, look in ipairs(looks) do
        made[i] = OwnButton.Make(owner, { Words = look.Words, Icon = Icons.Path(look.Icon), Kind = "Window",
            Width = width, OnClick = look.OnClick })
        Pieces.NextInLine(line, made[i].Piece, i > 1 and SPACE.Large or 0)
    end
    line:SetVisibility(Pieces.ONLY_INSIDE)
    return line, made
end

function SaveCard.New(owner)
    local self = setmetatable({ Owner = owner, Buttons = {}, IsOver = false,
        Mouse = MouseOn.New() }, SaveCard)
    self.Piece = Pieces.Plain("SizeBox", owner)
    self.Piece:SetWidthOverride(SIZE.Width)
    self.Piece:SetVisibility(Pieces.ONLY_INSIDE)
    self.Swap = Slide.New(function(now)
        if not self.Does then return end
        self.About:SetRenderOpacity(1 - now.Does)
        self.Does:SetRenderOpacity(now.Does)
    end, { Does = 0 })
    return self
end

local function PutValues(self, rows)
    local list, spots, look = MakeValues(self.Owner, rows)
    self.Values, self.Spots, self.ValueLook = SwapIn(self.ValueSpace, list, self.Values), spots, look
end

-- Only the ones that are different, so the rest stay still. With more or fewer rows, they all move, so they all change.
local function ChangeValues(self, rows)
    if #rows ~= #self.Spots then return PutValues(self, rows) end
    for i, row in ipairs(rows) do
        local spot, says = self.Spots[i], SaysOf(row)
        if says ~= spot.Says then
            spot.Says, spot.Shown = says, SwapIn(spot.Space, IconRow(self.Owner, row, self.ValueLook), spot.Shown)
        end
    end
end

local function PutTarot(self, save)
    local before = self.TarotCard
    self.TarotCard, self.Picture = SaveCard.Tarot(self.Owner, save)
    self.TarotLook = { save.Picture, save.IsLocked }
    Pieces.Layer(self.TarotSpace, self.TarotCard, Pieces.FILL, Pieces.FILL)
    if not before then return end
    -- The one before stays until this one covers it, or what's behind them would show for a moment.
    local shown = FadeShow.New(self.TarotCard, Pieces.ONLY_INSIDE, false, Style.Fade.Swap)
    shown:Show(true, function() before:RemoveFromParent() end)
end

function SaveCard:Change(save)
    ChangeValues(self, save.Rows)
    if save.Picture ~= self.TarotLook[1] or save.IsLocked ~= self.TarotLook[2] then PutTarot(self, save) end
end

function SaveCard:Draw(save)
    local owner, hasButtons = self.Owner, save.Buttons and #save.Buttons > 0
    local panel, inside = Panel.Make(owner)
    self.TarotSpace, self.ValueSpace = Pieces.Plain("Overlay", owner), Pieces.Plain("Overlay", owner)
    self.TarotSpace:SetVisibility(Pieces.ONLY_INSIDE)
    self.TarotCard, self.Values = nil, nil
    PutTarot(self, save)
    PutValues(self, save.Rows)
    self.Name = NameLine.New(owner, { Name = save.Name, Width = SIDE_WIDTH, OnRename = save.OnRename,
        Most = save.Most })
    local about, does = MakeSide(owner, self.Name.Piece, self.ValueSpace), nil
    Place.At(inside, self.TarotSpace, SIZE.Edge, TOP, TAROT.Width, TAROT.Height)
    Place.At(inside, about, SIDE_LEFT, TOP)
    if save.Does then
        local rows = DifficultyPanels.Rows(owner, save.Does.Rows, SIDE_WIDTH, TEXT.Medium)
        does = MakeSide(owner, OneLine(owner, save.Does.Name, TEXT.Title, COLOURS.Icon, SIDE_WIDTH), rows)
        does:SetVisibility(Pieces.CLICK_THROUGH) -- it's over the name, which needs the mouse
        Place.At(inside, does, SIDE_LEFT, TOP)
    end
    local line, buttons = nil, {}
    if hasButtons then
        line, buttons = MakeButtons(owner, save.Buttons)
        Place.At(inside, line, SIZE.Edge, HEIGHT - SPACE.Small)
    end
    self.Piece:SetContent(panel)
    self.Piece:SetHeightOverride(hasButtons and SIZE.Height or HEIGHT)
    self.About, self.Does, self.Buttons = about, does, buttons
    self.Swap.Draw(self.Swap.Now)
end

-- The same as a button's (see OwnButton).
function SaveCard:Look(seconds)
    if not self.Picture then return false end
    local isOver = self.Does ~= nil and self.Mouse:Look(self.Picture)
    if isOver ~= self.IsOver then
        self.IsOver = isOver
        self.Swap:To({ Does = isOver and 1 or 0 }, isOver and Style.Fade.In or Style.Fade.Out)
    end
    self.Swap:Look(seconds)
    local clicked = self.Name:Look(seconds) and self.Name or nil
    for _, button in ipairs(self.Buttons) do
        if button:Look(seconds) then clicked = button end
    end
    self.OnClick = clicked and clicked.OnClick
    return clicked ~= nil
end

function SaveCard:Cancel() return self.Name ~= nil and self.Name:Cancel() end

function SaveCard:IsTyping() return self.Name ~= nil and self.Name.Typing ~= nil end

return SaveCard

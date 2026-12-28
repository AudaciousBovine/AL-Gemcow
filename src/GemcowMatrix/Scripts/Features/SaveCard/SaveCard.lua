--[[
    Save Card
    Shows one save: the tarot card of its difficulty at the left, and beside it the save's name and how it's going.
    While the mouse is on the tarot card, what that difficulty does shows there instead. It only draws. What's on it
    comes from somewhere else, such as PauseCard.

    - SaveCard.New(owner) is an empty one. card.Piece is what goes on the screen.
    - card:Draw(save) fills it, again each time something changed. It has to be on the screen by then. Save has:
      - Name, and Rows, which are for DifficultyPanels.Rows.
      - Picture, the tarot card's, and Does, which has the Name and Rows for what the difficulty does.
      - IsLocked puts a small lock on the tarot card.
      - Buttons along the bottom, if any. Each has its Words, Icon and OnClick.
    - It goes in the list for OwnButton.Watch, like a button.
]]

local DifficultyPanels = require("Features.Difficulty.DifficultyPanels")
local Icons = require("Framework.Icons")
local OwnButton = require("Framework.OwnButton")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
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
local LOCK, LOCK_ICON = Style.Icon.Medium, "PadLock"
local LOCK_EDGES = { Top = SPACE.Small, Right = SPACE.Small }

local function Put(inside, piece, x, y, width, height)
    local slot = inside:AddChildToCanvas(piece)
    slot:SetPosition({ X = x, Y = y })
    if width then slot:SetSize({ X = width, Y = height }) else slot:SetAutoSize(true) end
end

-- Gives back the whole thing, and the part that notices the mouse.
local function MakeTarot(owner, save)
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

local function MakeSide(owner, name, rows)
    local list = Pieces.Plain("VerticalBox", owner)
    local function Add(piece, top)
        list:AddChildToVerticalBox(piece):SetPadding({ Left = 0, Top = top, Right = 0, Bottom = 0 })
    end
    local title = Pieces.Words(owner, name, TEXT.Title, COLOURS.Icon)
    title.WrapTextAt = SIDE_WIDTH
    Add(title, 0)
    Add(Panel.Line(owner), SPACE.Medium)
    Add(DifficultyPanels.Rows(owner, rows, SIDE_WIDTH, TEXT.Medium), SPACE.Large)
    list:SetVisibility(Pieces.CLICK_THROUGH)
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
    local self = setmetatable({ Owner = owner, Buttons = {}, IsOver = false }, SaveCard)
    self.Piece = Pieces.Plain("SizeBox", owner)
    self.Piece:SetWidthOverride(SIZE.Width)
    self.Piece:SetVisibility(Pieces.ONLY_INSIDE)
    self.Swap = Slide.New(function(now)
        if not self.About then return end
        self.About:SetRenderOpacity(1 - now.Does)
        self.Does:SetRenderOpacity(now.Does)
    end, { Does = 0 })
    return self
end

function SaveCard:Draw(save)
    local owner, hasButtons = self.Owner, save.Buttons and #save.Buttons > 0
    local panel, inside = Panel.Make(owner)
    local tarot, picture = MakeTarot(owner, save)
    local about, does = MakeSide(owner, save.Name, save.Rows), MakeSide(owner, save.Does.Name, save.Does.Rows)
    Put(inside, tarot, SIZE.Edge, TOP, TAROT.Width, TAROT.Height)
    Put(inside, about, SIDE_LEFT, TOP)
    Put(inside, does, SIDE_LEFT, TOP)
    local line, buttons = nil, {}
    if hasButtons then
        line, buttons = MakeButtons(owner, save.Buttons)
        Put(inside, line, SIZE.Edge, HEIGHT - SPACE.Small)
    end
    self.Piece:SetContent(panel)
    self.Piece:SetHeightOverride(hasButtons and SIZE.Height or HEIGHT)
    self.Picture, self.About, self.Does, self.Buttons = picture, about, does, buttons
    self.Swap.Draw(self.Swap.Now)
end

-- The same as a button's (see OwnButton).
function SaveCard:Look(seconds)
    if not self.Picture then return false end
    local isOver = self.Picture:IsHovered()
    if isOver ~= self.IsOver then
        self.IsOver = isOver
        self.Swap:To({ Does = isOver and 1 or 0 }, isOver and Style.Fade.In or Style.Fade.Out)
    end
    self.Swap:Look(seconds)
    local clicked
    for _, button in ipairs(self.Buttons) do
        if button:Look(seconds) then clicked = button end
    end
    self.OnClick = clicked and clicked.OnClick
    return clicked ~= nil
end

return SaveCard

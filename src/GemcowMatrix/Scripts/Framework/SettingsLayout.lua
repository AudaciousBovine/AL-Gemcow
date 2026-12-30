--[[
    Settings Layout
    Where everything on our settings screen goes, and how big it is. SettingsScreen is what it does.

    - SettingsLayout.Make(screen, owner, look) puts together its tabs, title, subtab bar, page, info bar, Return
      button and language bar. Look is the same as for SettingsScreen.New.
    - SettingsLayout.FitInfo(screen) is for after the words in the info bar change.
    - SettingsLayout.FitNotice(screen) is the same for the red words above the page.
    - SettingsLayout.PlaceList(screen, list, row) puts a row's list of choices over everything else, under its button,
      or above it if there's no room.
]]

local FadeShow = require("Framework.FadeShow")
local LanguageBar = require("Framework.LanguageBar")
local OwnScroll = require("Framework.OwnScroll")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local ReturnButton = require("Framework.ReturnButton")
local Style = require("Framework.Style")
local TabList = require("Framework.TabList")

local SettingsLayout = {}

local SPACE, TAB, SQUARE = Style.Space, Style.Button.Tab, Style.Button.Square
local ROW, CONTROL = Style.Button.Row, Style.Button.Control
local TABS_SEEN, PAGE_WIDTH = 10, ROW.Width + SPACE.Medium * 2
local WIDTH = TAB.Width + SPACE.Small + PAGE_WIDTH
local PAGE_HEIGHT = TAB.Height * TABS_SEEN
local BAR_HEIGHT, INFO_HEIGHT = SQUARE.Height + SPACE.Medium * 2, 64
local INFO_TOP = PAGE_HEIGHT + SPACE.Small
local HEIGHT = INFO_TOP + INFO_HEIGHT
local UP = 24 -- above the middle of the screen, so it stays clear of the language bar
-- Where a list of choices goes, from the left: right under the middle of the rows' right column.
local LIST_LEFT = TAB.Width + SPACE.Small + SPACE.Medium + ROW.Width - ROW.Right - ROW.Reset.Width - SPACE.Small
    - (ROW.Column + CONTROL.Width) / 2
-- The space beside its words is for where its back fades out, and the space under it clears the title's diamond.
local NOTICE_HEIGHT, NOTICE_SIDE, NOTICE_UP = 56, 56, 24
local CENTRE, BOTTOM, LEFT_MIDDLE = Place.CENTRE, { X = 0.5, Y = 1.0 }, { X = 0.0, Y = 0.5 }
local CORNER = { X = 0.0, Y = 0.0 }
local TOP_RIGHT, BOTTOM_RIGHT = { X = 1.0, Y = 0.0 }, { X = 1.0, Y = 1.0 }
local TAKE_THE_REST = { Value = 1.0, SizeRule = 1 }

local Edges = Place.Edges

-- See-through, over the whole screen, so nothing behind it can be clicked.
local function BlockClicks(screen, owner)
    local block = Pieces.Block(owner, Style.Colour.Clear)
    block:SetVisibility(Pieces.VISIBLE)
    Place.Everywhere(screen.Screen.Canvas, block)
end

-- The top of a subtab's page, which doesn't scroll: its name, and a line. Beside the name is for its button, over the
-- rows' right column.
local function MakeTop(screen, owner)
    local column = Pieces.Plain("VerticalBox", owner)
    column:SetVisibility(Pieces.CLICK_THROUGH)
    screen.Subtitle = Pieces.Words(owner, "", Style.Text.Header, Style.Colour.Text)
    screen.Beside = Pieces.Plain("Overlay", owner)
    screen.Beside:SetVisibility(Pieces.ONLY_INSIDE)
    local space = Pieces.Plain("Overlay", owner)
    space:SetVisibility(Pieces.ONLY_INSIDE)
    Pieces.Layer(space, screen.Subtitle, Pieces.LEFT, Pieces.MIDDLE, Edges(SPACE.Medium + ROW.Start, 0, 0, 0))
    Pieces.Layer(space, Pieces.InBox(owner, screen.Beside, ROW.Column), Pieces.RIGHT, Pieces.MIDDLE,
        Edges(0, 0, SPACE.Medium + ROW.Right + ROW.Reset.Width + SPACE.Small, 0))
    column:AddChildToVerticalBox(space)
    column:AddChildToVerticalBox(Panel.Line(owner)):SetPadding(Edges(SPACE.Medium, ROW.Gap, SPACE.Medium, SPACE.Small))
    return column
end

-- The title, the bar of subtabs, and under them the page. Without the bar, the page takes its space. The title is the
-- tab's name, in its own strip, so it's always in the same place. Side is all of it, and Page is what's in the last.
local function MakePage(screen, owner)
    local both, column = Pieces.Plain("VerticalBox", owner), Pieces.Plain("VerticalBox", owner)
    local title, bar, page, inside
    title, screen.Title = Panel.Title(owner, "")
    bar, screen.BarInside = Panel.Make(owner, false)
    screen.Bar = Pieces.InBox(owner, bar, nil, BAR_HEIGHT)
    page, inside = Panel.Make(owner, false)
    both:AddChildToVerticalBox(title):SetPadding(Edges(0, 0, 0, SPACE.Small))
    both:AddChildToVerticalBox(screen.Bar):SetPadding(Edges(0, 0, 0, SPACE.Small))
    both:AddChildToVerticalBox(page):SetSize(TAKE_THE_REST)

    screen.Top = MakeTop(screen, owner)
    column:AddChildToVerticalBox(screen.Top)
    screen.Scroll, screen.Pages = OwnScroll.Make(owner), Pieces.Plain("VerticalBox", owner)
    local rest = column:AddChildToVerticalBox(screen.Scroll)
    rest:SetSize(TAKE_THE_REST)
    rest:SetPadding(Edges(SPACE.Medium, 0, SPACE.Medium - OwnScroll.WIDTH, SPACE.Medium)) -- its bar is beside the rows
    screen.Scroll:AddChild(screen.Pages)
    Place.Everywhere(inside, column, Edges(0, SPACE.Medium))
    screen.Side, screen.Page = both, column
    for _, piece in ipairs({ both, column, screen.Pages }) do piece:SetVisibility(Pieces.ONLY_INSIDE) end
    return both
end

local function MakeInfo(screen, owner)
    local panel, inside = Panel.Make(owner, false)
    screen.Info = Pieces.Words(owner, "", Style.Text.Medium, Style.Colour.Text)
    screen.Info.WrapTextAt = WIDTH - SPACE.Large * 2
    screen.Info:SetJustification(1) -- in the middle
    local space = Pieces.Plain("Overlay", owner)
    Pieces.Layer(space, screen.Info, Pieces.FILL, Pieces.MIDDLE, Edges(SPACE.Large, 0, SPACE.Large, 0))
    Place.Everywhere(inside, space)
    return panel
end

-- Smaller words in the info bar, but only when there are too many for it.
function SettingsLayout.FitInfo(screen)
    Pieces.UseOurFont(screen.Info, Style.Text.Medium)
    screen.Info:ForceLayoutPrepass() -- so the engine works out its size now
    if screen.Info:GetDesiredSize().Y > INFO_HEIGHT then Pieces.UseOurFont(screen.Info, Style.Text.Small) end
end

-- A few words in red on a small panel, above the page's top right corner. Hidden until there's something to say.
local function PutNotice(screen, owner, all)
    screen.Notice = Pieces.Words(owner, "", Style.Text.Header, Pieces.RED)
    local panel = Pieces.Plain("Overlay", owner)
    Panel.AddBack(panel, owner)
    Pieces.Layer(panel, screen.Notice, Pieces.MIDDLE, Pieces.MIDDLE)
    screen.NoticeSlot = Place.From(all, panel, TOP_RIGHT, BOTTOM_RIGHT, 0, -NOTICE_UP, 0, NOTICE_HEIGHT)
    screen.NoticeShown = FadeShow.New(panel, Pieces.CLICK_THROUGH, false)
end

-- As wide as its words. It has to be showing, for the engine to know how wide they are.
function SettingsLayout.FitNotice(screen)
    screen.Notice:ForceLayoutPrepass()
    local width = math.ceil(screen.Notice:GetDesiredSize().X) + NOTICE_SIDE * 2
    screen.NoticeSlot:SetSize({ X = width, Y = NOTICE_HEIGHT })
end

-- Everything goes on this, in the middle of the screen.
local function MakeMiddle(screen, owner)
    local all = Pieces.Plain("CanvasPanel", owner)
    all:SetVisibility(Pieces.ONLY_INSIDE)
    Place.From(screen.Screen.Canvas, all, CENTRE, CENTRE, 0, -UP, WIDTH, HEIGHT)
    return all
end

-- Under the left end of the info bar, level with the language bar.
local function PutReturn(screen, piece)
    Place.From(screen.Screen.Canvas, piece, BOTTOM, LEFT_MIDDLE, -WIDTH / 2, -LanguageBar.MIDDLE, SQUARE.Width,
        SQUARE.Height)
end

function SettingsLayout.Make(screen, owner, look)
    BlockClicks(screen, owner)
    local all = MakeMiddle(screen, owner)
    local function Put(piece, ...) Place.At(all, piece, ...) end

    screen.TabList = TabList.New(owner, look.Tabs, function(place) screen:Pick(place) end, look.IsLeft, PAGE_HEIGHT)
    for i, button in ipairs(screen.TabList.Buttons) do screen.Buttons[i] = button end
    Put(screen.TabList.Piece, -OwnScroll.WIDTH, 0, OwnScroll.WIDTH + TAB.Width, PAGE_HEIGHT) -- its bar is outside
    Put(MakePage(screen, owner), TAB.Width + SPACE.Small, 0, PAGE_WIDTH, PAGE_HEIGHT)
    Put(MakeInfo(screen, owner), 0, INFO_TOP, WIDTH, INFO_HEIGHT)
    PutNotice(screen, owner, all)
    local back = ReturnButton(owner, look.ReturnWords, look.OnReturn)
    screen.Buttons[#screen.Buttons + 1] = back
    PutReturn(screen, back.Piece)
    screen.Buttons[#screen.Buttons + 1] = LanguageBar.New(owner, screen.Screen.Canvas, { OnPicked = look.OnLanguage,
        Hold = function(cancel) screen:Hold(cancel) end })
end

-- How far down the middle of a row is. Worked out from what's above it, since the engine won't tell a script.
local function MiddleOf(screen, row)
    local made = screen.Made[screen.Place]
    local top = Panel.TITLE_HEIGHT + SPACE.Small + SPACE.Medium - screen.Scroll:GetScrollOffset()
    if made.Line then top = top + BAR_HEIGHT + SPACE.Small + screen.Top:GetDesiredSize().Y end
    for _, other in ipairs(made.All[made.Section]) do
        local height = other.Piece:GetDesiredSize().Y
        if other == row then return top + height / 2 end
        top = top + height + ROW.Gap
    end
    error("that row isn't on this page")
end

function SettingsLayout.PlaceList(screen, list, row)
    Place.Everywhere(screen.Screen.Canvas, list.Behind)
    local slot = Place.From(screen.Screen.Canvas, list.Piece, CENTRE, CORNER, 0, 0, CONTROL.Width, 1)
    function list.Place()
        local height = list:Fit()
        local away = row.Control:Tall() / 2 + SPACE.Small / 2
        local middle = MiddleOf(screen, row)
        local top = middle + away
        if top + height > HEIGHT then top = math.max(0, middle - away - height) end
        slot:SetPosition({ X = LIST_LEFT - WIDTH / 2, Y = top - HEIGHT / 2 - UP })
        slot:SetSize({ X = CONTROL.Width, Y = height })
    end
    list.Place()
end

return SettingsLayout

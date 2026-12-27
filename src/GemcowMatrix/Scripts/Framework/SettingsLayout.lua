--[[
    Settings Layout
    Where everything on our settings screen goes, and how big it is. SettingsScreen is what it does.

    - SettingsLayout.Make(screen, owner, look) puts together its tabs, title, subtab bar, page, info bar, Return
      button and language bar. Look is the same as for SettingsScreen.New.
    - SettingsLayout.FitInfo(screen) is for after the words in the info bar change.
    - SettingsLayout.PlaceList(screen, list, row) puts a row's list of choices over everything else, under its button,
      or above it if there's no room.
]]

local LanguageBar = require("Framework.LanguageBar")
local OwnButton = require("Framework.OwnButton")
local OwnScroll = require("Framework.OwnScroll")
local OwnTooltip = require("Framework.OwnTooltip")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")
local TabList = require("Framework.TabList")

local SettingsLayout = {}

local SPACE, TAB, SQUARE = Style.Space, Style.Button.Tab, Style.Button.Square
local ROW, CONTROL = Style.Button.Row, Style.Button.Control
local TABS_SEEN, PAGE_WIDTH = 10, ROW.Width + SPACE.Medium * 2
local WIDTH = TAB.Width + SPACE.Small + PAGE_WIDTH
local PAGE_HEIGHT = TAB.Height * TABS_SEEN
local TITLE_HEIGHT, BAR_HEIGHT, INFO_HEIGHT = 64, SQUARE.Height + SPACE.Medium * 2, 64
local INFO_TOP = PAGE_HEIGHT + SPACE.Small
local HEIGHT = INFO_TOP + INFO_HEIGHT
local UP = 24 -- above the middle of the screen, so it stays clear of the language bar
-- Where a list of choices goes, from the left: right under the middle of the rows' right column.
local LIST_LEFT = TAB.Width + SPACE.Small + SPACE.Medium + ROW.Width - ROW.Right - ROW.Reset.Width - SPACE.Small
    - (ROW.Column + CONTROL.Width) / 2
local RETURN_ICON = "/Game/AGCMC/UIMisc/Texture/T_ReturnIcon"
local NOTICE_HEIGHT = 40
local CENTRE, BOTTOM = { X = 0.5, Y = 0.5 }, { X = 0.5, Y = 1.0 }
local EVERYWHERE = { Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 1.0, Y = 1.0 } }
local TAKE_THE_REST = { Value = 1.0, SizeRule = 1 }

local function Edges(left, top, right, bottom) return { Left = left, Top = top, Right = right, Bottom = bottom } end

-- See-through, over the whole screen, so nothing behind it can be clicked.
local function BlockClicks(screen, owner)
    local block = Pieces.Block(owner, Style.Colour.Clear)
    block:SetVisibility(Pieces.VISIBLE)
    local slot = screen.Screen.Canvas:AddChildToCanvas(block)
    slot:SetAnchors(EVERYWHERE)
    slot:SetOffsets(Edges(0, 0, 0, 0))
end

-- The tab's name, in its own strip above everything else on the right, so it's always in the same place.
local function MakeTitle(screen, owner)
    local panel, inside = Panel.Make(owner, true)
    screen.Title = Pieces.Words(owner, "", Style.Text.Title, Style.Colour.Text)
    local space = Pieces.Plain("Overlay", owner)
    Pieces.Layer(space, screen.Title, Pieces.MIDDLE, Pieces.MIDDLE)
    local slot = inside:AddChildToCanvas(space)
    slot:SetAnchors(EVERYWHERE)
    slot:SetOffsets(Edges(0, 0, 0, 0))
    return Pieces.InBox(owner, panel, nil, TITLE_HEIGHT)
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

-- The title, the bar of subtabs, and under them the page. Without the bar, the page takes its space.
local function MakePage(screen, owner)
    local both, column = Pieces.Plain("VerticalBox", owner), Pieces.Plain("VerticalBox", owner)
    local bar, page, inside
    bar, screen.BarInside = Panel.Make(owner, false)
    screen.Bar = Pieces.InBox(owner, bar, nil, BAR_HEIGHT)
    page, inside = Panel.Make(owner, false)
    both:AddChildToVerticalBox(MakeTitle(screen, owner)):SetPadding(Edges(0, 0, 0, SPACE.Small))
    both:AddChildToVerticalBox(screen.Bar):SetPadding(Edges(0, 0, 0, SPACE.Small))
    both:AddChildToVerticalBox(page):SetSize(TAKE_THE_REST)

    screen.Top = MakeTop(screen, owner)
    column:AddChildToVerticalBox(screen.Top)
    screen.Scroll, screen.Pages = OwnScroll.Make(owner), Pieces.Plain("VerticalBox", owner)
    local rest = column:AddChildToVerticalBox(screen.Scroll)
    rest:SetSize(TAKE_THE_REST)
    rest:SetPadding(Edges(SPACE.Medium, 0, SPACE.Medium - OwnScroll.WIDTH, SPACE.Medium)) -- its bar is beside the rows
    screen.Scroll:AddChild(screen.Pages)
    local slot = inside:AddChildToCanvas(column)
    slot:SetAnchors(EVERYWHERE)
    slot:SetOffsets(Edges(0, SPACE.Medium, 0, 0))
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
    local slot = inside:AddChildToCanvas(space)
    slot:SetAnchors(EVERYWHERE)
    slot:SetOffsets(Edges(0, 0, 0, 0))
    return panel
end

-- Smaller words in the info bar, but only when there are too many for it.
function SettingsLayout.FitInfo(screen)
    Pieces.UseOurFont(screen.Info, Style.Text.Medium)
    screen.Info:ForceLayoutPrepass() -- so the engine works out its size now
    if screen.Info:GetDesiredSize().Y > INFO_HEIGHT then Pieces.UseOurFont(screen.Info, Style.Text.Small) end
end

-- A few words in red above the page's top right corner.
local function MakeNotice(screen, owner)
    screen.Notice = Pieces.Words(owner, "", Style.Text.Large, Pieces.RED)
    local space = Pieces.Plain("Overlay", owner)
    Pieces.Layer(space, screen.Notice, Pieces.RIGHT, Pieces.UP)
    space:SetVisibility(Pieces.CLICK_THROUGH)
    return space
end

-- Everything goes on this, in the middle of the screen.
local function MakeMiddle(screen, owner)
    local all = Pieces.Plain("CanvasPanel", owner)
    all:SetVisibility(Pieces.ONLY_INSIDE)
    local slot = screen.Screen.Canvas:AddChildToCanvas(all)
    slot:SetAnchors({ Minimum = CENTRE, Maximum = CENTRE })
    slot:SetAlignment(CENTRE)
    slot:SetPosition({ X = 0, Y = -UP })
    slot:SetSize({ X = WIDTH, Y = HEIGHT })
    return all
end

-- Under the left end of the info bar, level with the language bar.
local function PutReturn(screen, piece)
    local slot = screen.Screen.Canvas:AddChildToCanvas(piece)
    slot:SetAnchors({ Minimum = BOTTOM, Maximum = BOTTOM })
    slot:SetAlignment({ X = 0.0, Y = 0.5 })
    slot:SetPosition({ X = -WIDTH / 2, Y = -LanguageBar.MIDDLE })
    slot:SetSize({ X = SQUARE.Width, Y = SQUARE.Height })
end

function SettingsLayout.Make(screen, owner, look)
    BlockClicks(screen, owner)
    local all = MakeMiddle(screen, owner)
    local function Put(piece, left, top, width, height)
        local place = all:AddChildToCanvas(piece)
        place:SetPosition({ X = left, Y = top })
        place:SetSize({ X = width, Y = height })
    end

    screen.TabList = TabList.New(owner, look.Tabs, function(place) screen:Pick(place) end, look.IsLeft, PAGE_HEIGHT)
    for i, button in ipairs(screen.TabList.Buttons) do screen.Buttons[i] = button end
    Put(screen.TabList.Piece, -OwnScroll.WIDTH, 0, OwnScroll.WIDTH + TAB.Width, PAGE_HEIGHT) -- its bar is outside
    Put(MakePage(screen, owner), TAB.Width + SPACE.Small, 0, PAGE_WIDTH, PAGE_HEIGHT)
    Put(MakeInfo(screen, owner), 0, INFO_TOP, WIDTH, INFO_HEIGHT)
    Put(MakeNotice(screen, owner), TAB.Width + SPACE.Small, -NOTICE_HEIGHT, PAGE_WIDTH, NOTICE_HEIGHT)
    local back = OwnButton.Make(owner, { Icon = RETURN_ICON, Kind = "Square", Back = "Frame", OnClick = look.OnReturn })
    if look.ReturnWords then OwnTooltip.Add(owner, back.Button, look.ReturnWords) end
    screen.Buttons[#screen.Buttons + 1] = back
    PutReturn(screen, back.Piece)
    screen.Buttons[#screen.Buttons + 1] = LanguageBar.New(owner, screen.Screen.Canvas, { OnPicked = look.OnLanguage,
        Hold = function(cancel) screen:Hold(cancel) end })
end

-- How far down the middle of a row is. Worked out from what's above it, since the engine won't tell a script.
local function MiddleOf(screen, row)
    local made = screen.Made[screen.Place]
    local top = TITLE_HEIGHT + SPACE.Small + SPACE.Medium - screen.Scroll:GetScrollOffset()
    if made.Line then top = top + BAR_HEIGHT + SPACE.Small + screen.Top:GetDesiredSize().Y end
    for _, other in ipairs(made.All[made.Section]) do
        local height = other.Piece:GetDesiredSize().Y
        if other == row then return top + height / 2 end
        top = top + height + ROW.Gap
    end
    error("that row isn't on this page")
end

function SettingsLayout.PlaceList(screen, list, row)
    local behind = screen.Screen.Canvas:AddChildToCanvas(list.Behind)
    behind:SetAnchors(EVERYWHERE)
    behind:SetOffsets(Edges(0, 0, 0, 0))
    local slot = screen.Screen.Canvas:AddChildToCanvas(list.Piece)
    slot:SetAnchors({ Minimum = CENTRE, Maximum = CENTRE })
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

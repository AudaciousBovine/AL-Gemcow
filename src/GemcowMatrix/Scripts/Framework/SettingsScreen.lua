--[[
    Settings Screen
    A screen for settings: tabs down the left, a page on the right with a bar of subtabs, a bar along the bottom that
    explains things, and a button to go back. It doesn't know what the settings are.

    - SettingsScreen.New(player, look, attempt) puts one up. Look has its Layer, OnReturn, ReturnWords and Tabs, and
      the Window behind it that Escape closes, by its full name. Each
      tab has a Name, maybe an Icon, and Sections. Each section has a Name, an Icon, and Fill(add, owner), which
      runs the first time it's shown. It makes the page's rows with SettingRow, and calls add(row) for each.
    - Each section is a subtab. A tab with only one has no bar and no subtab name, and its page gets
      that space.
    - screen:Explain(words) changes what's in the bar along the bottom. Rows do it when the mouse goes on them.
    - screen:Hold(cancel) gives Escape to something on it, such as a list, which runs cancel. Without one, it goes back.
    - screen:Close() fades it out.
]]

local EscapeGuard = require("Framework.EscapeGuard")
local OwnButton = require("Framework.OwnButton")
local OwnDropdown = require("Framework.OwnDropdown")
local OwnScreen = require("Framework.OwnScreen")
local OwnScroll = require("Framework.OwnScroll")
local OwnTooltip = require("Framework.OwnTooltip")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")
local TabList = require("Framework.TabList")

local SettingsScreen = {}
SettingsScreen.__index = SettingsScreen

local SPACE, TAB, SQUARE = Style.Space, Style.Button.Tab, Style.Button.Square
local ROW, CONTROL = Style.Button.Row, Style.Button.Control
local TABS_SEEN, PAGE_WIDTH = 8, 860
local WIDTH = TAB.Width + SPACE.Small + PAGE_WIDTH
local PAGE_HEIGHT = TAB.Height * TABS_SEEN
local BAR_HEIGHT = SQUARE.Height + SPACE.Medium * 2 -- the subtab bar, and the one along the bottom
local INFO_TOP = PAGE_HEIGHT + SPACE.Small
local HEIGHT = INFO_TOP + BAR_HEIGHT
-- Where a list of choices goes, from the left: right under the middle of the rows' right column.
local LIST_LEFT = TAB.Width + SPACE.Small + SPACE.Medium + ROW.Width - ROW.Right - ROW.Reset.Width - SPACE.Small
    - (ROW.Column + CONTROL.Width) / 2
local RETURN_ICON, RETURN_GAP = "/Game/AGCMC/UIMisc/Texture/T_ReturnIcon", 40
local CENTRE = { X = 0.5, Y = 0.5 }
local EVERYWHERE = { Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 1.0, Y = 1.0 } }
local TAKE_THE_REST = { Value = 1.0, SizeRule = 1 }

local function Edges(left, top, right, bottom) return { Left = left, Top = top, Right = right, Bottom = bottom } end

local function Show(piece, isShown) piece:SetVisibility(isShown and Pieces.ONLY_INSIDE or Pieces.HIDDEN) end

-- See-through, over the whole screen, so nothing behind it can be clicked.
local function BlockClicks(screen, owner)
    local block = Pieces.Block(owner, Style.Colour.Clear)
    block:SetVisibility(Pieces.VISIBLE)
    local slot = screen.Canvas:AddChildToCanvas(block)
    slot:SetAnchors(EVERYWHERE)
    slot:SetOffsets(Edges(0, 0, 0, 0))
end

-- The top of the page, which doesn't scroll: the tab's name in the middle, the subtab's at the left, and a line.
local function MakeTop(self, owner)
    local column = Pieces.Plain("VerticalBox", owner)
    column:SetVisibility(Pieces.CLICK_THROUGH)
    self.Title = Pieces.Words(owner, "", Style.Text.Title, Style.Colour.Text)
    self.Subtitle = Pieces.Words(owner, "", Style.Text.Header, Style.Colour.Text)
    local title = column:AddChildToVerticalBox(self.Title)
    title:SetHorizontalAlignment(Pieces.MIDDLE)
    title:SetPadding(Edges(0, SPACE.Medium, 0, 0))
    column:AddChildToVerticalBox(self.Subtitle):SetPadding(Edges(SPACE.Medium + ROW.Start, 0, 0, 0))
    column:AddChildToVerticalBox(Panel.Line(owner)):SetPadding(Edges(SPACE.Medium, SPACE.Small, SPACE.Medium,
        SPACE.Medium))
    return column
end

-- The bar of subtabs, and under it the page. Without the bar, the page takes its space.
local function MakePage(self, owner)
    local both, column = Pieces.Plain("VerticalBox", owner), Pieces.Plain("VerticalBox", owner)
    local bar, page, inside
    bar, self.BarInside = Panel.Make(owner, false)
    self.Bar = Pieces.InBox(owner, bar, nil, BAR_HEIGHT)
    page, inside = Panel.Make(owner, true)
    both:AddChildToVerticalBox(self.Bar):SetPadding(Edges(0, 0, 0, SPACE.Small))
    both:AddChildToVerticalBox(page):SetSize(TAKE_THE_REST)

    self.Top = MakeTop(self, owner)
    column:AddChildToVerticalBox(self.Top)
    self.Scroll, self.Pages = OwnScroll.Make(owner), Pieces.Plain("VerticalBox", owner)
    local rest = column:AddChildToVerticalBox(self.Scroll)
    rest:SetSize(TAKE_THE_REST)
    rest:SetPadding(Edges(SPACE.Medium, 0, SPACE.Medium - OwnScroll.WIDTH, SPACE.Medium)) -- its bar is beside the rows
    self.Scroll:AddChild(self.Pages)
    local slot = inside:AddChildToCanvas(column)
    slot:SetAnchors(EVERYWHERE)
    slot:SetOffsets(Edges(0, 0, 0, 0))
    for _, piece in ipairs({ both, column, self.Pages }) do piece:SetVisibility(Pieces.ONLY_INSIDE) end
    return both
end

local function MakeInfo(self, owner)
    local panel, inside = Panel.Make(owner, false)
    self.Info = Pieces.Words(owner, "", Style.Text.Medium, Style.Colour.Text)
    self.Info:SetAutoWrapText(true)
    self.Info:SetJustification(1) -- in the middle
    local space = Pieces.Plain("Overlay", owner)
    Pieces.Layer(space, self.Info, Pieces.FILL, Pieces.MIDDLE, Edges(SPACE.Large, 0, SPACE.Large, 0))
    local slot = inside:AddChildToCanvas(space)
    slot:SetAnchors(EVERYWHERE)
    slot:SetOffsets(Edges(0, 0, 0, 0))
    return panel
end

function SettingsScreen.New(player, look, attempt)
    local self = setmetatable({ Tabs = look.Tabs, Made = {}, Buttons = {}, Attempt = attempt }, SettingsScreen)
    self.Screen = OwnScreen.New(player, look.Layer)
    local owner = self.Screen:Holder()
    BlockClicks(self.Screen, owner)
    self.Guard = EscapeGuard.New(owner, self.Screen.Canvas, look.Window)
    local all = Pieces.Plain("CanvasPanel", owner)
    all:SetVisibility(Pieces.ONLY_INSIDE)
    local slot = self.Screen.Canvas:AddChildToCanvas(all)
    slot:SetAnchors({ Minimum = CENTRE, Maximum = CENTRE })
    slot:SetAlignment(CENTRE)
    slot:SetSize({ X = WIDTH, Y = HEIGHT })
    local function Put(piece, left, top, width, height)
        local place = all:AddChildToCanvas(piece)
        place:SetPosition({ X = left, Y = top })
        place:SetSize({ X = width, Y = height })
    end

    self.TabList = TabList.New(owner, look.Tabs, function(place) self:Pick(place) end)
    for i, button in ipairs(self.TabList.Buttons) do self.Buttons[i] = button end
    Put(self.TabList.Piece, -OwnScroll.WIDTH, 0, OwnScroll.WIDTH + TAB.Width, PAGE_HEIGHT) -- its bar is outside
    Put(MakePage(self, owner), TAB.Width + SPACE.Small, 0, PAGE_WIDTH, PAGE_HEIGHT)
    Put(MakeInfo(self, owner), 0, INFO_TOP, WIDTH, BAR_HEIGHT)
    local back = OwnButton.Make(owner, { Icon = RETURN_ICON, Kind = "Square", Back = "Frame", OnClick = look.OnReturn })
    if look.ReturnWords then OwnTooltip.Add(owner, back.Button, look.ReturnWords) end
    self.Buttons[#self.Buttons + 1] = back
    Put(back.Piece, -RETURN_GAP - SQUARE.Width, INFO_TOP + SPACE.Medium, SQUARE.Width, SQUARE.Height)

    self.Buttons[#self.Buttons + 1] = self:Rows()
    self:Pick(1)
    OwnButton.Watch(owner, self.Buttons, player, attempt, function() self:Close() end)
    return self
end

-- Stands in for all the rows, so only the ones on the page that's showing get looked at.
function SettingsScreen:Rows()
    local rows = {}
    function rows.Look(_, seconds)
        local clicked
        if self.Cancel and self.Guard:WasPressed() then self.Cancel() end
        if self.List then
            self.Opener:Draw(true, true, seconds) -- stays pressed in
            clicked = self.List:Look(seconds)
            if self.List.IsDone then self:CloseList() end
        else
            local made = self.Made[self.Place]
            for _, row in ipairs(made.Rows[made.Section]) do
                local isClicked, isNew = row:Look(seconds)
                clicked = isClicked or clicked
                if isNew then self:Explain(row.Explain) end
            end
        end
        rows.OnClick = clicked and clicked.OnClick
        return clicked ~= nil
    end
    return rows
end

-- How far down the middle of a row is. Worked out from what's above it, since the engine won't tell a script.
local function MiddleOf(self, row)
    local made = self.Made[self.Place]
    local top = (made.Line and BAR_HEIGHT + SPACE.Small or 0) + self.Top:GetDesiredSize().Y
        - self.Scroll:GetScrollOffset()
    for _, other in ipairs(made.All[made.Section]) do
        local height = other.Piece:GetDesiredSize().Y
        if other == row then return top + height / 2 end
        top = top + height + SPACE.Small
    end
    error("that row isn't on this page")
end

-- Shows a row's choices over everything else, under its button, or above it if there's no room.
function SettingsScreen:OpenList(row, look)
    self:CloseList()
    local list = OwnDropdown.List(self.Screen:Holder(), look)
    local behind = self.Screen.Canvas:AddChildToCanvas(list.Behind)
    behind:SetAnchors(EVERYWHERE)
    behind:SetOffsets(Edges(0, 0, 0, 0))
    local slot = self.Screen.Canvas:AddChildToCanvas(list.Piece)
    local height = list:Fit()
    local away = row.Control:Tall() / 2 + SPACE.Small / 2
    local middle = MiddleOf(self, row)
    local top = middle + away
    if top + height > HEIGHT then top = math.max(0, middle - away - height) end
    slot:SetAnchors({ Minimum = CENTRE, Maximum = CENTRE })
    slot:SetPosition({ X = LIST_LEFT - WIDTH / 2, Y = top - HEIGHT / 2 })
    slot:SetSize({ X = CONTROL.Width, Y = height })
    self.List, self.Opener = list, row.Control.Button
    self:Hold(function() self:CloseList() end)
end

function SettingsScreen:CloseList()
    if not self.List then return end
    self.List.Behind:RemoveFromParent()
    self.List.Piece:RemoveFromParent()
    self.List = nil
    self:Hold(nil)
end

function SettingsScreen:Hold(cancel)
    self.Cancel = cancel
    self.Guard:Block(cancel ~= nil)
end

-- A tab's subtabs, the first time it's picked.
local function MakeTab(self, place)
    local owner, made = self.Screen:Holder(), { Sections = {}, Rows = {}, All = {}, Subtabs = {}, Section = 1 }
    local sections = self.Tabs[place].Sections
    if #sections > 1 then
        made.Line = Pieces.Plain("HorizontalBox", owner)
        for i, section in ipairs(sections) do
            local button = OwnButton.Make(owner, { Icon = section.Icon, Kind = "Square",
                OnClick = function() self:PickSection(i) end })
            OwnTooltip.Add(owner, button.Button, section.Name)
            Pieces.NextInLine(made.Line, button.Piece, i > 1 and SPACE.Small or 0)
            made.Subtabs[i], self.Buttons[#self.Buttons + 1] = button, button
        end
        local slot = self.BarInside:AddChildToCanvas(made.Line)
        slot:SetPosition({ X = SPACE.Medium, Y = SPACE.Medium })
        slot:SetAutoSize(true)
    end
    self.Made[place] = made
    return made
end

function SettingsScreen:Pick(place)
    if place == self.Place then return end
    local old = self.Made[self.Place]
    if old then
        if old.Line then Show(old.Line, false) end
        Show(old.Sections[old.Section], false)
    end
    self.Place = place
    local made = self.Made[place] or MakeTab(self, place)
    self.TabList:Pick(place)
    self.Title:SetText(FText(self.Tabs[place].Name))
    Show(self.Bar, made.Line ~= nil)
    Show(self.Subtitle, made.Line ~= nil)
    if made.Line then Show(made.Line, true) end
    self:PickSection(made.Section)
end

-- What's on a subtab's page, the first time it's shown.
local function MakePageOf(self, made, number, section)
    local owner, rows, all = self.Screen:Holder(), {}, {}
    local page = Pieces.Plain("VerticalBox", owner)
    self.Pages:AddChildToVerticalBox(page)
    made.Sections[number], made.Rows[number], made.All[number] = page, rows, all
    local function Add(row)
        local slot = page:AddChildToVerticalBox(row.Piece)
        slot:SetHorizontalAlignment(Pieces.LEFT)
        slot:SetPadding(Edges(0, #all > 0 and SPACE.Small or 0, 0, 0))
        all[#all + 1] = row
        if not row.Look then return end
        rows[#rows + 1], row.Screen = row, self
        row:Fit()
    end
    self.Attempt("Filling " .. section.Name, function() section.Fill(Add, owner) end)
end

function SettingsScreen:PickSection(number)
    local made, section = self.Made[self.Place], self.Tabs[self.Place].Sections[number]
    local old = made.Sections[made.Section]
    if old then Show(old, false) end
    made.Section = number
    for i, button in ipairs(made.Subtabs) do button:Pick(i == number) end
    self.Subtitle:SetText(FText(section.Name))
    self:Explain("") -- the last one was about another page
    if not made.Sections[number] then MakePageOf(self, made, number, section) end
    Show(made.Sections[number], true)
    self.Scroll:SetScrollOffset(0.0) -- back to the top
end

function SettingsScreen:Explain(words) self.Info:SetText(FText(words)) end

function SettingsScreen:Close()
    self.Guard:Release()
    self.Screen:Close()
end

return SettingsScreen

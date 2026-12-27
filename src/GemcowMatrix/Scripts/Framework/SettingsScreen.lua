--[[
    Settings Screen
    A screen for settings: tabs down the left, a page on the right with a bar of subtabs, a bar along the bottom that
    explains things, and a button to go back. It doesn't know what the settings are. SettingsLayout is where everything
    goes.

    - SettingsScreen.New(player, look, attempt) puts one up. Look has its Layer, OnReturn, ReturnWords and Tabs, and the
      Window behind it that Escape closes, by its full name. Each tab has a Name, maybe an Icon, and Sections. Each
      section has a Name, an Icon, and Fill(add, owner), which runs the first time it's shown. It makes the page's rows
      with SettingRow, and calls add(row) for each. A tab that only opens something else has OnClick instead.
    - Look can also have OnLanguage, for when the language is changed, and Place and Section, to start on another page.
      IsLeft puts the tabs' icons and names at the left side.
    - Each section is a subtab. A tab with only one has no bar and no subtab name, and its page gets that space.
    - screen:Explain(words) changes what's in the bar along the bottom. Rows do it when the mouse goes on them.
    - screen:MarkTab(place, isRed) makes a tab red, and screen:SetNotice(words) puts some in red above the page.
    - screen:EnableSubtab(place, number, isOn) greys one out, or undoes that. A section that starts that way has IsOff.
    - screen:Hold(cancel) gives Escape to something on it, such as a list, which runs cancel. Without one, it goes back.
    - screen:Close() fades it out.
]]

local EscapeGuard = require("Framework.EscapeGuard")
local OwnButton = require("Framework.OwnButton")
local OwnDropdown = require("Framework.OwnDropdown")
local OwnScreen = require("Framework.OwnScreen")
local OwnTooltip = require("Framework.OwnTooltip")
local Pieces = require("Framework.Pieces")
local SettingsLayout = require("Framework.SettingsLayout")
local Style = require("Framework.Style")

local SettingsScreen = {}
SettingsScreen.__index = SettingsScreen

local SPACE = Style.Space

local function Edges(left, top, right, bottom) return { Left = left, Top = top, Right = right, Bottom = bottom } end

local function Show(piece, isShown) piece:SetVisibility(isShown and Pieces.ONLY_INSIDE or Pieces.HIDDEN) end

function SettingsScreen.New(player, look, attempt)
    local self = setmetatable({ Tabs = look.Tabs, Made = {}, Buttons = {}, Attempt = attempt }, SettingsScreen)
    self.Screen = OwnScreen.New(player, look.Layer)
    local owner = self.Screen:Holder()
    local worked, problem = pcall(function()
        SettingsLayout.Make(self, owner, look)
        self.Guard = EscapeGuard.New(owner, self.Screen.Canvas, look.Window)
        self.Buttons[#self.Buttons + 1] = self:Rows()
        self:Pick(look.Place or 1)
        if look.Section then self:PickSection(look.Section) end
    end)
    if not worked then -- half of one would only be in the way
        self.Screen:Close()
        error(problem, 0)
    end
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
            local made, isOnRow = self.Made[self.Place], false
            for _, row in ipairs(made.Rows[made.Section]) do
                local isClicked, isNew = row:Look(seconds)
                clicked = isClicked or clicked
                if isNew then self:Explain(row.Explain) end
                isOnRow = isOnRow or row.WasOver
            end
            self:Rest(isOnRow, seconds)
        end
        rows.OnClick = clicked and clicked.OnClick
        return clicked ~= nil
    end
    return rows
end

-- Shows a row's choices over everything else, under its button, or above it if there's no room.
function SettingsScreen:OpenList(row, look)
    self:CloseList()
    local list = OwnDropdown.List(self.Screen:Holder(), look)
    SettingsLayout.PlaceList(self, list, row)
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

-- Empties the bar along the bottom once the mouse has been off the rows for a moment, so not between two of them.
function SettingsScreen:Rest(isOnRow, seconds)
    self.OffRows = isOnRow and 0 or self.OffRows and self.OffRows + seconds
    if self.OffRows and self.OffRows >= Style.Fade.Beat then self:Explain("") end
end

-- A tab's subtabs, the first time it's picked.
local function MakeTab(self, place)
    local owner, made = self.Screen:Holder(), { Sections = {}, Rows = {}, All = {}, Subtabs = {}, Section = 1 }
    local sections = self.Tabs[place].Sections
    if #sections > 1 then
        made.Line = Pieces.Plain("HorizontalBox", owner)
        for i, section in ipairs(sections) do
            local icon = type(section.Icon) == "function" and section.Icon() or section.Icon
            local button = OwnButton.Make(owner, { Icon = icon, Kind = "Square",
                OnClick = function() self:PickSection(i) end })
            OwnTooltip.Add(owner, button.Button, section.Name)
            if section.IsOff then button:Enable(false) end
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
    if self.Tabs[place].OnClick then return self.Tabs[place].OnClick() end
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

-- The tab and subtab that are showing.
function SettingsScreen:Where() return self.Place, self.Made[self.Place].Section end

function SettingsScreen:Explain(words)
    self.OffRows = nil
    self.Info:SetText(FText(words))
end

function SettingsScreen:SetNotice(words) self.Notice:SetText(FText(words)) end

function SettingsScreen:EnableSubtab(place, number, isOn)
    self.Tabs[place].Sections[number].IsOff = not isOn
    local made = self.Made[place]
    if made and made.Subtabs[number] then made.Subtabs[number]:Enable(isOn) end
end

function SettingsScreen:MarkTab(place, isRed)
    self.TabList.Buttons[place]:SetColour(isRed and Pieces.RED or nil)
end

function SettingsScreen:Close()
    self.Guard:Release()
    self.Screen:Close()
end

return SettingsScreen

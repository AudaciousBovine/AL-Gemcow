--[[
    Settings Screen
    A screen for settings: tabs down the left, a page on the right with a bar of subtabs, a bar along the bottom that
    explains things, and a button to go back. It doesn't know what the settings are. SettingsLayout is where everything
    goes.

    - SettingsScreen.New(player, look, attempt) puts one up. Look has its Layer, OnReturn, ReturnWords and Tabs, and the
      Window behind it that Escape closes, by its full name. Each tab has a Name, maybe an Icon, and Sections. Each
      section has a Name, an Icon, and Fill(add, owner, addBeside), which runs the first time it's shown. It makes the
      page's rows with SettingRow, and calls add(row) for each. AddBeside(button) puts a SettingRow.Button beside the
      subtab's name. There isn't one on a tab without subtabs.
    - Look can also have OnLanguage, for when the language is changed, and Place and Section, to start on another page.
      IsLeft puts the tabs' icons and names at the left side.
    - Each section is a subtab. A tab with only one has no bar and no subtab name, and its page gets that space. The
      tab's name stays in the same place either way. The old page fades out before the new one fades in.
    - screen:Explain(words) changes what's in the bar along the bottom. Rows do it when the mouse goes on them.
    - screen:MarkTab(place, isRed) makes a tab red, and screen:SetNotice(words) puts some in red on a small
      panel above the page. Empty ones take it away.
    - screen:EnableSubtab(place, number, isOn) greys one out, or undoes that. A section that starts that way has IsOff.
    - screen:Hold(cancel) gives Escape to something on it, such as a list, which runs cancel. Without one, it goes back.
    - screen:Close() fades it out.
]]

local EscapeGuard = require("Framework.EscapeGuard")
local FadeSwap = require("Framework.FadeSwap")
local OwnButton = require("Framework.OwnButton")
local OwnDropdown = require("Framework.OwnDropdown")
local OwnScreen = require("Framework.OwnScreen")
local OwnTooltip = require("Framework.OwnTooltip")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local SettingsLayout = require("Framework.SettingsLayout")
local Style = require("Framework.Style")

local SettingsScreen = {}
SettingsScreen.__index = SettingsScreen

local SPACE = Style.Space

local function Show(piece, isShown) piece:SetVisibility(isShown and Pieces.ONLY_INSIDE or Pieces.HIDDEN) end

-- A section's page, and the button beside its name if it has one.
local function ShowSection(made, number, isShown)
    Show(made.Sections[number], isShown)
    if made.Beside[number] then Show(made.Beside[number], isShown) end
end

function SettingsScreen.New(player, look, attempt)
    local self = setmetatable({ Tabs = look.Tabs, Made = {}, Buttons = {}, Attempt = attempt, Told = "",
        PageSwap = FadeSwap.New(true), InfoSwap = FadeSwap.New(false) }, SettingsScreen)
    self.Screen = OwnScreen.New(player, look.Layer)
    local owner = self.Screen:Holder()
    local worked, problem = pcall(function()
        SettingsLayout.Make(self, owner, look)
        self.Guard = EscapeGuard.New(owner, self.Screen.Canvas, look.Window)
        self.Buttons[#self.Buttons + 1] = self:Rows()
        self.Wanted = look.Place or 1
        self.TabList:Pick(self.Wanted)
        self:ShowTab(self.Wanted, look.Section)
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
        elseif not self.PageSwap.IsLeaving then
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
    self.List:TakeOff()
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
    local owner = self.Screen:Holder()
    local made = { Sections = {}, Rows = {}, All = {}, Subtabs = {}, Beside = {}, Section = 1 }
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
        Place.At(self.BarInside, made.Line, SPACE.Medium, SPACE.Medium)
    end
    self.Made[place] = made
    return made
end

-- Runs show between fading these out and in.
local function SwapPage(self, pieces, show)
    self:Explain("") -- the last one was about another page
    self.PageSwap:Run(pieces, function() self.Attempt("Changing the page", show) end)
end

local function HasBar(self, place) return #self.Tabs[place].Sections > 1 end

function SettingsScreen:Pick(place)
    if place == self.Wanted then return end
    self.Wanted = place
    self.TabList:Pick(place)
    -- When the bar comes or goes the page changes size, so then the panels fade too.
    local isSame = HasBar(self, place) == HasBar(self, self.Place)
    SwapPage(self, isSame and { self.Title, self.BarInside, self.Page } or { self.Side },
        function() self:ShowTab(place) end)
end

-- Lights up a subtab's button.
local function MarkSubtab(made, number)
    made.Wanted = number
    for i, button in ipairs(made.Subtabs) do button:Pick(i == number) end
end

function SettingsScreen:PickSection(number)
    local made = self.Made[self.Place]
    if number == made.Wanted or self.Wanted ~= self.Place then return end -- already there, or leaving this tab
    MarkSubtab(made, number)
    SwapPage(self, { self.Page }, function() self:ShowSection(number) end)
end

-- Without a fade. Number is the subtab, or the one it was on last if that's left out.
function SettingsScreen:ShowTab(place, number)
    local old = self.Made[self.Place]
    if old then
        if old.Line then Show(old.Line, false) end
        ShowSection(old, old.Section, false)
    end
    self.Place = place
    local made = self.Made[place] or MakeTab(self, place)
    self.Title:SetText(FText(self.Tabs[place].Name))
    Show(self.Bar, made.Line ~= nil)
    Show(self.Top, made.Line ~= nil)
    if made.Line then Show(made.Line, true) end
    self:ShowSection(number or made.Section)
end

-- What's on a subtab's page, the first time it's shown.
local function MakePageOf(self, made, number, section)
    local owner, rows, all = self.Screen:Holder(), {}, {}
    local page = Pieces.Plain("VerticalBox", owner)
    self.Pages:AddChildToVerticalBox(page)
    made.Sections[number], made.Rows[number], made.All[number] = page, rows, all
    local function Add(row)
        Place.Under(page, row.Piece, #all > 0 and Style.Button.Row.Gap or 0):SetHorizontalAlignment(Pieces.LEFT)
        all[#all + 1] = row
        if not row.Look then return end
        rows[#rows + 1], row.Screen = row, self
        row:Fit()
    end
    local function AddBeside(button)
        Pieces.Layer(self.Beside, button.Piece, Pieces.MIDDLE, Pieces.MIDDLE)
        made.Beside[number], rows[#rows + 1] = button.Piece, button
        button:Fit()
    end
    self.Attempt("Filling " .. section.Name, function() section.Fill(Add, owner, made.Line and AddBeside) end)
end

function SettingsScreen:ShowSection(number)
    local made, section = self.Made[self.Place], self.Tabs[self.Place].Sections[number]
    if made.Sections[made.Section] then ShowSection(made, made.Section, false) end
    made.Section = number
    MarkSubtab(made, number)
    self.Subtitle:SetText(FText(section.Name))
    if not made.Sections[number] then MakePageOf(self, made, number, section) end
    ShowSection(made, number, true)
    self.Scroll:SetScrollOffset(0.0) -- back to the top
end

-- The tab and subtab that are showing.
function SettingsScreen:Where() return self.Place, self.Made[self.Place].Section end

function SettingsScreen:Explain(words)
    self.OffRows = nil
    if words == self.Told then return end
    self.Told = words
    self.InfoSwap:Run({ self.Info }, function()
        self.Info:SetText(FText(words))
        if words == "" then return false end
        SettingsLayout.FitInfo(self)
    end)
end

function SettingsScreen:SetNotice(words)
    self.NoticeShown:Show(words ~= "")
    if words == "" then return end -- the old ones fade out along with the panel
    self.Notice:SetText(FText(words))
    SettingsLayout.FitNotice(self)
end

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

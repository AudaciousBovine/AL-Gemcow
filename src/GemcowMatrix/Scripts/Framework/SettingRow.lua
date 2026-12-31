--[[
    Setting Row
    The rows on a page of our settings screen: a name on the left, what you change in the column on the right, and a
    button to reset it at the far right, which only shows once it's changed. A long name wraps, and the row gets taller
    if it has to. The whole row lights up under the mouse, and clicking anywhere on it works, except on a slider.

    Each kind is SettingRow.Kind(owner, look). Look has its Name, and Explain (the words for the bar along the bottom).
    All but Action and Note also have the Value it's set to, OnChange(value), and maybe a Default to reset it to. If
    OnChange gives back false, it couldn't be saved, and it goes back to how it was.
    - Toggle is an on/off switch.
    - Action is a button that does something. It has its Words, and OnClick.
    - Choice is a list to pick from. It has its Options (see OwnDropdown).
    - Keybind is a key to press. Value is its name in UE4SS. It can have IsAny, IsAll, Draw and OnCant (see
      OwnKeyBox). Its OnChange gets the game's name for the key too, or nothing if it's reset or unbound.
    - KeyPair is the same with two keys. Value and Default are both as words (see OwnKeyPair), and OnChange also gets
      which one it was, 1 or 2, or nothing if they were reset. SettingRow.PAIR has its Width and WrapAt. Keybind and
      Note can have those too, so one key sits in the middle of the rows with two.
    - Number is a slider. It has its Least, Most, Step and Unit (see OwnSlider).
    - Note has nothing to change, only its Name and Explain, and maybe a Piece to show in the column.

    - SettingRow.Heading(owner, words, hasLine) is only a name, for the start of a group. The line goes above it, to
      keep it apart from the group before.
    - SettingRow.Text(owner, words) is a few lines to read, as wide as the page. row:Show(words) changes them.
    - SettingRow.Button(owner, look) is only the button of an Action, for beside a subtab's name. Look is the same,
      without a Name.
    - row:Redraw() is for a key that's drawn differently now.
    - row:Enable(false) is for one that can't be changed right now. It still explains itself.
    - row.Piece is what goes on the screen. The rest is for the settings screen: row:Look(seconds) once a frame, which
      gives back what was just clicked, and row:Fit() once it's on the screen.
]]

local FadeShow = require("Framework.FadeShow")
local OwnButton = require("Framework.OwnButton")
local OwnDropdown = require("Framework.OwnDropdown")
local OwnKeyBox = require("Framework.OwnKeyBox")
local OwnKeyPair = require("Framework.OwnKeyPair")
local OwnSlider = require("Framework.OwnSlider")
local OwnSwitch = require("Framework.OwnSwitch")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local Style = require("Framework.Style")

local SettingRow = {}
SettingRow.__index = SettingRow

local SPACE, ROW = Style.Space, Style.Button.Row
local RESET_ICON = "/Game/AGCMC/UIMisc/Texture/T_Icon_Reset"
SettingRow.PAIR = { Width = OwnKeyPair.WIDTH, WrapAt = ROW.WrapAt - (OwnKeyPair.WIDTH - ROW.Column) }
local AROUND = ROW.Height - Style.Button.Control.Height -- the least space above and below what you change, together

-- Control is what's in the column. It has a Piece, and can have Set(value), Step(seconds), Tall(), and Enable(isOn) if
-- greying out its Button isn't enough. Parts are buttons of its own. Without those, it has a Button that lights up
-- along with the row. A Catcher goes over the whole row to get its clicks.
local function Start(owner, look)
    local self = setmetatable({ Name = look.Name, Explain = look.Explain or "", Value = look.Value,
        Default = look.Default, OnChange = look.OnChange, IsOn = true, Parts = {} }, SettingRow)
    self.Button = OwnButton.Make(owner, { Words = look.Name, Kind = "Row", Left = true,
        WrapAt = look.WrapAt or ROW.WrapAt })
    self.Under = self.Button.Button
    return self
end

-- Width is for a column that's wider than the others.
local function Finish(self, owner, control, width)
    self.Control = control
    self.Piece = Pieces.Plain("Overlay", owner)
    local space = Pieces.Plain("Overlay", owner)
    Pieces.Layer(space, control.Piece, Pieces.MIDDLE, Pieces.MIDDLE)
    local column = Pieces.InBox(owner, space, width or ROW.Column)
    for _, piece in ipairs({ self.Piece, space, column }) do piece:SetVisibility(Pieces.ONLY_INSIDE) end
    Pieces.Layer(self.Piece, self.Button.Piece, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(self.Piece, column, Pieces.RIGHT, Pieces.MIDDLE,
        { Right = ROW.Right + ROW.Reset.Width + SPACE.Small })
    if control.Catcher then
        Pieces.Layer(self.Piece, control.Catcher, Pieces.FILL, Pieces.FILL)
        self.Button.Button = control -- so the row lights up when the mouse is on that
    end
    for i, part in ipairs(control.Parts or {}) do self.Parts[i] = part end
    if self.Default ~= nil then
        self.Reset = OwnButton.Make(owner, { Icon = RESET_ICON, Kind = ROW.Reset,
            OnClick = function() self:Change(self.Default) end })
        self.Parts[#self.Parts + 1] = self.Reset
        Pieces.Layer(self.Piece, self.Reset.Piece, Pieces.RIGHT, Pieces.MIDDLE, { Right = ROW.Right })
        self.ResetShown = FadeShow.New(self.Reset.Piece, Pieces.ONLY_INSIDE, self.Value ~= self.Default)
    end
    return self
end

function SettingRow.Toggle(owner, look)
    local self = Start(owner, look)
    self.OnClick = function() self:Change(not self.Value) end
    return Finish(self, owner, OwnSwitch.Make(owner, look.Value))
end

function SettingRow.Action(owner, look)
    local self = Start(owner, look)
    self.OnClick = look.OnClick
    local button = OwnButton.Make(owner, { Words = look.Words, Kind = "Control",
        WrapAt = Style.Button.Control.Width - SPACE.Medium * 2 })
    button.Piece:SetVisibility(Pieces.CLICK_THROUGH)
    return Finish(self, owner, { Piece = button.Piece, Button = button,
        Tall = function() return button:FitTall() end })
end

function SettingRow.Choice(owner, look)
    local self = Start(owner, look)
    self.OnClick = function()
        self.Screen:OpenList(self, { Options = look.Options, Value = self.Value,
            OnPick = function(value) self:Change(value) end })
    end
    return Finish(self, owner, OwnDropdown.Make(owner, look))
end

function SettingRow.Keybind(owner, look)
    local self = Start(owner, look)
    return Finish(self, owner, OwnKeyBox.Make(owner, { Key = look.Value, IsAny = look.IsAny, IsAll = look.IsAll,
        Draw = look.Draw, OnCant = look.OnCant, OnPick = function(key, name) self:Change(key, name) end }),
        look.Width)
end

function SettingRow.KeyPair(owner, look)
    look.WrapAt = SettingRow.PAIR.WrapAt
    local self = Start(owner, look)
    return Finish(self, owner, OwnKeyPair.Make(owner, { Keys = look.Value, IsAny = look.IsAny, IsAll = look.IsAll,
        Draw = look.Draw, OnCant = look.OnCant,
        OnPick = function(keys, name, place) self:Change(keys, name, place) end }), OwnKeyPair.WIDTH)
end

function SettingRow:Redraw() self.Control:Redraw() end

function SettingRow.Number(owner, look)
    local self = Start(owner, look)
    local slider
    slider = OwnSlider.Make(owner, { Value = look.Value, Least = look.Least, Most = look.Most,
        Step = look.Step, Unit = look.Unit, OnPick = function(value) self:Change(value) end,
        OnTyping = function(isTyping)
            self.Screen:Hold(isTyping and function() slider:StopTyping() end or nil)
        end })
    return Finish(self, owner, slider)
end

function SettingRow.Note(owner, look)
    local self = Start(owner, { Name = look.Name, Explain = look.Explain, WrapAt = look.WrapAt })
    return Finish(self, owner, { Piece = look.Piece or Pieces.Plain("Overlay", owner), Parts = {} },
        look.Width)
end

function SettingRow.Heading(owner, words, hasLine)
    local column = Pieces.Plain("VerticalBox", owner)
    if hasLine then
        column:AddChildToVerticalBox(Panel.Line(owner)):SetPadding(Place.Edges(0, SPACE.Small, 0, SPACE.Medium))
    end
    local heading = Pieces.Words(owner, words, Style.Text.Large, Style.Colour.Text)
    column:AddChildToVerticalBox(heading):SetPadding(Place.Edges(ROW.Start))
    column:SetVisibility(Pieces.CLICK_THROUGH)
    return { Piece = Pieces.InBox(owner, column, ROW.Width) }
end

function SettingRow.Button(owner, look)
    local button = OwnButton.Make(owner, { Words = look.Words, Kind = "Control", OnClick = look.OnClick,
        WrapAt = Style.Button.Control.Width - SPACE.Medium * 2 })
    local row = { Button = button, Piece = button.Piece, Explain = look.Explain }
    function row.Fit(_) button:FitTall() end
    function row.Enable(_, isOn) button:Enable(isOn) end
    function row:Look(seconds)
        local clicked = button:Look(seconds) and button or nil
        local isOver = button.IsPointed
        local isNew = isOver and not self.WasOver
        self.WasOver = isOver
        return clicked, isNew
    end
    return row
end

function SettingRow:ShowReset()
    if self.ResetShown then self.ResetShown:Show(self.Value ~= self.Default) end
end

function SettingRow.Text(owner, words)
    local text = Pieces.Words(owner, words, Style.Text.Medium, Style.Colour.Text)
    text.WrapTextAt = ROW.Width - ROW.Start * 2
    local space = Pieces.Plain("Overlay", owner)
    Pieces.Layer(space, text, Pieces.LEFT, Pieces.UP, { Left = ROW.Start, Right = ROW.Start })
    space:SetVisibility(Pieces.CLICK_THROUGH)
    local row = { Piece = space, Value = words }
    function row:Show(new)
        self.Value = new
        text:SetText(FText(new))
    end
    return row
end

-- Only how it looks.
function SettingRow:Show(value)
    self.Value = value
    self.Control:Set(value)
    self:ShowReset()
    if self.Control.Tall then self:Fit() end
end

-- Name and place are only for keys.
function SettingRow:Change(value, name, place)
    local before = self.Value
    self:Show(value)
    if self.OnChange(value, name, place) == false then self:Show(before) end
end

function SettingRow:Enable(isOn)
    self.IsOn = isOn
    self.Button:Enable(isOn)
    local control = self.Control.Enable and self.Control or self.Control.Button
    if control then control:Enable(isOn) end
    if self.Reset then self.Reset:Enable(isOn) end
    if self.Control.Catcher then
        self.Control.Catcher:SetVisibility(isOn and Pieces.VISIBLE or Pieces.HIDDEN)
        self.Button.Button = isOn and self.Control or self.Under -- the catcher can't notice the mouse while it's hidden
    end
end

function SettingRow:Fit() self.Button:FitTall(self.Control.Tall and self.Control:Tall() + AROUND) end

-- Gives back what was just clicked, if anything was, and whether the mouse just came onto the row.
function SettingRow:Look(seconds)
    local clicked, isInside = nil, false
    if self.IsOn then
        for _, part in ipairs(self.Parts) do
            if part:Look(seconds) then clicked = part end
            isInside = isInside or part.Light == 1 -- it starts fading as soon as the mouse is off it
        end
        if self.Control.Step and self.Control:Step(seconds) then clicked = self.Control end
    end
    if self.Button:Look(seconds, isInside) and self.OnClick then clicked = self end
    if not self.Control.Parts then self.Control.Button:Draw(self.Button.IsOver, self.Button.WasDown, seconds) end
    local isOver = self.Button.Light == 1 or not self.IsOn and self.Button.IsPointed
    local isNew = isOver and not self.WasOver
    self.WasOver = isOver
    return clicked, isNew
end

return SettingRow

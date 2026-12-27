--[[
    Own Slider
    A strip with a button on it that has the number. Drag the button to slide it, or click it to type a number. The
    arrows on its ends go one step at a time.

    - OwnSlider.Make(owner, look) is one. Look has its Value, Least, Most, Step, maybe a Unit to go after the number,
      OnPick(value), which runs once you let go, and OnTyping(isTyping) for when you start or stop.
    - slider.Piece is what goes on the screen, and slider.Parts are its buttons.
    - slider:Set(value) shows another one, and slider:StopTyping() forgets what's been typed.
    - slider:Enable(false) greys it out.
    - slider:Step(seconds) follows the mouse and the typing. Call it once a frame, after looking at the buttons.
]]

local OwnButton = require("Framework.OwnButton")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnSlider = {}
OwnSlider.__index = OwnSlider

local LOOK, KNOB = Style.Slider, Style.Slider.Knob
local TRAVEL = LOOK.Width - LOOK.Arrow.Width * 2 - KNOB.Width -- how far the button can go
local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local ARROW, POINTS_LEFT, POINTS_RIGHT = TEXTURES .. "T_TriArrow", -90, 90
-- The strip is the ribbon for allure at the display cabinet. Its picture is drawn at its own size and then shrunk, so
-- its lines aren't squashed. ENDS is how much of it isn't stretched.
local RIBBON, RIBBON_HEIGHT = "/Game/AGCMC/WorkPawns/DisplayCabinetNew/UI/Art/T_AttractionRibbon", 68
local ENDS = { Left = 0.045, Top = 0.15, Right = 0.045, Bottom = 0.15 }
local UNDER = Style.Space.Small -- how far in from the arrows' outer edges it starts, so its ends stay hidden
local FILL_EDGE = 4 -- between its lines and the filled part
local COVER_EDGE = 4 -- how far inside a button's frame its cover is
local TO_FIT = 2 -- the engine's number for shrinking something to fit its space
local DRAG_FROM = 4 -- how far the mouse has to move before it's a drag and not a click
local LONGEST_WAIT = 0.5 -- seconds for the typing cursor to show up

-- The nearest step to a number, without going past the ends.
function OwnSlider:Nearest(value)
    local steps = math.floor((value - self.Least) / self.Size + 0.5)
    value = math.max(self.Least, math.min(self.Most, self.Least + steps * self.Size))
    return tonumber(string.format(self.Format, value))
end

-- Where to type the number. It's on top of the button, and hidden until that's clicked.
local function MakeField(owner)
    local field = Pieces.Plain("EditableText", owner)
    field.WidgetStyle.ColorAndOpacity = { SpecifiedColor = Style.Colour.White, ColorUseRule = 0 }
    Pieces.UseGameFont(field, KNOB.Text.From)
    field.WidgetStyle.Font.Size = KNOB.Text.Size
    field:SetFont(field.WidgetStyle.Font)
    field.SelectAllTextWhenFocused = true
    field.RevertTextOnEscape = true
    field:SetJustification(1) -- in the middle
    field:SetVisibility(Pieces.HIDDEN)
    return field
end

local function MakeStrip(self, owner)
    local strip, frame = Pieces.Plain("Overlay", owner), Pieces.Plain("ScaleBox", owner)
    frame:SetStretch(TO_FIT)
    frame:SetContent(Pieces.InBox(owner, Pieces.Stretched(owner, RIBBON .. "Frame", ENDS, Style.Colour.Bronze),
        (LOOK.Width - UNDER * 2) * RIBBON_HEIGHT / LOOK.Track, RIBBON_HEIGHT))
    self.Filled = Pieces.InBox(owner, Pieces.Picture(owner, RIBBON .. "Fill", Style.Colour.Bronze), 0)
    Pieces.Layer(strip, self.Filled, Pieces.LEFT, Pieces.FILL,
        { Left = LOOK.Arrow.Width, Top = FILL_EDGE, Bottom = FILL_EDGE })
    Pieces.Layer(strip, frame, Pieces.FILL, Pieces.FILL, { Left = UNDER, Right = UNDER })
    strip:SetVisibility(Pieces.CLICK_THROUGH)
    return Pieces.InBox(owner, strip, nil, LOOK.Track)
end

-- A frame is a little see-through, so this keeps the strip from showing through a button on it.
local function Cover(owner, layers, across)
    local cover = Pieces.InBox(owner, Pieces.Block(owner, Style.Colour.Black), LOOK.Arrow.Width - COVER_EDGE * 2)
    Pieces.Layer(layers, cover, across, Pieces.FILL,
        { Left = COVER_EDGE, Top = COVER_EDGE, Right = COVER_EDGE, Bottom = COVER_EDGE })
end

local function MakeKnob(self, owner)
    local knob = Pieces.Plain("Overlay", owner)
    self.Button = OwnButton.Make(owner, { Words = "", Kind = KNOB, OnClick = function() self:StartTyping() end })
    self.Field = MakeField(owner)
    Cover(owner, knob, Pieces.FILL)
    Pieces.Layer(knob, self.Button.Piece, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(knob, self.Field, Pieces.FILL, Pieces.MIDDLE,
        { Left = KNOB.Left, Right = KNOB.Left, Top = KNOB.Raised }) -- it's pressed while you type
    knob:SetVisibility(Pieces.ONLY_INSIDE)
    return knob
end

function OwnSlider.Make(owner, look)
    local size = look.Step or 1
    local decimals = #(string.format("%.6f", size):gsub("0+$", ""):match("%.(%d*)$") or "")
    local self = setmetatable({ Owner = owner, Least = look.Least, Most = look.Most, Size = size,
        Unit = look.Unit or "", OnPick = look.OnPick, OnTyping = look.OnTyping,
        Format = "%." .. decimals .. "f" }, OwnSlider)
    local function Arrow(angle, by)
        return OwnButton.Make(owner, { Icon = ARROW, Angle = angle, Kind = LOOK.Arrow,
            OnClick = function() self:Pick(self.Value + by) end })
    end
    self.Down, self.Up = Arrow(POINTS_LEFT, -size), Arrow(POINTS_RIGHT, size)
    self.Knob = MakeKnob(self, owner)
    local layers = Pieces.Plain("Overlay", owner)
    layers:SetVisibility(Pieces.ONLY_INSIDE)
    self.Strip = MakeStrip(self, owner)
    Pieces.Layer(layers, self.Strip, Pieces.FILL, Pieces.MIDDLE)
    Pieces.Layer(layers, self.Knob, Pieces.LEFT, Pieces.MIDDLE, { Left = LOOK.Arrow.Width })
    Cover(owner, layers, Pieces.LEFT)
    Cover(owner, layers, Pieces.RIGHT)
    Pieces.Layer(layers, self.Down.Piece, Pieces.LEFT, Pieces.MIDDLE)
    Pieces.Layer(layers, self.Up.Piece, Pieces.RIGHT, Pieces.MIDDLE)
    self.Piece = Pieces.InBox(owner, layers, LOOK.Width, KNOB.Height)
    self.Piece:SetVisibility(Pieces.ONLY_INSIDE)
    self.Parts = { self.Down, self.Up, self.Button }
    self:Set(look.Value)
    return self
end

function OwnSlider:Written(value) return string.format(self.Format, value) end

-- Only how it looks. An arrow that can't go any further is greyed out.
function OwnSlider:Show(value)
    if value == self.Shown then return end
    self.Shown = value
    local part = self.Most > self.Least and (value - self.Least) / (self.Most - self.Least) or 0
    local across = TRAVEL * math.max(0, math.min(1, part))
    self.Knob:SetRenderTranslation({ X = across, Y = 0 })
    self.Filled:SetWidthOverride(across) -- up to the button
    self.Button:SetWords(self:Written(value) .. self.Unit)
    self.Down:Enable(not self.IsOff and value > self.Least)
    self.Up:Enable(not self.IsOff and value < self.Most)
end

function OwnSlider:Enable(isOn)
    self.IsOff, self.Shown = not isOn, nil
    self.Button:Enable(isOn)
    self.Strip:SetRenderOpacity(isOn and 1.0 or Style.Faded)
    self:Show(self.Value) -- the arrows
end

function OwnSlider:Set(value)
    self.Value = value
    self:Show(value)
end

function OwnSlider:Pick(value)
    value = self:Nearest(value)
    if value ~= self.Value then self.OnPick(value) else self:Show(value) end
end

local function MouseX(self) return Pieces.LayoutLibrary():GetMousePositionOnViewport(self.Owner).X end

-- It only counts as a drag once the mouse has moved a bit. Until then it might be a click.
function OwnSlider:Drag()
    if not self.Button.WasDown then
        if self.From and self.IsDragging then self:Pick(self.Shown) end
        self.From, self.Button.StaysDown = nil, false
        return
    end
    local mouse = MouseX(self)
    if not self.From then
        self.From, self.Start, self.IsDragging = mouse, self.Value, false
    end
    local moved = mouse - self.From
    self.IsDragging = self.IsDragging or math.abs(moved) >= DRAG_FROM
    self.Button.StaysDown = true -- also when the mouse goes past the end
    if self.IsDragging then self:Show(self:Nearest(self.Start + moved / TRAVEL * (self.Most - self.Least))) end
end

function OwnSlider:StartTyping()
    if self.IsDragging or self.IsTyping then return end -- letting go after a drag isn't a click
    self.IsTyping, self.HasCursor, self.Waited = true, false, 0
    self.Field:SetText(FText(self:Written(self.Value)))
    self.Field:SetVisibility(Pieces.VISIBLE)
    self.Button.Words:SetVisibility(Pieces.HIDDEN)
    self.Button.StaysDown = true
    self.OnTyping(true)
end

-- By itself, this leaves the number how it was.
function OwnSlider:StopTyping()
    self.IsTyping, self.Button.StaysDown = false, false
    self.Field:SetVisibility(Pieces.HIDDEN)
    self.Button.Words:SetVisibility(Pieces.CLICK_THROUGH)
    self.OnTyping(false)
end

-- Enter, or clicking anywhere else, takes the cursor away, and then it's done.
function OwnSlider:Type(seconds)
    if self.Field:HasKeyboardFocus() then
        self.HasCursor = true
        return
    end
    self.Waited = self.Waited + seconds
    if not self.HasCursor and self.Waited < LONGEST_WAIT then return self.Field:SetKeyboardFocus() end
    self:StopTyping()
    local typed = tonumber((self.Field:GetText():ToString():gsub(",", "."):match("%-?[%d%.]+")))
    if typed then self:Pick(typed) end -- anything else leaves it how it was
end

function OwnSlider:Step(seconds)
    if self.IsTyping then return self:Type(seconds) end
    self:Drag()
end

return OwnSlider

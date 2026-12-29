--[[
    Own Dropdown
    A button that shows what's picked, with an arrow, and the list of choices it opens. An option has a Name, and the
    Value it stands for.

    - OwnDropdown.Make(owner, look) is the button. Look has its Options and Value. button.Piece is what goes on the
      screen, button:Set(value) shows another one, and button:Tall() is how tall it is, since a long name wraps.
    - OwnDropdown.List(owner, look) is the list. Look has the Options, the Value that's picked, and OnPick(value). It
      can have a Width, and Most, which is how many show before it scrolls. Put its Behind over the whole screen, which
      closes it when it's clicked, and its Piece on top of that.
    - list:Fit() works out its size, once it's on the screen, and gives back how tall it is.
    - list.Place is what puts it in its place. If it's set, it runs again for the first few frames, since the engine
      only gets a wrapped name's height right once it's been drawn.
    - list:Look(seconds) looks at the mouse. Call it once a frame. Gives back the choice that was just clicked. When
      list.IsDone is true, take it off the screen with list:TakeOff().
]]

local OwnButton = require("Framework.OwnButton")
local OwnScroll = require("Framework.OwnScroll")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnDropdown, List = {}, {}
OwnDropdown.__index, List.__index = OwnDropdown, List

local ARROW, POINTS_DOWN = "/Game/AGCMC/UIMisc/Texture/T_TriArrow", 180
local CONTROL, SHAPE, SPACE = Style.Button.Control, Style.Slider.Arrow, Style.Space
local WRAP_AT = CONTROL.Width - (SHAPE.Icon + SPACE.Small) * 2 -- the arrow has the space on the right
local EDGE = SPACE.Small -- around the choices, and their scroll bar fits in it
local SETTLING = 3 -- how many frames it's measured again for, while it's still fading in
local SPARE = Style.STEP -- a little extra room, or rounding to whole pixels can make a list that fits scroll by one

local function NameOf(options, value)
    for _, option in ipairs(options) do
        if option.Value == value then return option.Name end
    end
    return tostring(value) -- it was set to something that isn't a choice any more
end

function OwnDropdown.Make(owner, look)
    local self = setmetatable({ Options = look.Options }, OwnDropdown)
    self.Button = OwnButton.Make(owner, { Words = NameOf(look.Options, look.Value), Kind = "Control",
        WrapAt = WRAP_AT })
    local arrow = Pieces.Picture(owner, ARROW, Style.Colour.Icon)
    arrow:SetRenderTransformAngle(POINTS_DOWN)
    self.Button:Carry(Pieces.InBox(owner, arrow, SHAPE.Icon, SHAPE.Icon), Pieces.RIGHT, { Right = SPACE.Small })
    self.Piece = self.Button.Piece
    self.Piece:SetVisibility(Pieces.CLICK_THROUGH)
    return self
end

function OwnDropdown:Set(value) self.Button:SetWords(NameOf(self.Options, value)) end

function OwnDropdown:Tall() return self.Button:FitTall() end

function OwnDropdown.List(owner, look)
    local self = setmetatable({ Choices = {}, Opacity = 0, Frames = 0, Most = look.Most or CONTROL.Most,
        Scroll = OwnScroll.Make(owner) }, List)
    local width = (look.Width or CONTROL.Width) - EDGE * 2
    self.Behind = Pieces.Plain("Button", owner)
    self.Behind.IsFocusable = false
    self.Behind:SetBackgroundColor(Style.Colour.Clear)

    for i, option in ipairs(look.Options) do
        local choice = OwnButton.Make(owner, { Words = option.Name, Kind = "Control", Back = "None",
            Width = width, WrapAt = width - SPACE.Medium * 2, OnClick = function()
                self.IsDone = true
                if option.Value ~= look.Value then look.OnPick(option.Value) end
            end })
        choice:Pick(option.Value == look.Value)
        if choice.IsPicked then self.Picked = i end
        self.Choices[i] = choice
        self.Scroll:AddChild(choice.Piece)
    end
    self.Piece = Pieces.Plain("Overlay", owner)
    local frame = Pieces.Frame(owner)
    frame:SetVisibility(Pieces.VISIBLE) -- so a click on its edge doesn't go behind it
    Pieces.Layer(self.Piece, frame, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(self.Piece, self.Scroll, Pieces.FILL, Pieces.FILL, { Left = EDGE, Top = EDGE,
        Bottom = EDGE - SPARE })
    self.Piece:SetRenderOpacity(0.0)
    return self
end

function List:Fit()
    local all, above, most = 0, 0, 0 -- how tall they are together, the ones above the picked one, and what shows
    for i, choice in ipairs(self.Choices) do
        if i == self.Picked then above = all end
        all = all + choice:FitTall()
        if i <= self.Most then most = all end
    end
    self.Scroll:SetScrollOffset(math.max(0, math.min(above - most / 2, all - most))) -- so the picked one shows
    return most + EDGE * 2
end

function List:Look(seconds)
    if self.Place and self.Frames < SETTLING then
        self.Frames = self.Frames + 1
        self.Place()
    end
    if self.Opacity < 1 then
        self.Opacity = math.min(1, self.Opacity + seconds / Style.Hover.In)
        self.Piece:SetRenderOpacity(self.Opacity)
    end
    local clicked
    for _, choice in ipairs(self.Choices) do
        if choice:Look(seconds) then clicked = choice end
    end
    if self.Behind:IsPressed() then self.IsDone = true end
    return clicked
end

function List:TakeOff()
    self.Behind:RemoveFromParent()
    self.Piece:RemoveFromParent()
end

return OwnDropdown

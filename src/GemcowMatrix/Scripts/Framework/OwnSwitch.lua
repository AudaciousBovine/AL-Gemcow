--[[
    Own Switch
    An on/off switch that's all ours: a frame with a diamond that slides across. It's cream when it's on, and grey when
    it's off. It only shows things. Whatever it's on gets the click (see SettingRow). Its sizes are in Style.Switch.

    - OwnSwitch.Make(owner, isOn) makes one. switch.Piece is what goes on the screen.
    - switch:Set(isOn) starts it sliding over.
    - switch:Enable(false) greys it out.
    - switch:Step(seconds) moves it along. Call it once a frame. It does nothing once it's there.
    - switch.Button is its frame, and the glow for when the mouse is on it.
]]

local OwnButton = require("Framework.OwnButton")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnSwitch = {}
OwnSwitch.__index = OwnSwitch

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local FILL, RING = TEXTURES .. "T_GFSelected", TEXTURES .. "T_GFWindow_Rec_NoFill"
local LOOK, COLOURS = Style.Switch, Style.Colour
local EDGE = LOOK.Edge
local FILL_EDGES = { Left = EDGE, Top = EDGE, Right = EDGE, Bottom = EDGE }
local TRAVEL = LOOK.Width - LOOK.Knob - EDGE * 2

-- A colour part of the way from one to another.
local function Between(from, to, part)
    local mixed = {}
    for name, value in pairs(from) do mixed[name] = value + (to[name] - value) * part end
    return mixed
end

function OwnSwitch.Make(owner, isOn)
    local self = setmetatable({ Goal = isOn and 1 or 0 }, OwnSwitch)
    local layers, knob = Pieces.Plain("Overlay", owner), Pieces.Plain("Overlay", owner)
    self.Fill = Pieces.Picture(owner, FILL, COLOURS.Glow)
    self.Ring = Pieces.Picture(owner, RING, LOOK.Off)
    self.Core = Pieces.Block(owner, LOOK.Off)
    self.Core:SetRenderTransformAngle(45) -- so it's a diamond
    Pieces.Layer(knob, self.Ring, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(knob, Pieces.InBox(owner, self.Core, LOOK.Core, LOOK.Core), Pieces.MIDDLE, Pieces.MIDDLE)
    self.Knob = Pieces.InBox(owner, knob, LOOK.Knob, LOOK.Knob)

    self.Button = OwnButton.Make(owner, { Kind = LOOK })
    Pieces.Layer(layers, self.Button.Piece, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(layers, self.Fill, Pieces.FILL, Pieces.FILL, FILL_EDGES)
    Pieces.Layer(layers, self.Knob, Pieces.LEFT, Pieces.MIDDLE, { Left = EDGE })
    self.Piece = Pieces.InBox(owner, layers, LOOK.Width, LOOK.Height)
    self.Piece:SetVisibility(Pieces.CLICK_THROUGH)
    self:Draw(self.Goal)
    return self
end

-- Now is how far across it is, from 0 to 1.
function OwnSwitch:Draw(now)
    self.Now = now
    local part = now * now * (3 - 2 * now) -- starts and stops gently
    self.Knob:SetRenderTranslation({ X = TRAVEL * part, Y = 0 })
    self.Fill:SetRenderOpacity(self.IsOff and part * Style.Faded or part)
    local colour = Between(LOOK.Off, COLOURS.Icon, part)
    self.Ring:SetColorAndOpacity(colour)
    self.Core:SetColorAndOpacity(colour)
end

-- Greys it out, or undoes that. It still shows which way it's set.
function OwnSwitch:Enable(isOn)
    self.IsOff = not isOn
    self.Button:Enable(isOn)
    self.Knob:SetRenderOpacity(isOn and 1.0 or Style.Faded)
    self:Draw(self.Now)
end

function OwnSwitch:Set(isOn) self.Goal = isOn and 1 or 0 end

function OwnSwitch:Step(seconds)
    if self.Now == self.Goal then return end
    local step = seconds / LOOK.Slide
    self:Draw(self.Goal == 1 and math.min(1, self.Now + step) or math.max(0, self.Now - step))
end

return OwnSwitch

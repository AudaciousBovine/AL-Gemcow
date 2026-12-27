--[[
    Own Text Box
    A box to type in that's all ours, with the same frame as our buttons. Only the picture and font are the game's.

    - OwnTextBox.Make(owner, look) is one box. Look has its Width, and Words if there are some already.
    - box.Piece is what goes on the screen, and box:Words() is what's typed in it.
    - box:Focus() puts the typing cursor in it. Only works once it's been on the screen for a moment.
]]

local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnTextBox = {}
OwnTextBox.__index = OwnTextBox

local SIZE = Style.TextBox

function OwnTextBox.Make(owner, look)
    local self = setmetatable({}, OwnTextBox)
    local layers = Pieces.Plain("Overlay", owner)
    self.Field = Pieces.Plain("EditableText", owner)
    self.Field.WidgetStyle.ColorAndOpacity = { SpecifiedColor = Style.Colour.White, ColorUseRule = 0 }
    Pieces.UseGameFont(self.Field, SIZE.Text.From)
    self.Field.WidgetStyle.Font.Size = SIZE.Text.Size
    self.Field:SetFont(self.Field.WidgetStyle.Font)
    self.Field:SetText(FText(look.Words or ""))
    Pieces.Layer(layers, Pieces.Frame(owner), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(layers, self.Field, Pieces.FILL, Pieces.MIDDLE, { Left = SIZE.Edge, Right = SIZE.Edge })
    self.Piece = Pieces.InBox(owner, layers, look.Width, SIZE.Height)
    return self
end

function OwnTextBox:Words() return self.Field:GetText():ToString() end

function OwnTextBox:Focus() self.Field:SetKeyboardFocus() end

return OwnTextBox

--[[
    Own Text Box
    A box to type in that's all ours, with the same frame as our buttons. Only the picture and font are the game's.

    - OwnTextBox.Make(owner, look) is one box. Look has its Width, and Words if there are some already. Most is how many
      characters it can have, and PicksAll selects them all once the cursor is in it. Size is for a different one than
      Style.TextBox.
    - box.Piece is what goes on the screen, and box:Words() is what's typed in it.
    - box:Focus() puts the typing cursor in it. Only works once it's been on the screen for a moment. box:HasCursor() is
      whether it's in there.
    - box:Trimmed() is what's typed as one line, without spaces around it.
    - box:Look() cuts off anything past the most. It can go in the list for OwnButton.Watch, but it's never clicked.
]]

local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnTextBox = {}
OwnTextBox.__index = OwnTextBox

local CUT_OFF = 1 -- the engine's number for not showing what's outside of it

function OwnTextBox.Make(owner, look)
    local size = look.Size or Style.TextBox
    local self = setmetatable({ Most = look.Most }, OwnTextBox)
    local layers = Pieces.Plain("Overlay", owner)
    self.Field = Pieces.Plain("EditableText", owner)
    self.Field.WidgetStyle.ColorAndOpacity = { SpecifiedColor = Style.Colour.White, ColorUseRule = 0 }
    Pieces.UseGameFont(self.Field, size.Text.From)
    self.Field.WidgetStyle.Font.Size = size.Text.Size
    self.Field:SetFont(self.Field.WidgetStyle.Font)
    self.Field:SetText(FText(look.Words or ""))
    self.Field.SelectAllTextWhenFocused = look.PicksAll == true
    Pieces.Layer(layers, Pieces.Frame(owner), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(layers, self.Field, Pieces.FILL, Pieces.MIDDLE, { Left = size.Edge, Right = size.Edge })
    self.Piece = Pieces.InBox(owner, layers, look.Width, size.Height)
    if size.Nudge then
        self.Field:SetRenderTranslation(size.Nudge)
        self.Piece:SetClipping(CUT_OFF) -- or the colour behind picked words would stick out
    end
    return self
end

function OwnTextBox:Words() return self.Field:GetText():ToString() end

function OwnTextBox:Trimmed() return self:Words():gsub("%c", " "):match("^%s*(.-)%s*$") end

function OwnTextBox:Focus() self.Field:SetKeyboardFocus() end

function OwnTextBox:HasCursor() return self.Field:HasKeyboardFocus() end

function OwnTextBox:Look()
    local words = self:Words()
    local cut = self.Most and utf8.len(words) and utf8.offset(words, self.Most + 1)
    if cut and cut <= #words then self.Field:SetText(FText(words:sub(1, cut - 1))) end
    return false
end

return OwnTextBox

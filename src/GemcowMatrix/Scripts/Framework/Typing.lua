--[[
    Typing
    Typing() is whether you're typing in a text box, ours or the game's.

    It searches the whole game for text boxes, which is slow, so only ask once everything else says yes.
]]

local Pieces = require("Framework.Pieces")

local TEXT_BOXES = { "EditableText", "EditableTextBox", "MultiLineEditableText", "MultiLineEditableTextBox" }

return function()
    for _, class in ipairs(TEXT_BOXES) do
        for _, box in ipairs(FindAllOf(class) or {}) do
            if Pieces.IsReal(box) and box:HasKeyboardFocus() then return true end
        end
    end
    return false
end

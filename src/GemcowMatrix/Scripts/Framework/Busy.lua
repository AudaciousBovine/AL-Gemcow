--[[
    Busy
    Why one of our keys shouldn't do anything right now, such as a menu being open, or nil if it's fine.
    Busy(controller) is for keys that work while you're playing. Busy(controller, true) is for ones that work in
    a menu.
]]

local Pieces = require("Framework.Pieces")

local ENGINE_LIBRARY = "/Script/Engine.Default__GameplayStatics"
local TEXT_BOXES = { "EditableText", "EditableTextBox", "MultiLineEditableText", "MultiLineEditableTextBox" }

local function IsTyping()
    for _, class in ipairs(TEXT_BOXES) do
        for _, box in ipairs(FindAllOf(class) or {}) do
            if Pieces.IsReal(box) and box:HasKeyboardFocus() then return true end
        end
    end
    return false
end

return function(controller, allowMenus)
    if StaticFindObject(ENGINE_LIBRARY):IsGamePaused(controller) then return "the game is paused" end
    local window = controller.WBP_CharacterWindow
    if not allowMenus and Pieces.IsReal(window) and window:IsInViewport() then return "a menu is open" end
    if IsTyping() then return "you're typing" end
    return nil
end

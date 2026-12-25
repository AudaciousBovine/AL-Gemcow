--[[
    Busy
    Why one of our keys shouldn't do anything right now, such as a menu being open, or nil if it's fine.
    Busy(controller) is for keys that work while you're playing. Busy(controller, true) is for ones that work in
    a menu.
]]

local Pieces = require("Framework.Pieces")
local Typing = require("Framework.Typing")

local ENGINE_LIBRARY = "/Script/Engine.Default__GameplayStatics"

return function(controller, allowMenus)
    if StaticFindObject(ENGINE_LIBRARY):IsGamePaused(controller) then return "the game is paused" end
    local window = controller.WBP_CharacterWindow
    if not allowMenus and Pieces.IsReal(window) and window:IsInViewport() then return "a menu is open" end
    if Typing() then return "you're typing" end
    return nil
end

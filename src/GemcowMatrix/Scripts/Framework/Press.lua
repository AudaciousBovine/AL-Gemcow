--[[
    Press
    Presses one of the game's own buttons, the same as clicking it, sound and all. Press(button) gives back
    whether it could be pressed. It can't if the button isn't showing or is greyed out.
]]

local Pieces = require("Framework.Pieces")

return function(button)
    if not Pieces.IsReal(button) or not button:IsVisible() or not button.Button:GetIsEnabled() then return false end
    -- The full name has a number in it that updates can change.
    local name
    button:GetClass():ForEachFunction(function(fn)
        local full = fn:GetFName():ToString()
        if full:find("^BndEvt") and full:find("OnButtonClickedEvent", 1, true) then name = full end
    end)
    if not name then error("the game's button has no click") end
    button[name](button)
    return true
end

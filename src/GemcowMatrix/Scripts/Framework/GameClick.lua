--[[
    Game Click
    Clicks one of the game's own buttons, the same way the game does it. GameClick(object, part) gives back whether it
    found one. Object is what listens for the click, and part is some of the event's name, such as the button's name.
    The whole name has a number in it that updates can change.
]]

local ByName = require("Framework.ByName")

return function(object, part)
    local click = ByName.ClickOn(object, part)
    if click then object[click](object) end
    return click ~= nil
end

--[[
    By Name
    Finds something of the game's again later. Never remember one by itself or by its address, since a window that's
    gone can leave something else at its address. Remember its name, and ask for it each time.

    - ByName.PathOf(object) is its full name.
    - ByName.Find(path) is what has that name now, or nil if it's gone. Path can be nil too.
    - ByName.OnScreen(path) is the same, for a window. Nil if it isn't on the screen.
    - ByName.ClassOf(object) is what kind of thing it is, such as "WBP_PauseMenu_C".
    - ByName.Starting(object, start) and ByName.ClickOn(object, part) are the name of one of its functions, or nil. For
      ones with a number in them that updates can change. Start is how it begins. ClickOn is what it runs when a button
      is clicked, and part is some of that button's name.
]]

local IsReal = require("Framework.Pieces").IsReal

local ByName = {}

function ByName.PathOf(object) return object:GetFullName():match("^%S+%s+(.+)$") end

function ByName.Find(path)
    local object = path and StaticFindObject(path)
    return object and IsReal(object) and object or nil
end

function ByName.OnScreen(path)
    local window = ByName.Find(path)
    return window and window:IsInViewport() and window or nil
end

function ByName.ClassOf(object) return object:GetClass():GetFName():ToString() end

local function FunctionOf(object, isIt)
    local found
    object:GetClass():ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if isIt(name) then found = name end
    end)
    return found
end

function ByName.Starting(object, start)
    return FunctionOf(object, function(name) return name:sub(1, #start) == start end)
end

function ByName.ClickOn(object, part)
    return FunctionOf(object, function(name) return name:find("^BndEvt") and name:find(part, 1, true) end)
end

return ByName

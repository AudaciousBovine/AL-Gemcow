--[[
    Follow
    Runs something after one of the game's own functions, such as a button being clicked. Follow(class, name,
    callback, attempt) is safe to call again; it only connects once.

    Only for the game's blueprints. Don't use it on its built-in functions (/Script/GCMC), since a crash there
    can't be caught.
]]

local Pieces = require("Framework.Pieces")

local hooked = {} -- for each callback, the functions it follows

-- Name is the function's whole name, or part of a button's or key's event, since those have a number in them that
-- updates can change. The callback gets the object and the function's values. Attempt(what, fn) runs it
-- and writes any problem to the log. Does nothing if the game hasn't loaded the class yet.
return function(classPath, name, callback, attempt)
    local class = StaticFindObject(classPath)
    if not Pieces.IsReal(class) then return end
    hooked[callback] = hooked[callback] or {}
    local mine = hooked[callback]
    class:ForEachFunction(function(fn)
        local full = fn:GetFName():ToString()
        local isEvent = full:find("^BndEvt") or full:find("^InpActEvt")
        if full ~= name and not (isEvent and full:find(name, 1, true)) then return end
        local path = fn:GetFullName():match("^%S+%s+(.+)$")
        if mine[path] == fn:GetAddress() then return end
        RegisterHook(path, function(self, ...)
            local values = table.pack(...)
            attempt("Following " .. name, function() callback(self:get(), table.unpack(values)) end)
        end)
        mine[path] = fn:GetAddress()
    end)
end

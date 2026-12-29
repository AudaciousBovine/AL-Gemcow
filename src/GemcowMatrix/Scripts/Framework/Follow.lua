--[[
    Follow
    Runs something after one of the game's own functions, such as a button being clicked. Follow(class, name,
    callback, attempt) is safe to call again; it only connects once. Gives back whether it just did.

    Only for the game's blueprints. Don't use it on its built-in functions (/Script/GCMC), since a crash there
    can't be caught.
]]

local ByName = require("Framework.ByName")
local Pieces = require("Framework.Pieces")

local hooked = {} -- for each callback, the functions it follows

-- Name is the function's whole name, or part of a button's or key's event, since those have a number in them that
-- updates can change. One that ends in _ is only the start of the name, for the same reason. The callback gets the
-- object and the function's values. Attempt(what, fn) runs it and writes any problem to the log. Does nothing if the
-- game hasn't loaded the class yet.
return function(classPath, name, callback, attempt)
    local class = StaticFindObject(classPath)
    if not Pieces.IsReal(class) then return false end
    hooked[callback] = hooked[callback] or {}
    local mine, isNew = hooked[callback], false
    local function Connect(fn)
        local path = ByName.PathOf(fn)
        if mine[path] == fn:GetAddress() then return end
        RegisterHook(path, function(self, ...)
            local values = table.pack(...)
            attempt("Following " .. name, function() callback(self:get(), table.unpack(values)) end)
        end)
        mine[path], isNew = fn:GetAddress(), true
    end
    -- By its whole name it can be asked for, which is quicker than going through them all.
    local exact = StaticFindObject(classPath .. ":" .. name)
    if Pieces.IsReal(exact) then
        Connect(exact)
        return isNew
    end
    class:ForEachFunction(function(fn)
        local full = fn:GetFName():ToString()
        local isEvent = full:find("^BndEvt") or full:find("^InpActEvt")
        local isStart = name:sub(-1) == "_" and full:sub(1, #name) == name
        if full == name or isStart or isEvent and full:find(name, 1, true) then Connect(fn) end
    end)
    return isNew
end

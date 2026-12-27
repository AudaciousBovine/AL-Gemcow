--[[
    Tools
    Small jobs that the rest of this mod shares: making another of one of the game's own pieces, following its
    functions, and writing to the log.

    - Tools.Attempt(what, fn) runs something, and writes any problem to the log. Gives back whether it worked.
    - Tools.Follow(classPath, partOfName, callback) runs the callback after the function on that class with that in its
      name. It's safe to call again; it only connects once.
]]

local Tools = {}

local hooked = {}

function Tools.Log(message)
    print("[GemcowSettings] " .. message .. "\n")
end

function Tools.Attempt(what, fn)
    local worked, problem = pcall(fn)
    if not worked then Tools.Log(what .. " didn't work: " .. tostring(problem)) end
    return worked
end

function Tools.IsReal(object)
    return object ~= nil and object:IsValid()
end

-- The game may not have loaded this yet, so load it if it's missing.
function Tools.Load(file)
    local path = file .. "." .. file:match("[^/]+$")
    local object = StaticFindObject(path)
    if not Tools.IsReal(object) then
        LoadAsset(file)
        object = StaticFindObject(path)
    end
    return Tools.IsReal(object) and object or nil
end

-- Makes another of one of the game's own pieces.
function Tools.MakeAnother(class, controller)
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local piece = library:Create(controller, class, controller)
    if not Tools.IsReal(piece) then error("the game didn't make a new " .. class:GetFName():ToString()) end
    return piece
end

function Tools.FindFunction(class, partOfName)
    local found, exact
    class:ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if name == partOfName then exact = fn end
        if name:find(partOfName, 1, true) then found = fn end
    end)
    return exact or found
end

function Tools.Follow(classPath, partOfName, callback)
    local id = classPath .. partOfName
    if hooked[id] then return end
    local class = StaticFindObject(classPath)
    if not Tools.IsReal(class) then return end
    local fn = Tools.FindFunction(class, partOfName)
    if not fn then return end
    hooked[id] = true
    RegisterHook(fn:GetFullName():match("^%S+%s+(.+)$"), function(self)
        Tools.Attempt("Hearing a click", function() callback(self:get()) end)
    end)
end

-- An object's whole name. Use it to find the object again later, since its address can be reused once it's gone.
function Tools.PathOf(object) return object:GetFullName():match("^%S+%s+(.+)$") end

return Tools

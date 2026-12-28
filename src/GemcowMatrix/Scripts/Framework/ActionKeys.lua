--[[
    Action Keys
    Which keys an action is set to. There can be more than one, and any of them works.

    ActionKeys.Read(action) is those, by their names in UE4SS, without any that aren't keys. It's empty while the
    action's feature is off. ActionKeys.Describe(action) is them in words, to notice when they change.
    ActionKeys.IsSame(one, other) is whether two keys can't be told apart. Both sides' Shift are the same to UE4SS.
    An action with a Setting can have a second key in the same place, with Second in front, such as SecondKey for Key.
    See Actions for where an action gets them from.
]]

local GameKeys = require("Framework.GameKeys")
local Keys = require("Framework.Keys")

local ActionKeys = {}

-- Nothing if that's from a feature that's off, or it isn't set to anything.
local function Wanted(action)
    if action.Keys then return action.Keys end
    if action.Key then return { action.Key } end
    local settings = action.Setting and action.Context.Active()
    if not settings then return {} end
    local first, second = settings[action.Setting] or action.Default, settings["Second" .. action.Setting]
    if second == GameKeys.UNBOUND then second = nil end
    return { first, second }
end

function ActionKeys.IsSame(one, other)
    if one == GameKeys.UNBOUND then return false end
    return one == other or GameKeys.Modifier(one) ~= nil and GameKeys.Modifier(one) == GameKeys.Modifier(other)
end

function ActionKeys.Read(action)
    if not action.Context.Active() then return {} end
    local found = {}
    local wanted = Wanted(action)
    if #wanted == 0 then wanted = { action.Default } end
    for i, name in ipairs(wanted) do
        local key = Keys.Read(name, action.AnyHeld)
        if not key and i == 1 then
            action.Context.Log(tostring(name) .. " isn't a key, using " .. action.Default .. " instead.")
            key = Keys.Read(action.Default, action.AnyHeld)
        elseif not key then
            action.Context.Log(tostring(name) .. " isn't a key.")
        end
        local isNew = key ~= nil
        for _, other in ipairs(found) do isNew = isNew and not ActionKeys.IsSame(key, other) end
        if isNew then found[#found + 1] = key end
    end
    return found
end

function ActionKeys.Describe(action)
    if not action.Context.Active() then return "-" end
    local words = {}
    for i, name in ipairs(Wanted(action)) do words[i] = tostring(name) end
    return table.concat(words, "+")
end

return ActionKeys

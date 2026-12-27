--[[
    Action Keys
    Which keys an action is set to. There can be more than one, and any of them works.

    ActionKeys.Read(action) is those, by their names in UE4SS, without any that aren't keys. It's empty while the
    action's feature is off. ActionKeys.Describe(action) is them in words, to notice when they change.
    See Actions for where an action gets them from.
]]

local Keys = require("Framework.Keys")

local ActionKeys = {}

-- Nothing if that's from a feature that's off, or it isn't set to anything.
local function Wanted(action)
    if action.Keys then return action.Keys end
    if action.Key then return { action.Key } end
    local settings = action.Setting and action.Context.Active()
    return { settings and settings[action.Setting] or nil }
end

function ActionKeys.Read(action)
    if not action.Context.Active() then return {} end
    local found, isThere = {}, {}
    local wanted = Wanted(action)
    if #wanted == 0 then wanted = { action.Default } end
    for _, name in ipairs(wanted) do
        local key = Keys.Read(name, action.AnyHeld)
        if not key then
            action.Context.Log(tostring(name) .. " isn't a key, using " .. action.Default .. " instead.")
            key = Keys.Read(action.Default, action.AnyHeld)
        end
        if key and not isThere[key] then found[#found + 1], isThere[key] = key, true end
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

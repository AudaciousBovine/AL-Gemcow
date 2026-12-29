--[[
    Shared
    What every logger needs: the player's controller, names for things, and reading what the game hands us.
]]

local Shared = {}

local ANY_CONTROLLER = "/Script/Engine.PlayerController"

local controller -- the newest one, since the old one stays around for a while after a save loads

function Shared.IsReal(object) return object ~= nil and object:IsValid() end

function Shared.NameOf(object)
    return Shared.IsReal(object) and object:GetClass():GetFName():ToString() or "none"
end

function Shared.IsShowing(widget)
    return Shared.IsReal(widget) and widget:IsVisible()
        and (widget:IsInViewport() or Shared.IsReal(widget:GetParent()))
end

-- The player's controller, or nil. The main menu's is the same kind, but its Pawn is BP_MenuPawn_C.
function Shared.Controller()
    return Shared.IsReal(controller) and controller or nil
end

-- Runs the callback a frame after each new controller, and once at the start if there already is one. Don't hook the
-- engine's functions for this: they don't wait their turn, so a key pressed at the same moment could crash the game.
function Shared.OnController(callback)
    NotifyOnNewObject(ANY_CONTROLLER, function(new)
        ExecuteInGameThreadAfterFrames(1, function()
            if Shared.IsReal(new) then controller = new end
            pcall(callback)
        end)
    end)
    ExecuteInGameThread(function()
        if not Shared.Controller() then controller = FindFirstOf("PlayerController") end
        if Shared.Controller() then pcall(callback) end
    end)
end

-- Something a hook was given, as words.
function Shared.Read(param)
    local ok, words = pcall(function()
        local value = param:get()
        if type(value) ~= "userdata" then return tostring(value) end
        local worked, text = pcall(function() return value:ToString() end)
        return worked and text or Shared.NameOf(value)
    end)
    return ok and words or "?"
end

return Shared

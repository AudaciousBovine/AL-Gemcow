--[[
    Keys
    Listens for a key from a mod's config, such as "R", or "SHIFT+R" for one that needs Shift held.

    Keys.Listen(context, what, name, default, action) runs the action on the game's thread, a moment after the
    press so the game goes first. Any problem is written to the log with what it was for. A key without Shift
    does nothing while Shift is held, so the two can do different things.
    Keys.Read(name) gives back the key and if it needs Shift, or nil if it isn't a key.
]]

local Keys = {}

local CONTROLLER_CLASS = "BP_GCMCPlayerController_C"
local FRAMES_TO_WAIT = 2

local function IsShiftDown()
    local controller = FindFirstOf(CONTROLLER_CLASS)
    if not (controller and controller:IsValid()) then return false end
    return controller:IsInputKeyDown({ KeyName = FName("LeftShift") })
        or controller:IsInputKeyDown({ KeyName = FName("RightShift") })
end

-- Its name in UE4SS, and if it needs Shift.
function Keys.Read(name)
    local withShift, key = tostring(name):upper():gsub("%s", ""):match("^(SHIFT%+)(.+)$")
    key = key or tostring(name):upper()
    return Key[key] and key or nil, withShift ~= nil
end

function Keys.Listen(context, what, name, default, action)
    local key, withShift = Keys.Read(name or default)
    if not key then
        context.Log(tostring(name) .. " isn't a key, using " .. default .. " instead.")
        key, withShift = Keys.Read(default)
    end
    local function OnPress()
        ExecuteInGameThread(function()
            local worked, isShiftDown = pcall(IsShiftDown)
            if not withShift and worked and isShiftDown then return end
            ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
                local ok, problem = pcall(action)
                if not ok then context.Log(what .. " didn't work: " .. tostring(problem)) end
            end)
        end)
    end
    if withShift then
        RegisterKeyBind(Key[key], { ModifierKey.SHIFT }, OnPress)
    else
        RegisterKeyBind(Key[key], OnPress)
    end
end

return Keys

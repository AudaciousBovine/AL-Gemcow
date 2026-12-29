--[[
    Cursor Logger
    Writes down which mouse pointers the game uses, once, when it starts. Lines start with CURSOR.

    A pointer is either a picture file, or a window that follows the mouse. For a picture, the hot spot is the part of
    it that clicks: 0, 0 is its top left corner, and 1, 1 is its bottom right.
]]

local CursorLogger = {}

local SETTINGS = "/Script/Engine.Default__UserInterfaceSettings"
local FRAMES_FIRST = 2 -- so the mod is done loading before this runs
local WINDOWS = { "DefaultCursor", "TextEditBeamCursor", "CrosshairsCursor", "HandCursor", "GrabHandCursor",
    "GrabHandClosedCursor", "SlashedCircleCursor" }

local log

-- Each part by itself, so one that can't be read doesn't stop the rest.
local function Try(what, run)
    local worked, problem = pcall(run)
    if not worked then log("CURSOR couldn't read " .. what .. ": " .. tostring(problem)) end
end

local function PathOf(window)
    local path = window.AssetPath
    return path.PackageName:ToString() .. "." .. path.AssetName:ToString()
end

local function Write()
    local settings = StaticFindObject(SETTINGS)
    if not (settings and settings:IsValid()) then return log("CURSOR the game's settings weren't found.") end
    Try("the pictures", function()
        log("CURSOR pictures: " .. #settings.HardwareCursors)
        settings.HardwareCursors:ForEach(function(kind, picture)
            local info = picture:get()
            log(("CURSOR picture for %s: %s, hot spot %.3f, %.3f"):format(tostring(kind:get()),
                info.CursorPath:ToString(), info.HotSpot.X, info.HotSpot.Y))
        end)
    end)
    Try("the windows", function()
        log("CURSOR windows: " .. #settings.SoftwareCursors)
        settings.SoftwareCursors:ForEach(function(kind, window)
            log(("CURSOR window for %s: %s"):format(tostring(kind:get()), PathOf(window:get())))
        end)
    end)
    for _, name in ipairs(WINDOWS) do
        Try(name, function() log(("CURSOR %s: %s"):format(name, PathOf(settings[name]))) end)
    end
end

function CursorLogger.Start(context)
    log = context.Log
    if context.IsOn() then ExecuteInGameThreadAfterFrames(FRAMES_FIRST, function() Try("anything", Write) end) end
end

return CursorLogger

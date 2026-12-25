--[[
    MenuLogger
    Writes each window that goes on or off the screen, and whether it told anyone. Some don't, so it checks two ways:
    - It looks at everything on the screen a moment after a key, a click or a change, and about once a second.
    - The first time it sees a window, it starts following that window's own open and close functions.
    If a window shows up without its function running, the line says NOT ANNOUNCED.
]]

local Shared = require("Shared")

local MenuLogger = {}

local LIBRARY = "/Script/UMG.Default__WidgetBlueprintLibrary"
local ANY_WINDOW = "/Script/UMG.UserWidget"
local LOOK_AFTER = { 3, 30 } -- frames: right away, and again once anything that fades is done
local FRAMES_BETWEEN_CHECKS = 120
local RECENT = 3 -- seconds
local OPENS = { Construct = true }
local CLOSES = { CustomDestroy = true, Destruct = true }

local open = {} -- by address: the class's name
local windows = {} -- by class name: what's known about it
local isWaiting = {} -- which of the looks in LOOK_AFTER are already on the way
local looks, seconds, slowest = 0, 0, 0
local log

-- Follows a window's own functions. The engine's are left out: hooking those can crash a mod that listens for keys.
local function FollowWindow(window, name)
    local known = { Opened = 0, Closed = 0, Quiet = 0, QuietClose = 0, Has = {}, Ran = {} }
    windows[name] = known
    window:GetClass():ForEachFunction(function(fn)
        local part = fn:GetFName():ToString()
        local path = fn:GetFullName():match("^%S+%s+(.+)$")
        if not (OPENS[part] or CLOSES[part]) or path:find("^/Script/") then return end
        known.Has[#known.Has + 1] = part
        RegisterHook(path, function()
            known.Ran[OPENS[part] and "Open" or "Close"] = os.clock()
            log(("MENU %s ran %s"):format(name, part))
        end)
    end)
    return known
end

local function WasRecent(when) return when ~= nil and os.clock() - when < RECENT end

local function OnOpened(widget, name)
    local known = windows[name]
    if not known then
        known = FollowWindow(widget, name)
        known.Opened = 1
        log(("MENU %s is on the screen. First time, so now following: %s"):format(name,
            #known.Has > 0 and table.concat(known.Has, ", ") or "nothing, IT HAS NO FUNCTIONS FOR IT"))
        return
    end
    known.Opened = known.Opened + 1
    local isQuiet = not WasRecent(known.Ran.Open)
    if isQuiet then known.Quiet = known.Quiet + 1 end
    log(("MENU %s is on the screen%s"):format(name, isQuiet and ", NOT ANNOUNCED" or ""))
end

local function OnClosed(name)
    local known = windows[name]
    known.Closed = known.Closed + 1
    local isQuiet = not WasRecent(known.Ran.Close)
    if isQuiet then known.QuietClose = known.QuietClose + 1 end
    log(("MENU %s is off the screen%s"):format(name, isQuiet and ", NOT ANNOUNCED" or ""))
end

local function Look()
    local controller = Shared.Controller()
    if not controller then return end
    local began = os.clock()
    local list, now = {}, {}
    StaticFindObject(LIBRARY):GetAllWidgetsOfClass(controller, list, StaticFindObject(ANY_WINDOW), true)
    for _, entry in pairs(list) do
        local worked, widget = pcall(function() return entry:get() end)
        if not worked then widget = entry end
        if Shared.IsReal(widget) then now[widget:GetAddress()] = widget end
    end
    for address, name in pairs(open) do
        if not now[address] then
            open[address] = nil
            OnClosed(name)
        end
    end
    for address, widget in pairs(now) do
        if not open[address] then
            open[address] = Shared.NameOf(widget)
            OnOpened(widget, open[address])
        end
    end
    local took = os.clock() - began
    looks, seconds, slowest = looks + 1, seconds + took, math.max(slowest, took)
end

local hasFailed = false
local function TryLook()
    local worked, problem = pcall(Look)
    if worked or hasFailed then return end
    hasFailed = true
    log("Looking at the screen didn't work: " .. tostring(problem))
end

function MenuLogger.LookSoon()
    for i, frames in ipairs(LOOK_AFTER) do
        if not isWaiting[i] then
            isWaiting[i] = true
            ExecuteInGameThreadAfterFrames(frames, function()
                isWaiting[i] = false
                TryLook()
            end)
        end
    end
end

-- Every window seen since the game started, for finding the ones that don't announce themselves.
function MenuLogger.Summary()
    local names = {}
    for name in pairs(windows) do names[#names + 1] = name end
    table.sort(names)
    log(("MENUS seen: %d. A look takes %.2f ms, %.2f at most."):format(#names,
        looks > 0 and seconds / looks * 1000 or 0, slowest * 1000))
    for _, name in ipairs(names) do
        local known = windows[name]
        log(("    %s: opened %d (%d not announced), closed %d (%d not announced), has %s"):format(name,
            known.Opened, known.Quiet, known.Closed, known.QuietClose,
            #known.Has > 0 and table.concat(known.Has, ", ") or "NO FUNCTIONS"))
    end
end

function MenuLogger.Start(context)
    log = context.Log
    local function Again()
        ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_CHECKS, function()
            if context.IsOn() then TryLook() end
            Again()
        end)
    end
    Again()
end

return MenuLogger

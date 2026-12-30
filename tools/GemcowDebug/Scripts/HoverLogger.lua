--[[
    HoverLogger
    Compares two ways to know if the mouse is on a button: the engine's IsHovered, and the button's box on the screen.
    Point at one of our buttons or key boxes and press the mark key. For the next 20 seconds it writes a line each time
    either answer changes, then how often they didn't agree. Pressing the key again starts over. It only looks.
    Lines start with HOVER. KeyLogger writes the clicks, so read the two together.
]]

local Shared = require("Shared")

local HoverLogger = {}

local KINDS = { "Button", "InputKeySelector" } -- the second one is what gets the clicks on a key box
local SECONDS = 20
local LAYOUT = "/Script/UMG.Default__WidgetLayoutLibrary"
local BOXES = "/Script/UMG.Default__SlateBlueprintLibrary"

local context
local turn = 0 -- goes up with each press of the mark key, so the one before stops

local function Log(text) context.Log("HOVER " .. text) end

local function Say(answer) return answer == nil and "?" or answer and "yes" or "no" end

-- By name, since something that's gone can leave another thing at its address.
local function Find(path)
    local piece = StaticFindObject(path)
    return Shared.IsReal(piece) and piece or nil
end

local function Pointed()
    local found, count = nil, 0
    for _, kind in ipairs(KINDS) do
        for _, piece in ipairs(FindAllOf(kind) or {}) do
            if Shared.IsReal(piece) and piece:IsHovered() then
                found, count = found or piece, count + 1
            end
        end
    end
    return found, count
end

local function Mouse() return StaticFindObject(LAYOUT):GetMousePositionOnPlatform() end

-- The box is asked for again each time, so it's never an old one.
local function IsInBox(piece, mouse)
    return StaticFindObject(BOXES):IsUnderLocation(piece:GetCachedGeometry(), { X = mouse.X, Y = mouse.Y })
end

-- Each step by itself and written first, so the log shows which one it was if the game stops there.
local function Describe(piece)
    local function Try(what, read)
        Log("trying " .. what .. ".")
        local worked, answer = pcall(read)
        Log("  " .. what .. ": " .. tostring(answer))
        return worked
    end
    local library = StaticFindObject(BOXES)
    local readsMouse = Try("the mouse", function()
        local mouse = Mouse()
        return ("%.0f, %.0f"):format(mouse.X, mouse.Y)
    end)
    local readsBox = Try("the box's size", function()
        local size = library:GetAbsoluteSize(piece:GetCachedGeometry())
        return ("%.0f x %.0f"):format(size.X, size.Y)
    end)
    Try("the box's corner", function()
        local corner = library:LocalToAbsolute(piece:GetCachedGeometry(), { X = 0, Y = 0 })
        return ("%.0f, %.0f"):format(corner.X, corner.Y)
    end)
    return readsMouse and readsBox and Try("if the mouse is in the box", function()
        return Say(IsInBox(piece, Mouse()))
    end)
end

local function Follow(path, readsBox)
    turn = turn + 1
    local mine, start = turn, os.clock()
    local last, frames, apart, longest, since, spent = nil, 0, 0, 0, nil, 0

    local function Finish(why)
        Log(("done, %s. %d frames, and they didn't agree on %d of them, for %.2f s at the longest.")
            :format(why, frames, apart, longest))
        if readsBox and frames > 0 then
            Log(("reading the mouse and the box took %.3f ms a frame."):format(spent / frames * 1000))
        end
    end

    local function Look()
        if mine ~= turn then return false end
        local now = os.clock()
        local piece = Find(path)
        if not piece then Finish("since it's gone") return false end
        if now - start >= SECONDS then Finish("20 seconds are up") return false end
        if not context.IsOn() then return false end

        local engine = piece:IsHovered()
        local before = os.clock()
        local mouse = Mouse()
        local x, y = mouse.X, mouse.Y
        local box
        if readsBox then box = IsInBox(piece, mouse) end
        spent, frames = spent + os.clock() - before, frames + 1

        if box ~= nil and box ~= engine then
            since, apart = since or now, apart + 1
            longest = math.max(longest, now - since)
        else
            since = nil
        end
        local line = ("engine %s, box %s"):format(Say(engine), Say(box))
        if line ~= last then
            last = line
            Log(("%.2f s: %s, mouse %.0f, %.0f"):format(now - start, line, x, y))
        end
        return true
    end

    local function Again()
        ExecuteInGameThreadAfterFrames(1, function()
            local worked, goesOn = pcall(Look)
            if not worked then return Log("stopped, it went wrong: " .. tostring(goesOn)) end
            if goesOn then Again() end
        end)
    end
    Again()
end

function HoverLogger.Start(given) context = given end

-- Runs with the mark key.
function HoverLogger.Watch()
    local piece, count = Pointed()
    if not piece then return Log("nothing to follow. Point at a button first.") end
    local path = piece:GetFullName():match("^%S+%s+(.+)$")
    Log(("following %s (%d under the mouse) for %d seconds."):format(path, count, SECONDS))
    Follow(path, Describe(piece))
end

return HoverLogger

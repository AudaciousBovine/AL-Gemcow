--[[
    Switch Stations
    While you're sitting at a station, one key moves you to the station on the left and another to the one
    on the right, without standing up.

    Each seat has a place to go when you leave it, which the game uses to bring you back to the faceting
    table from the ore box. This sets it to the next station and then leaves, so the game does the moving.
    It has to be cleared after, or getting up later would send you there again.

    Your character stays where you first sat down, so it's moved along too, to right behind the station you're
    at. You face the way the station's camera does, so your view doesn't turn when you get up.

    Nothing happens while you're holding a tool, typing, or the game won't let you get up.
]]

local SwitchStations = {}

-- From left to right.
local STATIONS = {
    { Name = "Workbench", Class = "BP_Workbench_C" },
    { Name = "Toolbench", Class = "BP_ToolStation_C" },
}

local CONTROLLER_CLASS = "BP_GCMCPlayerController_C"
local CHARACTER_CLASS = "BP_GCMCCharacter_C"
local ENGINE_LIBRARY = "/Script/Engine.Default__GameplayStatics"
local TEXT_BOXES = { "EditableText", "EditableTextBox", "MultiLineEditableText", "MultiLineEditableTextBox" }

-- The key can reach the script before the game has dealt with it, so the game goes first.
local FRAMES_TO_WAIT = 2

-- How often to look if you've arrived, and when to give up.
local FRAMES_BETWEEN_LOOKS, MOST_LOOKS = 5, 80

-- For finding room behind a station, in the game's units, which are centimetres: how far back to look, how far
-- each step is, and how far the game can nudge you before it counts as something being in the way.
local FARTHEST, STEP, NUDGED = 200, 10, 5

local isMoving = false

local function IsReal(object) return object ~= nil and object:IsValid() end

local function IsSame(object, other) return IsReal(object) and object:GetAddress() == other:GetAddress() end

local function ClassName(object) return object:GetClass():GetFName():ToString() end

-- Calls one of the game's functions that gives its answer through a parameter. Nil if it can't be read.
-- More is for any other parameters it has.
local function Ask(object, functionName, answerName, ...)
    local answer, more = {}, table.pack(...)
    local worked = pcall(function() object[functionName](object, answer, table.unpack(more)) end)
    if not worked then return nil end
    return answer[answerName]
end

local function IsTyping()
    for _, class in ipairs(TEXT_BOXES) do
        for _, box in ipairs(FindAllOf(class) or {}) do
            if IsReal(box) and box:HasKeyboardFocus() then return true end
        end
    end
    return false
end

local function NumberOf(seat)
    local class = ClassName(seat)
    for i, station in ipairs(STATIONS) do if station.Class == class then return i end end
    return nil
end

-- Gives back why you can't go right now, or nil if you can.
local function WhatStops(controller, seat)
    if StaticFindObject(ENGINE_LIBRARY):IsGamePaused(controller) then return "the game is paused" end
    if ClassName(seat) == "BP_Workbench_C" and IsReal(seat["Current Tool"]) then return "you're holding a tool" end
    local window = controller.WBP_CharacterWindow
    if IsReal(window) and window:IsInViewport() then return "a menu is open" end
    if IsTyping() then return "you're typing" end
    if not seat["CanReallyLeave?"](seat) then return "the game won't let you get up" end
    return nil
end

-- The nearest station that way that you can use, or nil.
local function FindNext(number, direction, log)
    local last = direction > 0 and #STATIONS or 1
    for i = number + direction, last, direction do
        local station = STATIONS[i]
        local seat = FindFirstOf(station.Class)
        if IsReal(seat) then
            local allowed = Ask(seat, "CanEnterWorkPawn", "Allowed", {}) -- the other one is the reason
            local forbidden = Ask(seat, "IsForbidden", "IsForbidden")
            log(("%s: allowed %s, forbidden %s, hidden %s."):format(
                station.Name, tostring(allowed), tostring(forbidden), tostring(seat.bHidden)))
            if allowed ~= false and not forbidden and not seat.bHidden then return seat, station.Name end
        else
            log(station.Name .. " isn't here.")
        end
    end
    return nil
end

-- Clears where a seat sends you, but only if it's still the place it was set to.
local function Clear(seat, place)
    if IsReal(seat) and IsReal(place) and IsSame(seat.WorkPawnReturnTo, place) then seat.WorkPawnReturnTo = nil end
end

-- Standing up in the right place ------------------------------------------------

-- Gives back whether your character fit there. The game can nudge it over to make it fit, which doesn't count.
local function Put(character, x, y, height, yaw)
    if not character:K2_TeleportTo({ X = x, Y = y, Z = height }, { Pitch = 0.0, Yaw = yaw, Roll = 0.0 }) then
        return false
    end
    local now = character:K2_GetActorLocation()
    return math.abs(now.X - x) <= NUDGED and math.abs(now.Y - y) <= NUDGED
end

-- Moves your character to the closest place behind the station's camera where there's room. It's done while
-- you're seated, so that's where you stand up.
local function BringCharacter(context, seat, name)
    local character = FindFirstOf(CHARACTER_CLASS)
    if not IsReal(character) then return end
    local before = character:K2_GetActorLocation()
    local eye, facing = seat.Camera:K2_GetComponentLocation(), seat.Camera:K2_GetComponentRotation()
    local x, y, pitch, yaw = eye.X, eye.Y, facing.Pitch, facing.Yaw
    local across, down = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
    for back = 0, FARTHEST, STEP do
        if Put(character, x - across * back, y - down * back, before.Z, yaw) then
            seat.ReturnCameraRotation = { Pitch = pitch, Yaw = yaw, Roll = 0.0 }
            context.Log(("Standing %.0f behind the %s, facing %.0f, looking %.0f up."):format(back, name, yaw, pitch))
            return
        end
    end
    character:K2_TeleportTo({ X = before.X, Y = before.Y, Z = before.Z }, { Pitch = 0.0, Yaw = yaw, Roll = 0.0 })
    context.Log("There's no room behind the " .. name .. ", so you'll get up where you were.")
end

-- Waits until you've arrived, then makes sure getting up from there stands you up.
local function WaitToArrive(context, controller, from, to, name, looksLeft)
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, function()
        local worked, problem = pcall(function()
            local isThere = IsReal(controller) and IsReal(to) and IsSame(controller.Pawn, to)
            if not isThere and looksLeft > 0 then
                WaitToArrive(context, controller, from, to, name, looksLeft - 1)
                return
            end
            isMoving = false
            Clear(from, to)
            if not isThere then
                context.Log("Didn't get to the " .. name .. ".")
                return
            end
            if IsReal(to.WorkPawnReturnTo) then
                context.Log("The game would have sent you back from here, so cleared that.")
                Clear(to, from)
            end
            context.Log("Now at the " .. name .. ".")
            BringCharacter(context, to, name)
        end)
        if not worked then
            isMoving = false
            pcall(Clear, from, to)
            context.Log("Arriving didn't work: " .. tostring(problem))
        end
    end)
end

local function Move(context, direction)
    if isMoving or not context.Active() then return end
    local controller = FindFirstOf(CONTROLLER_CLASS)
    local seat = IsReal(controller) and controller.Pawn
    local number = seat and IsReal(seat) and NumberOf(seat)
    if not number then return end -- standing, or somewhere that isn't on the list

    local reason = WhatStops(controller, seat)
    if reason then
        context.Log("Staying here, because " .. reason .. ".")
        return
    end
    local place, name = FindNext(number, direction, context.Log)
    if not place then return end

    context.Log(("Going from the %s to the %s."):format(STATIONS[number].Name, name))
    isMoving = true
    local worked, problem = pcall(function()
        seat.WorkPawnReturnTo = place
        seat:LeaveWorkPawn(false)
    end)
    if not worked then
        isMoving = false
        Clear(seat, place)
        error(problem, 0)
    end
    WaitToArrive(context, controller, seat, place, name, MOST_LOOKS)
end

function SwitchStations.Start(context)
    local settings = context.Active() or {}
    local function Listen(setting, default, direction)
        local name = settings[setting] or default
        if not Key[name] then
            context.Log(tostring(name) .. " isn't a key, using " .. default .. " instead.")
            name = default
        end
        RegisterKeyBind(Key[name], function()
            ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
                local worked, problem = pcall(Move, context, direction)
                if not worked then context.Log("Switching stations didn't work: " .. tostring(problem)) end
            end)
        end)
    end
    Listen("LeftKey", "A", -1)
    Listen("RightKey", "D", 1)
end

return SwitchStations

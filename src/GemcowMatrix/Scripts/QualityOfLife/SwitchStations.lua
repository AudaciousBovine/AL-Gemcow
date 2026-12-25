--[[
    Switch Stations
    While you're sitting at a station, one key moves you to the station on the left and another to the one
    on the right, without standing up.

    Each seat has a place to go when you leave it, which the game uses to bring you back to the faceting
    table from the ore box. This sets it to the next station and then leaves, so the game does the moving.
    It has to be cleared after, or getting up later would send you there again.

    Your character stays where you first sat down, so it's moved along too, to right behind the station you're
    at. You face the way the station's camera does, so your view doesn't turn when you get up.

    The camera glides to stations in the same room. For ones that are farther, the screen fades to black, so it
    doesn't go through walls.

    Nothing happens while you're holding a tool, typing, or the game won't let you get up.
]]

local SwitchStations = {}

-- From left to right. Locked ones are skipped. The game's Quick Move map knows which doors are on the way to a
-- place, so Behind is the name of that place on it. IsFar is for the ones that need the fade.
local STATIONS = {
    { Name = "Jewelry Station", Class = "BP_AdornmentWorkbench_C", Behind = "Jewelry", IsFar = true },
    { Name = "Faceting Table", Class = "BP_FacetingTable_C" },
    { Name = "Workbench", Class = "BP_Workbench_C" },
    { Name = "Toolbench", Class = "BP_ToolStation_C" },
    { Name = "Ore Crusher", Class = "BP_OreCrusher_C" },
    { Name = "Reception", Class = "BP_ReceptionTable_C", IsFar = true },
}

local CONTROLLER_CLASS = "BP_GCMCPlayerController_C"
local CHARACTER_CLASS = "BP_GCMCCharacter_C"
local ENGINE_LIBRARY = "/Script/Engine.Default__GameplayStatics"
local GAME_LIBRARY = "/Game/AGCMC/Misc/FunctionLibraryGCMC.Default__FunctionLibraryGCMC_C"
local TEXT_BOXES = { "EditableText", "EditableTextBox", "MultiLineEditableText", "MultiLineEditableTextBox" }

-- The key can reach the script before the game has dealt with it, so the game goes first.
local FRAMES_TO_WAIT = 2

-- How often to look if you've arrived, and when to give up.
local FRAMES_BETWEEN_LOOKS, MOST_LOOKS = 5, 80

-- For finding room behind a station, in the game's units, which are centimetres: how far back to look, how far
-- each step is, and how far the game can nudge you before it counts as something being in the way.
local FARTHEST, STEP, NUDGED = 200, 10, 5

-- For the fade, in seconds: how long it takes to go black and to come back, how long it stays black, and how
-- long the glide behind it takes compared to normal. It goes over everything else on the screen.
local FADE, STAY_BLACK, QUICK_GLIDE, FADE_LAYER = 0.25, 0.5, 0.05, 2000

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

-- Whether every door on the way to a station is unlocked. The jewellery room's is unlocked by a quest.
local function DoorsAreUnlocked(placeName, log)
    for _, spot in ipairs(FindAllOf("QuickMovePoint") or {}) do
        if IsReal(spot) and spot.PointId:ToString() == placeName then
            local allUnlocked = true
            spot.AccessGates:ForEach(function(_, entry)
                local door = entry:get()
                if IsReal(door) and not (door.CanToggleDoor or door.Opened) then allUnlocked = false end
            end)
            return allUnlocked
        end
    end
    log("The way to " .. placeName .. " couldn't be checked, so it counts as locked.")
    return false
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
            local canReach = not station.Behind or DoorsAreUnlocked(station.Behind, log)
            if allowed ~= false and not forbidden and not seat.bHidden and canReach then return seat, i end
            log("Skipping the " .. station.Name .. (canReach and ", you can't use it yet." or ", its door is locked."))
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
local function WaitToArrive(context, controller, from, to, name, putBack, looksLeft)
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_LOOKS, function()
        local worked, problem = pcall(function()
            local isThere = IsReal(controller) and IsReal(to) and IsSame(controller.Pawn, to)
            if not isThere and looksLeft > 0 then
                WaitToArrive(context, controller, from, to, name, putBack, looksLeft - 1)
                return
            end
            isMoving = false
            Clear(from, to)
            putBack()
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
            pcall(putBack)
            context.Log("Arriving didn't work: " .. tostring(problem))
        end
    end)
end

-- Makes the glide quick for the seats you're leaving and going to. Gives back what puts them back to normal.
local function MakeQuick(...)
    local before = {}
    for _, seat in ipairs({ ... }) do
        before[#before + 1] = { Seat = seat, Glide = seat.BlendDuration }
        seat.BlendDuration = seat.BlendDuration * QUICK_GLIDE
    end
    return function()
        for _, was in ipairs(before) do if IsReal(was.Seat) then was.Seat.BlendDuration = was.Glide end end
    end
end

local function Go(context, controller, seat, place, name, isFar)
    local putBack = function() end
    local worked, problem = pcall(function()
        if isFar then putBack = MakeQuick(seat, place) end
        seat.WorkPawnReturnTo = place
        seat:LeaveWorkPawn(false)
    end)
    if not worked then
        isMoving = false
        Clear(seat, place)
        putBack()
        error(problem, 0)
    end
    WaitToArrive(context, controller, seat, place, name, putBack, MOST_LOOKS)
end

-- Waits until the screen's black. You could have got up or opened something by then, so it checks again.
local function GoWhenBlack(context, controller, seat, place, name, startedAt)
    ExecuteInGameThreadAfterFrames(1, function()
        local worked, problem = pcall(function()
            if os.clock() - startedAt < FADE then
                GoWhenBlack(context, controller, seat, place, name, startedAt)
                return
            end
            if not (IsReal(controller) and IsReal(seat) and IsReal(place) and IsSame(controller.Pawn, seat))
                or WhatStops(controller, seat) then
                isMoving = false
                context.Log("Something changed during the fade, so staying here.")
                return
            end
            Go(context, controller, seat, place, name, true)
        end)
        if not worked then
            isMoving = false
            context.Log("Going there didn't work: " .. tostring(problem))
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
    local place, placeNumber = FindNext(number, direction, context.Log)
    if not place then return end

    local from, to = STATIONS[number], STATIONS[placeNumber]
    context.Log(("Going from the %s to the %s."):format(from.Name, to.Name))
    isMoving = true
    if not (from.IsFar or to.IsFar) then
        Go(context, controller, seat, place, to.Name, false)
        return
    end
    local worked, problem = pcall(function()
        StaticFindObject(GAME_LIBRARY):BlackFadeInOut(FADE_LAYER, FADE, FADE, STAY_BLACK, controller)
    end)
    if not worked then context.Log("The fade didn't work: " .. tostring(problem)) end
    GoWhenBlack(context, controller, seat, place, to.Name, os.clock())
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

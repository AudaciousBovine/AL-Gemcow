--[[
    Put Tool Down
    While you're holding a tool at the Workbench or Reception, one key puts it back where it last was: its place
    on the table, or the toolbox if that's where you got it.

    The game doesn't remember where a tool was, so this does. It looks when you sit down, and each time a tool
    is put down. It's only kept until the game closes, since the tools are still in their places next time.
]]

local Busy = require("Framework.Busy")
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local Seats = require("Framework.Seats")

local PutToolDown = {}

local IsReal = Pieces.IsReal
local CONTROLLER_CLASS = "BP_GCMCPlayerController_C"
local BENCHES = { BP_Workbench_C = true, BP_ReceptionTable_C = true } -- where you can hold a tool

-- The game's own numbers: for holding a tool still, and for why one was let go of.
local HOLDING = 3
local PUT_IN_TOOLBOX, PLACED, YOU_GOT_UP, USED_UP = 0, 1, 3, 4

-- A tool farther than this from the bench isn't on it, in the game's units, which are centimetres.
local ON_THE_BENCH = 300

-- The key can reach the script before the game has dealt with it, so the game goes first.
local FRAMES_TO_WAIT = 2
local FRAMES_TO_SETTLE = 60 -- how long until a tool that was let go of has stopped moving

local places = {} -- where each tool was, found by its address
local offsets = {} -- how far each kind of tool ends up from the place it's sent to
local puttingDown -- the address of the one our key is putting back
local knownController -- a different one means another save was loaded

local function ClassName(object) return object:GetClass():GetFName():ToString() end

local function PlaceOf(object)
    local place = object:K2_GetActorLocation()
    return { X = place.X, Y = place.Y, Z = place.Z }
end

local function Words(place) return ("%.0f, %.0f, %.0f"):format(place.X, place.Y, place.Z) end

local function Minus(place, other) return { X = place.X - other.X, Y = place.Y - other.Y, Z = place.Z - other.Z } end

local function Distance(place, other)
    local by = Minus(place, other)
    return math.sqrt(by.X ^ 2 + by.Y ^ 2 + by.Z ^ 2)
end

-- The bench you're sitting at and its part that holds tools, or nil.
local function Bench()
    local controller = FindFirstOf(CONTROLLER_CLASS)
    local bench = IsReal(controller) and controller.Pawn
    if not (bench and IsReal(bench)) or not BENCHES[ClassName(bench)] then return nil end
    if not IsReal(bench.ToolHandling) then return nil end
    return bench, bench.ToolHandling, controller
end

local function IsHeld(hands, tool)
    return IsReal(hands.HeldTool) and hands.HeldTool:GetAddress() == tool:GetAddress()
end

-- Remembering ------------------------------------------------------------------

-- Tools that are already remembered are left alone. If you got up while holding one, the game left it in the
-- middle, but that isn't where you had it.
local function LookAtBench(bench, hands)
    local middle = bench:K2_GetActorLocation()
    for _, tool in ipairs(FindAllOf("BP_Tool_C") or {}) do
        if IsReal(tool) and not places[tool:GetAddress()] and not tool.IsPhantom and not tool.IsCameraState
            and not IsHeld(hands, tool) and Distance(tool:K2_GetActorLocation(), middle) <= ON_THE_BENCH then
            places[tool:GetAddress()] = { Place = PlaceOf(tool) }
        end
    end
end

-- It's still on its way down when this runs, so its place is read once it has stopped.
local function OnLetGo(hands, tool, reason)
    local address = tool:GetAddress()
    if reason == PUT_IN_TOOLBOX or reason == USED_UP then
        places[address] = nil
        return
    end
    if reason == YOU_GOT_UP or address == puttingDown then return end
    local entry = {}
    places[address] = entry
    ExecuteInGameThreadAfterFrames(FRAMES_TO_SETTLE, function()
        pcall(function()
            if entry.Place or places[address] ~= entry or not IsReal(tool) or IsHeld(hands, tool) then return end
            entry.Place = PlaceOf(tool)
        end)
    end)
end

-- For one that's picked up again before it was read.
local function OnPickedUp(tool)
    local entry = places[tool:GetAddress()]
    if entry and not entry.Place then entry.Place = PlaceOf(tool) end
end

-- Putting it down --------------------------------------------------------------

local function PutDown(context)
    if not context.Active() then return end
    local bench, hands, controller = Bench()
    local tool = bench and hands.HeldTool
    if not (tool and IsReal(tool)) or hands:GetState() ~= HOLDING then return end

    local reason = Busy(controller)
    if reason then
        context.Log("Not putting the tool down, because " .. reason .. ".")
        return
    end

    local address, class = tool:GetAddress(), ClassName(tool)
    local wanted = places[address] and places[address].Place
    -- One left on the other bench came here through the toolbox.
    if wanted and Distance(wanted, bench:K2_GetActorLocation()) > ON_THE_BENCH then wanted = nil end
    if not wanted then
        -- It hasn't been seen on this bench, so it's from the toolbox. The place isn't used for that.
        context.Log("Putting the " .. class .. " back in the toolbox.")
        hands:RequestRelease(PUT_IN_TOOLBOX, PlaceOf(tool))
        return
    end
    local place = offsets[class] and Minus(wanted, offsets[class]) or wanted
    puttingDown = address -- it's going back to a place that's known already
    context.Log(("Putting the %s down where it was: %s."):format(class, Words(wanted)))
    hands:RequestRelease(PLACED, { X = place.X, Y = place.Y, Z = place.Z })

    ExecuteInGameThreadAfterFrames(FRAMES_TO_SETTLE, function()
        if puttingDown == address then puttingDown = nil end
        pcall(function()
            if not IsReal(tool) or IsHeld(hands, tool) then return end
            local now = PlaceOf(tool)
            offsets[class] = Minus(now, place)
            context.Log(("It's at %s now, %.1f away from there."):format(Words(now), Distance(now, wanted)))
        end)
    end)
end

function PutToolDown.Start(context)
    local function Attempt(what, fn)
        local worked, problem = pcall(fn)
        if not worked then context.Log(what .. " didn't work: " .. tostring(problem)) end
    end

    -- What the game gives has to be unwrapped first.
    local function FollowLetGo(hands, tool, reason)
        if IsReal(tool:get()) then OnLetGo(hands, tool:get(), reason:get()) end
    end
    local function FollowPickedUp(_, tool)
        if IsReal(tool:get()) then OnPickedUp(tool:get()) end
    end

    local function OnSatDown()
        local controller = FindFirstOf(CONTROLLER_CLASS)
        if IsReal(controller) and controller:GetAddress() ~= knownController then
            places, knownController = {}, controller:GetAddress()
        end
        local bench, hands = Bench()
        if not bench then return end
        LookAtBench(bench, hands)
        local class = hands:GetClass():GetFullName():match("^%S+%s+(.+)$")
        Follow(class, "ReceiveToolReleased", FollowLetGo, Attempt)
        Follow(class, "ReceiveHeldToolChanged", FollowPickedUp, Attempt)
    end

    -- Sitting down is when you take control of the bench.
    Seats.Follow(function()
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function() Attempt("Looking at the bench", OnSatDown) end)
    end)

    local settings = context.Active() or {}
    local name = settings.Key or "W"
    if not Key[name] then
        context.Log(tostring(name) .. " isn't a key, using W instead.")
        name = "W"
    end
    RegisterKeyBind(Key[name], function()
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            Attempt("Putting the tool down", function() PutDown(context) end)
        end)
    end)
end

return PutToolDown

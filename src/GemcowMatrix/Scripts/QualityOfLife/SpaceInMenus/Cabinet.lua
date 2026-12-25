--[[
    Cabinet
    At a locked display cabinet, hold the key to unlock it. It has just the one button, so you don't have to point.
]]

local Hold = require("Framework.Hold")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local Cabinet = {}

local IsReal = Pieces.IsReal
local CABINET = "Display Cabinet"
local HOLD_KEY = "SpaceBar" -- the game's name for it
local SECONDS_TO_HOLD = 1
local LINE_MATERIAL = "/Game/AGCMC/OreAndGem/FacetTable/Assets/MI_UIProgress_Upgrade"
local LINE_HEIGHT, LINE_EDGES = 3, { Left = 3, Top = 0, Right = 3, Bottom = 3 } -- the same as the game's
local FRAMES_BETWEEN_TRIES, FRAMES_TO_PREPARE = 5, 600
local CABINET_UNLOCK_STEP = "BndEvt__BP_DisplayCabinetCtl_CabinetRuntime_K2Node_ComponentBoundEvent_1"
    .. "_DisplayCabinetSimpleEvent__DelegateSignature"

-- The line that fills along the bottom of the button. The game keeps setting its own back to empty when the mouse
-- isn't holding it, so this puts one just like it in the same place. Gives back the line and what fills it.
local lines = {} -- for each unlock window, by its address
local function LineFor(window)
    local known = lines[window:GetAddress()]
    if known and IsReal(known.Line) and IsReal(known.Material) then return known.Line, known.Material end
    local onButton = window.HoldProgressImage:GetParent():GetParent()
    local line = Pieces.Plain("Image", window)
    line:SetBrushFromMaterial(Pieces.Load(LINE_MATERIAL))
    local material = line:GetDynamicMaterial()
    material:SetScalarParameterValue(FName("UpperBound"), 0) -- empty
    line:SetVisibility(Pieces.CLICK_THROUGH)
    Pieces.Layer(onButton, Pieces.InBox(window, line, nil, LINE_HEIGHT), Pieces.FILL, Pieces.DOWN, LINE_EDGES)
    lines[window:GetAddress()] = { Line = line, Material = material }
    return line, material
end

-- A new line takes a moment to show up, so it's made when you sit down at a locked cabinet, not on your first press.
-- The cabinet's window opens a little after that, so this tries for a while.
local function Prepare(framesLeft)
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN_TRIES, function()
        local worked, isDone = pcall(function()
            if not State.IsIn(CABINET) then return true end
            local seat = State.Player().Pawn
            if seat.Unlocked or not IsReal(seat.CabinetRuntime) then return true end
            local window = seat.CabinetRuntime.UnlockWidget
            if not (IsReal(window) and IsReal(window.HoldProgressImage)) then return false end
            LineFor(window)
            return true
        end)
        if worked and not isDone and framesLeft > 0 then Prepare(framesLeft - FRAMES_BETWEEN_TRIES) end
    end)
end

-- The cabinet's button is asked in a way Lua can't answer, so this fills its bar and then runs the same step the
-- game does when it's full. That step takes the payment.
function Cabinet.Hold(context)
    local owner = State.Player().Pawn
    if owner.Unlocked then return end
    local cabinet = owner.CabinetRuntime
    if not IsReal(cabinet) then
        context.Log("This cabinet has no unlock step.")
        return
    end
    if not cabinet.Affordable then
        context.Log("The cabinet can't be unlocked yet.")
        return
    end
    local line, material
    local drew, problemDrawing = pcall(function() line, material = LineFor(cabinet.UnlockWidget) end)
    if not drew then context.Log("Drawing the line didn't work: " .. tostring(problemDrawing)) end
    local function ShowProgress(amount)
        if not (drew and IsReal(line) and IsReal(material)) then return end
        material:SetScalarParameterValue(FName("UpperBound"), amount)
    end
    local isHolding = Hold.Key(HOLD_KEY, function(seconds)
        if owner.Unlocked then return true end
        ShowProgress(math.min(seconds / SECONDS_TO_HOLD, 1))
        if seconds < SECONDS_TO_HOLD then return false end
        if cabinet.Affordable then
            context.Log("Unlocking the cabinet.")
            owner[CABINET_UNLOCK_STEP](owner)
        end
        return true
    end, function(seconds, problem)
        ShowProgress(0)
        context.Log(("Held for %.1f seconds at the cabinet.%s"):format(seconds, problem and " " .. problem or ""))
    end)
    context.Log(isHolding and "Holding to unlock the cabinet." or Hold.CANT_SEE_KEY)
end

function Cabinet.Start(context)
    local wasThere = false
    State.Follow(function()
        local isThere = State.Top() == CABINET
        if isThere and not wasThere and context.Active() then Prepare(FRAMES_TO_PREPARE) end
        wasThere = isThere
    end)
end

return Cabinet

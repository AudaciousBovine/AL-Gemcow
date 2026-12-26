--[[
    Crouch
    A key to crouch, and to stand up again. The game has everything for it already, down to how you walk, but no key.

    You stand up when you sit down at a station. If there's no room to stand, the game does it as soon as there is.

    The game makes you shorter all at once, and your view goes with it. So this holds your view where it was, then lets
    it slide to where it should be. Pressing the key again partway turns it around.
]]

local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local IsReal = require("Framework.Pieces").IsReal
local State = require("Framework.State.State")

local Crouch = {}

local SECONDS = 0.4 -- how long the view takes
local CLOSE = 0.01 -- two heights this near are the same

local crouched -- your character, while it's meant to be crouching
local standing -- half of how tall it is standing up, which is how the game measures it

-- The view -----------------------------------------------------------------------

local slide -- while the view is moving: whose it is, how tall it looks like you are, and where it's going

local function HeightOf(character) return character.CapsuleComponent:GetScaledCapsuleHalfHeight() end

local function IsNear(a, b) return math.abs(a - b) < CLOSE end

-- Moves the view up or down from where the game has it. If the game has moved it since last time, go from there.
local function MoveView(offset)
    local camera = slide.Character.Camera
    local now = camera.RelativeLocation
    if not (slide.Set and IsNear(now.X, slide.Set.X) and IsNear(now.Y, slide.Set.Y) and IsNear(now.Z, slide.Set.Z)) then
        slide.Own = { X = now.X, Y = now.Y, Z = now.Z }
    end
    local own = slide.Own
    slide.Set = { X = own.X, Y = own.Y, Z = own.Z + offset }
    camera:K2_SetRelativeLocation(slide.Set, false, {}, false)
end

-- Fast at first, then it settles. Height is how tall you are when the next picture is drawn.
local function Slide(height)
    if not IsNear(height, slide.To) then
        slide.From, slide.To, slide.Since = slide.Looks, height, os.clock()
    end
    local left = math.max(0, 1 - (os.clock() - slide.Since) / SECONDS)
    slide.Looks = slide.To + (slide.From - slide.To) * left ^ 3
    MoveView(slide.Looks - height)
    return left > 0
end

local function KeepSliding(attempt)
    ExecuteInGameThreadAfterFrames(1, function()
        local isMoving = false
        attempt("Moving the view", function()
            if not IsReal(slide.Character) then return end
            local height = slide.Next or HeightOf(slide.Character)
            slide.Next = nil
            isMoving = Slide(height)
        end)
        if isMoving then return KeepSliding(attempt) end
        slide = nil
    end)
end

-- Before the game changes your height, which it does right after this, so the view never jumps.
local function StartSliding(character, height, attempt)
    if character.CharacterMovement:IsFalling() then return end -- it doesn't move the view in the air
    local isNew = not slide
    if isNew then
        local now = HeightOf(character)
        slide = { Character = character, Looks = now, From = now, To = now, Since = os.clock() }
    end
    slide.Next = height -- KeepSliding can still run before the game has changed it
    Slide(height)
    if isNew then KeepSliding(attempt) end
end

-- Crouching ------------------------------------------------------------------------

local function StandUp()
    if IsReal(crouched) then crouched:UnCrouch(false) end
    crouched = nil
end

local function Toggle(attempt)
    if IsReal(crouched) then
        StartSliding(crouched, standing, attempt)
        return StandUp()
    end
    local controller = State.Player()
    local character = controller and controller.Character
    if not IsReal(character) then return end
    if not character.bIsCrouched then standing = HeightOf(character) end
    StartSliding(character, character.CharacterMovement.CrouchedHalfHeight, attempt)
    character:Crouch(false)
    crouched = character
end

function Crouch.Start(context)
    local Attempt = context.Attempt

    Actions.Add({
        What = "Crouching", Row = "Crouch", Setting = "Key", Default = "LEFT_CONTROL", AnyHeld = true, In = "World",
        Context = context, Run = function() Toggle(Attempt) end,
    })
    ExtraKeyRows.Add({
        Name = "Crouch", Words = "Mod.Crouch", Info = "Mod.CrouchKey.Info", Setting = "Features.Crouch.Key",
        IsAny = true, Context = context,
    })
    State.Follow(function()
        if crouched and (State.Is("Loading") or State.Is("Sitting")) then Attempt("Standing up", StandUp) end
    end)
    Crouch.OnSettingsChanged = function()
        if crouched and not context.Active() then Attempt("Standing up", StandUp) end
    end
end

return Crouch

--[[
    Hold
    Lets a key hold down one of the game's buttons, for ones you hold to unlock. The game asks the button if it's
    being pressed, so while you hold the key, the answer is yes for that button.

    Hold.Button(button, key, onLetGo) holds it until you let go of the key.
    Hold.Key(key, eachFrame, onLetGo) only follows the key. eachFrame gets how many seconds it's been held, and
    gives back true to stop. onLetGo gets the seconds too, and the problem if there was one. Both give back false
    if the key isn't down.
]]

local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local Hold = {}

Hold.CANT_SEE_KEY = "The game couldn't see the key being held here. It should next time." -- for the log

local LIBRARY = "/Script/UMG.Default__WidgetBlueprintLibrary"
local ASKS_IF_PRESSED = "/Script/UMG.Button:IsPressed"

local held -- the address of the button being held, or nil
local isFollowing = false
local preHook, postHook -- the numbers for our hook while it's on

local function IsDown(key)
    local controller = State.Player()
    return controller ~= nil and controller:IsInputKeyDown({ KeyName = FName(key) })
end

local function IsHeld(self) return held ~= nil and self:get():GetAddress() == held end

-- Only on while a button is being held. This is one of the engine's functions, which don't wait their turn, so
-- another of the mod's keys pressed at the same moment could crash the game. See Watch.
local function Listen()
    if preHook then return end
    preHook, postHook = RegisterHook(ASKS_IF_PRESSED, function(self)
        if IsHeld(self) then return true end
    end, function(self, answer)
        if not IsHeld(self) then return end
        pcall(function() answer:set(true) end)
        return true
    end)
end

local function StopListening()
    if not preHook then return end
    UnregisterHook(ASKS_IF_PRESSED, preHook, postHook)
    preHook, postHook = nil, nil
end

function Hold.Key(key, eachFrame, onLetGo)
    if isFollowing then return true end
    if not IsDown(key) then
        -- Something else on the screen has the keyboard. Giving it back to the game means the next press works.
        StaticFindObject(LIBRARY):SetFocusToGameViewport()
        return false
    end
    isFollowing = true
    local since = os.clock()
    local function Again()
        ExecuteInGameThreadAfterFrames(1, function()
            local worked, isDone = pcall(function()
                return not IsDown(key) or (eachFrame and eachFrame(os.clock() - since))
            end)
            if worked and not isDone then return Again() end
            isFollowing = false
            if onLetGo then pcall(onLetGo, os.clock() - since, not worked and tostring(isDone) or nil) end
        end)
    end
    Again()
    return true
end

function Hold.Button(button, key, onLetGo)
    if isFollowing then return true end
    local address = button:GetAddress()
    local isHolding = Hold.Key(key, function()
        held = address
        return not Pieces.IsReal(button)
    end, function(seconds)
        held = nil
        StopListening()
        if onLetGo then onLetGo(seconds) end
    end)
    if isHolding then Listen() end
    return isHolding
end

return Hold

--[[
    KeyLogger
    Writes each key you press, and how long you held it. Also says when the game can't see a key that's down, since
    holds and taps won't work there. Only hears keys while the game's window is the one you're using.
]]

local Shared = require("Shared")

local KeyLogger = {}

local HOLD_SECONDS = 0.25
local FRAMES_TO_SEE_IT = 3

-- Each key's name in UE4SS, and in the game if it's different.
local KEYS = {
    SPACE = "SpaceBar", TAB = "Tab", ESCAPE = "Escape", RETURN = "Enter", DEL = "Delete", BACKSPACE = "BackSpace",
    ONE = "One", TWO = "Two", THREE = "Three", FOUR = "Four", FIVE = "Five", SIX = "Six",
}
for letter in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):gmatch(".") do KEYS[letter] = letter end
for number = 1, 12 do KEYS["F" .. number] = "F" .. number end

-- UE4SS has no names for these as keys of their own, only as modifiers. The number is the same for both.
local BY_THEMSELVES = { SHIFT = "LeftShift", CONTROL = "LeftControl" }

-- Only written when they're clicked. Menus keep clicks to themselves, so the game can't say how long they're held.
local CLICKS = {
    LEFT_MOUSE_BUTTON = "Left click", RIGHT_MOUSE_BUTTON = "Right click", MIDDLE_MOUSE_BUTTON = "Middle click",
}

local following = {} -- the keys that are down

local function Follow(context, name, label)
    if following[name] then return end
    following[name] = true
    local since, frames, wasSeen, saidHold = os.clock(), 0, false, false

    local function Look()
        frames = frames + 1
        local seconds = os.clock() - since
        local controller = Shared.Controller()
        local isDown = controller and controller:IsInputKeyDown({ KeyName = FName(name) })
        if isDown then
            wasSeen = true
            if seconds >= HOLD_SECONDS and not saidHold then
                saidHold = true
                context.Log("KEY " .. label .. " held")
            end
            return true
        end
        if not wasSeen and frames < FRAMES_TO_SEE_IT then return true end
        context.Log(wasSeen and ("KEY %s up after %.2f s"):format(label, seconds)
            or "KEY " .. label .. ": the game can't see it here, so no hold or tap")
        context.LookSoon()
        return false
    end

    local function Again()
        ExecuteInGameThreadAfterFrames(1, function()
            local worked, isStillDown = pcall(Look)
            if worked and isStillDown then return Again() end
            following[name] = nil
        end)
    end
    Again()
end

-- UE4SS only runs a key's callback when exactly these modifiers are down, so each one is asked for by itself.
local MODIFIERS = {
    { Words = "" },
    { Words = "Shift + ", Needed = { ModifierKey.SHIFT } },
    { Words = "Ctrl + ", Needed = { ModifierKey.CONTROL } },
}

local function Listen(context, key, needed, words, whenPressed)
    local function OnPress()
        ExecuteInGameThread(function()
            if not context.IsOn() then return end
            context.Log("KEY " .. words .. " down")
            context.LookSoon()
            if whenPressed then whenPressed() end
        end)
    end
    if needed then RegisterKeyBind(key, needed, OnPress) else RegisterKeyBind(key, OnPress) end
end

function KeyLogger.Start(context)
    for _, modifier in ipairs(MODIFIERS) do
        for key, name in pairs(KEYS) do
            local words = modifier.Words .. name
            if Key[key] and key ~= context.MarkKey then
                Listen(context, Key[key], modifier.Needed, words, function() Follow(context, name, words) end)
            end
        end
        for key, name in pairs(CLICKS) do Listen(context, Key[key], modifier.Needed, modifier.Words .. name) end
    end
    for modifier, name in pairs(BY_THEMSELVES) do
        local number = ModifierKey[modifier] -- pressing it counts as holding it too
        Listen(context, number, { number }, name, function() Follow(context, name, name) end)
    end
end

return KeyLogger

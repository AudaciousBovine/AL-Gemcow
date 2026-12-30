--[[
    QuestionLogger
    Writes each yes or no window the game opens: its words as the game has them, which layer it's on, what its buttons
    say, and what's waiting for each one. Then how it was closed. It only looks. Lines start with QUESTION.
]]

local Shared = require("Shared")

local QuestionLogger = {}

local WINDOWS = {
    "/Game/AGCMC/UIMisc/WBPs/WBP_ConfirmWindow.WBP_ConfirmWindow_C",
    "/Game/AGCMC/Tutorial/RockSample/WBP_TutorialConfirmWindow.WBP_TutorialConfirmWindow_C",
}
local VIEWPORT = "GameViewportSubsystem" -- the engine's own list of what's on the screen
local BUTTONS = { "Confirm", "Cancel" }
local FRAMES_TO_WAIT = 2 -- whoever asks starts waiting for the answer just after the window opens

local context
local followed = {} -- the address of each function that's being followed

local function Log(text) context.Log("QUESTION " .. text) end

-- One thing about it, or why it couldn't be read.
local function Ask(fn)
    local worked, answer = pcall(fn)
    return worked and tostring(answer) or "? (" .. tostring(answer):sub(1, 120) .. ")"
end

local function LayerOf(window)
    return Ask(function() return FindFirstOf(VIEWPORT):GetWidgetSlot(window).ZOrder end)
end

-- What runs when that button is pressed. A window that's only a message shouldn't have anything for Confirm.
local function WaitingFor(window, name)
    return Ask(function()
        local waiting = window[name]
        local kind = type(waiting) == "userdata" and waiting.type and waiting:type() or type(waiting)
        local all = waiting:GetBindings()
        local words = {}
        for _, one in ipairs(all) do
            words[#words + 1] = Ask(function()
                return Shared.NameOf(one.Object) .. "." .. one.FunctionName:ToString()
            end)
        end
        return ("%s with %d [%s]"):format(kind, #all, table.concat(words, ", "))
    end)
end

local function Write(window)
    if not Shared.IsReal(window) then return Log("it was gone right away.") end
    Log(('%s, layer %s, says "%s"'):format(Shared.NameOf(window), LayerOf(window),
        Ask(function() return window.TextDescription:ToString() end)))
    for _, name in ipairs(BUTTONS) do
        Log(('  %s says "%s", waiting: %s'):format(name,
            Ask(function() return window["Button_" .. name].ButtonText:ToString() end), WaitingFor(window, name)))
    end
end

local function Follow(path, callback)
    local step = StaticFindObject(path)
    if not Shared.IsReal(step) or followed[path] == step:GetAddress() then return end
    followed[path] = step:GetAddress()
    RegisterHook(path, function(self)
        if context.IsOn() then pcall(callback, self:get()) end
    end)
end

-- The buttons' functions have a number in their names that an update can change.
local function FollowClosing(class)
    StaticFindObject(class):ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        local button = name:match("^BndEvt__.*_(Button_%a+)_")
        if button or name == "Esc_Handle" then
            Follow(class .. ":" .. name, function() Log("answered with " .. (button or "Escape or a key") .. ".") end)
        end
    end)
end

local function Connect()
    for _, class in ipairs(WINDOWS) do
        if not Shared.IsReal(StaticFindObject(class)) then LoadAsset(class:match("^[^.]+")) end
        Follow(class .. ":Construct", function(window)
            ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function() pcall(Write, window) end)
        end)
        FollowClosing(class)
    end
end

function QuestionLogger.Start(given)
    context = given
    Shared.OnController(function()
        local worked, problem = pcall(Connect)
        if not worked then Log("couldn't be followed: " .. tostring(problem)) end
    end)
end

return QuestionLogger

--[[
    Question
    The game's "are you sure" window, such as before an ore is discarded. Continue presses Confirm, with Quick Action
    held too if that changes something. Dismiss and Get Up press Cancel. GameQuestion has our own look for it, and these
    still press the game's buttons behind that.

    - Question.Start(context) notes each one as it opens, so it never has to be searched for.
    - Question.Use(context, isCareful) confirms it. IsCareful is whether Quick Action was held.
    - Question.Cancel() cancels it, and gives back whether it could.
    - Question.Button(isCareful) is the button for confirming, if that's how to press it. Question.CancelButton() is the
      other one.
]]

local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local QuestionKind = require("Framework.QuestionKind")
local State = require("Framework.State.State")

local Question = {}

Question.NAME = "Question" -- what it's called in Menus
local CLASS = "/Game/AGCMC/UIMisc/WBPs/WBP_ConfirmWindow.WBP_ConfirmWindow_C"
local SECONDS_TO_FADE = 1 -- it's still there for a moment after you answer, and a second press shouldn't count

local opened = {} -- the name of each one that may still be there, from the oldest
local answered, answeredAt = nil, -math.huge -- the last window's address, and when

local function OnOpens(window)
    local path = ByName.PathOf(window)
    for i = #opened, 1, -1 do
        if opened[i] == path or not ByName.Find(opened[i]) then table.remove(opened, i) end
    end
    opened[#opened + 1] = path
end

local function OpenWindow()
    for i = #opened, 1, -1 do -- the newest is on top
        local window = ByName.Find(opened[i])
        if window and Pieces.IsShowing(window) then
            local isDone = window:GetAddress() == answered and os.clock() - answeredAt < SECONDS_TO_FADE
            return not isDone and window or nil
        end
    end
    return nil
end

local function ButtonNamed(name)
    local window = OpenWindow()
    return window and window[name], window
end

local function Answer(name)
    local button, window = ButtonNamed(name)
    if not button or not PressOnce(button) then return false end
    answered, answeredAt = window:GetAddress(), os.clock()
    return true
end

function Question.Button(isCareful)
    local button, window = ButtonNamed("Button_Confirm")
    return button and QuestionKind.IsSafe(window) ~= isCareful and button or nil
end

function Question.CancelButton() return (ButtonNamed("Button_Cancel")) end

function Question.Use(context, isCareful)
    if not isCareful then
        local window = OpenWindow()
        if not window or not QuestionKind.IsSafe(window) then return end
    end
    if Answer("Button_Confirm") then context.Log("Answered the question with Confirm.") end
end

function Question.Cancel() return Answer("Button_Cancel") end

function Question.Start(context)
    local function Connect()
        context.Attempt("Following the game's questions, for the keys", function()
            Pieces.Class(CLASS) -- so it's loaded, since it can't be followed until then
            Follow(CLASS, "Construct", OnOpens, context.Attempt)
        end)
    end
    State.OnArrive(Connect)
    ExecuteInGameThread(Connect)
end

return Question

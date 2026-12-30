--[[
    Question
    The game's "are you sure" window, such as before an ore is discarded. Continue presses Confirm, and Dismiss and
    Get Up press Cancel. GameQuestion has our own look for it, and these still press the game's buttons behind that.

    - Question.Use(context) confirms it, and Question.Cancel() cancels it. That one gives back whether it could.
    - Question.Button() and Question.CancelButton() are the buttons those press.
]]

local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")

local Question = {}

Question.NAME = "Question" -- what it's called in Menus
local CLASS = "WBP_ConfirmWindow_C"
local SECONDS_TO_FADE = 1 -- it's still there for a moment after you answer, and a second press shouldn't count

local answered, answeredAt = nil, -math.huge -- the last window's address, and when

local function OpenWindow()
    for _, window in ipairs(FindAllOf(CLASS) or {}) do
        if Pieces.IsShowing(window) then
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

function Question.Button() return (ButtonNamed("Button_Confirm")) end

function Question.CancelButton() return (ButtonNamed("Button_Cancel")) end

function Question.Use(context)
    if Answer("Button_Confirm") then context.Log("Answered the question with Confirm.") end
end

function Question.Cancel() return Answer("Button_Cancel") end

return Question

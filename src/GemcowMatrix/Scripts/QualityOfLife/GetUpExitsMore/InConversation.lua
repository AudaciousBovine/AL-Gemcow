--[[
    InConversation
    Get Up while you're talking to someone or reading a stele. The game would stand you up and leave the conversation
    open, so this keeps you seated until it's over, and leaves it the way you would.

    Some answers take you somewhere else, like the ore box. The game only cleans up after those if you're free to get
    up, so this lets go as soon as you press the mouse on one, and keeps you seated again if you're still talking.

    InConversation.Start(uses) gets IsAllowed, Log and Attempt from GetUpExitsMore.
    - OnChange() is for when something has opened or closed.
    - Connect() follows the game's buttons. It's safe to call again.
    - Leave() gives back whether it left.
    - Line() is the choice that leaves, and its words.
]]

local Conversation = require("Framework.Conversation")
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local Press = require("Framework.Press")
local State = require("Framework.State.State")
local StaySeated = require("QualityOfLife.GetUpExitsMore.StaySeated")

local InConversation = {}

local FRAMES_TO_FADE = 30 -- so a key that's still held doesn't also stand you up
local FRAMES_TO_ANSWER = 10 -- for the game to act on a click

local seat = StaySeated.New("Conversation")
local answers = 0 -- goes up with each press of the mouse, so an old one can tell there's been another
local isAnswering = false
local uses

-- One that's still open when you're at the ore box belongs to the seat you came from.
local function NeedsSeat()
    return State.Is("Dialogue") and State.Is("Sitting") and State.Place() ~= "Ore Box"
        and not State.Is("Loading") and not isAnswering and uses.IsAllowed("Dialogue")
end

function InConversation.OnChange()
    if NeedsSeat() then
        seat.Keep(State.Player().Pawn)
    elseif State.Is("Loading") then
        seat.Drop()
    elseif seat.IsOn() then
        ExecuteInGameThreadAfterFrames(FRAMES_TO_FADE, function()
            uses.Attempt("Being able to get up", function()
                if not NeedsSeat() then seat.Drop() end
            end)
        end)
    end
end

-- The game only acts on it when you let go of the mouse. Runs once a frame, and only until then.
local function WaitForAnswer(button, thisAnswer)
    if thisAnswer ~= answers then return end
    local isHeld = Pieces.IsReal(button) and Pieces.IsReal(button.Button) and button.Button:IsPressed()
    ExecuteInGameThreadAfterFrames(isHeld and 1 or FRAMES_TO_ANSWER, function()
        uses.Attempt("Waiting for the answer", function()
            if isHeld then return WaitForAnswer(button, thisAnswer) end
            if thisAnswer ~= answers then return end
            isAnswering = false
            InConversation.OnChange()
        end)
    end)
end

local function LetGo(button)
    seat.Drop()
    isAnswering, answers = true, answers + 1
    WaitForAnswer(button, answers)
end

local function OnButtonPressed(button)
    if seat.IsOn() then LetGo(button) end
end

function InConversation.Connect() Follow(Pieces.BUTTON_CLASS, "OnButtonPressedEvent", OnButtonPressed, uses.Attempt) end

function InConversation.Leave()
    local window = Conversation.Window()
    if not window then return false end
    if window.bResumeAfterRequestPanel then
        uses.Log("Not leaving the conversation, because something is open over it.")
        return false
    end
    local button = Conversation.EndButton()
    -- At the steles, the end of the conversation is also what gets you up. At Reception you stay seated.
    if button and State.Place() ~= "Reception" then LetGo(button) end
    local hasLeft = button and Press(button)
    uses.Log(hasLeft and "Left the conversation." or "This conversation can't be left right now.")
    return hasLeft
end

-- The choice that leaves, and its words. Nil if the key wouldn't leave right now.
function InConversation.Line()
    local window = State.Top() == "Dialogue" and uses.IsAllowed("Dialogue") and Conversation.Window()
    if not window or window.bResumeAfterRequestPanel then return nil end
    return Conversation.EndLine()
end

function InConversation.Start(fromGetUp) uses = fromGetUp end

return InConversation

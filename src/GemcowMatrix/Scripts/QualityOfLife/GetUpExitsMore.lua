--[[
    Get Up Exits More
    Get Up closes whatever's open on top, if it's on the Get Up list, by running the game's own Escape action. In a
    conversation it leaves, if you're allowed to. While faceting it goes back a step. One press only ever does one
    thing, so if the game already did something with it, this does nothing.

    At a bench, the game stands you up even while the radio, calendar or waiting time is open. It already avoids that
    for the Toolbox, so this keeps you seated the same way until they're closed.

    The parts are in the GetUpExitsMore folder:
    - GetUpKey: which key it is in the game's settings.
    - StaySeated: the bench's list of reasons you can't get up.
    - Faceting: going back a step.
    - EscapeAndLeave: what Escape and the leave button do while faceting.
]]

local FOLDER = "QualityOfLife.GetUpExitsMore."
local Actions = require("Framework.Actions")
local Conversation = require("Framework.Conversation")
local Faceting = require(FOLDER .. "Faceting")
local GetUpKey = require(FOLDER .. "GetUpKey")
local Press = require("Framework.Press")
local State = require("Framework.State.State")
local StaySeated = require(FOLDER .. "StaySeated")

local GetUpExitsMore = {}

local ESC_LIBRARY = "/Script/GCMC.Default__EscInteractionLibrary"

-- Everything Get Up can do something with, by its name in Menus or Places. The Get Up list in the config is which of
-- them it's allowed to.
local FACETING = { ["Ore Box"] = true, ["Faceting Table"] = true, ["Faceting Options"] = true }
local HANDLED = {
    "Ore Box", "Faceting Table", "Faceting Options", "Compare Commissions", "Dialogue",
    "Calendar", "Wait", "Radio", "Shop Upgrades", "Reserve Fund",
    "Toolbox", "Repair", "Upgrade Tools", "Craft Item", "Choose Facet Cut", "Gem Case", "Buy", "Sell", "Tea Table",
    "Deliver", "Abilities", "Items", "Jewellery", "Deeds", "Codex",
}

local FORGOTTEN = { "Calendar", "Wait", "Radio" } -- the ones the game stands you up from

-- A closed screen takes a moment to fade away, and a key that's still held shouldn't stand you up while it does.
local FRAMES_TO_FADE = 30

-- The key and the game's own Get Up are both heard for one press. A second one this soon is ignored, or it would act
-- like a second Escape and open the pause menu.
local SAME_PRESS_SECONDS = 0.4

local lastClose = -math.huge
local seat = StaySeated.New("Screen")

function GetUpExitsMore.Start(context)
    local function Attempt(what, fn)
        local worked, problem = pcall(fn)
        if not worked then context.Log(what .. " didn't work: " .. tostring(problem)) end
    end

    local function IsAllowed(name)
        local settings = context.Active()
        for _, screen in ipairs(settings and settings.Screens or {}) do
            if screen.Name == name then return screen.Allow == true end
        end
        return false
    end

    -- Staying seated -------------------------------------------------------------

    local function NeedsSeat()
        if not State.Is("Sitting") then return false end
        for _, name in ipairs(FORGOTTEN) do
            if State.IsIn(name) and IsAllowed(name) then return true end
        end
        return false
    end

    local function OnChange()
        Attempt("Staying seated", function()
            if NeedsSeat() then
                if not seat.IsOn() then context.Log("Staying seated while something is open.") end
                seat.Keep(State.Player().Pawn)
            elseif seat.IsOn() then
                ExecuteInGameThreadAfterFrames(FRAMES_TO_FADE, function()
                    Attempt("Being able to get up", function()
                        if not NeedsSeat() then seat.Drop() end
                    end)
                end)
            end
        end)
    end

    -- Getting up -----------------------------------------------------------------

    -- Gives back whether it left.
    local function LeaveConversation()
        local window = Conversation.Window()
        if not window then return false end
        if window.bResumeAfterRequestPanel then
            context.Log("Not leaving the conversation, because something is open over it.")
            return false
        end
        local button = Conversation.EndButton()
        local hasLeft = button and Press(button)
        context.Log(hasLeft and "Left the conversation." or "This conversation can't be left right now.")
        return hasLeft
    end

    local function Close(name)
        context.Log("Closing " .. name .. ".")
        StaticFindObject(ESC_LIBRARY):RouteEsc(State.Player())
        return true
    end

    local function GetUp(top)
        if os.clock() - lastClose < SAME_PRESS_SECONDS then return end
        local didSomething
        if FACETING[top] then
            didSomething = Faceting.GoBack()
        elseif not IsAllowed(top) then
            return
        elseif top == "Dialogue" then
            didSomething = LeaveConversation()
        else
            didSomething = Close(top)
        end
        if didSomething then lastClose = os.clock() end
    end

    local action = {
        What = "Get Up", Default = GetUpKey.DEFAULT, In = HANDLED, Context = context, GameUsesIt = true, Run = GetUp,
    }
    local function Try() Actions.Try(action) end

    local function OnKey(name)
        context.Log("Get Up key is " .. name .. ".")
        Actions.ChangeKey(action, name)
    end

    -- Starting -------------------------------------------------------------------

    -- The player's controls only exist once a save is loaded.
    local function Connect()
        Attempt("Following Get Up", function() GetUpKey.Follow(OnKey, Try, Attempt) end)
        Attempt("Staying seated while faceting", Faceting.Arrive)
    end

    Faceting.Start({ IsAllowed = IsAllowed, GetUp = Try, Log = context.Log, Attempt = Attempt })
    State.Follow(OnChange)
    State.OnArrive(Connect)
    ExecuteInGameThread(Connect)

    function GetUpExitsMore.OnSettingsChanged()
        OnChange()
        Attempt("Staying seated while faceting", Faceting.Arrive)
    end
end

return GetUpExitsMore

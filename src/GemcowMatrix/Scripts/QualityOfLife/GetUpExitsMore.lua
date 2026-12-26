--[[
    Get Up Exits More
    Get Up closes whatever's open on top, by running the game's own Escape action, unless the Get Up list says not to.
    When the game asks if you're sure, it presses Cancel. In a conversation it leaves, if you're allowed to. While
    faceting it goes back a step. One press only ever does one thing, so if the game already did something with it,
    this does nothing.

    At a bench, the game stands you up even while the radio, calendar or waiting time is open. It already avoids that
    for the Toolbox, so this keeps you seated the same way until they're closed.

    The parts are in the GetUpExitsMore folder:
    - GetUpKey: which key it is in the game's settings.
    - StaySeated: the bench's list of reasons you can't get up.
    - InConversation: staying seated in a conversation, and leaving it.
    - Faceting: going back a step.
    - EscapeAndLeave: what Escape and the leave button do while faceting.
]]

local FOLDER = "QualityOfLife.GetUpExitsMore."
local Actions = require("Framework.Actions")
local Faceting = require(FOLDER .. "Faceting")
local FacetingOptions = require("QualityOfLife.SpaceInMenus.FacetingOptions")
local GetUpKey = require(FOLDER .. "GetUpKey")
local InConversation = require(FOLDER .. "InConversation")
local Question = require("QualityOfLife.SpaceInMenus.Question")
local State = require("Framework.State.State")
local StaySeated = require(FOLDER .. "StaySeated")

local GetUpExitsMore = {}

local ESC_LIBRARY = "/Script/GCMC.Default__EscInteractionLibrary"

-- Everything Get Up can do something with, by its name in Menus or Places. A menu that isn't here is closed.
local FACETING = { ["Ore Box"] = true, ["Faceting Table"] = true, ["Faceting Options"] = true }
local HANDLED = { "Ore Box", "Faceting Table", "Faceting Options", "Dialogue", "Any Menu" }

local FORGOTTEN = { "Calendar", "Wait", "Radio", Question.NAME } -- the ones the game stands you up from

-- A closed screen takes a moment to fade away, and a key that's still held shouldn't stand you up while it does.
local FRAMES_TO_FADE = 30

-- The key and the game's own Get Up are both heard for one press. A second one this soon is ignored, or it would act
-- like a second Escape and open the pause menu.
local SAME_PRESS_SECONDS = 0.4

local lastClose = -math.huge
local seat = StaySeated.New("Screen")

function GetUpExitsMore.Start(context)
    local Attempt = context.Attempt

    local function IsAllowed(name)
        local settings = context.Active()
        if not settings then return false end
        for _, screen in ipairs(settings.Screens or {}) do
            if screen.Name == name then return screen.Allow == true end
        end
        return true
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
        Attempt("Staying seated in a conversation", InConversation.OnChange)
    end

    -- Getting up -----------------------------------------------------------------

    local function Close(name)
        context.Log("Closing " .. name .. ".")
        StaticFindObject(ESC_LIBRARY):RouteEsc(State.Player())
        return true
    end

    -- The button on the screen that does the same, so it can show the key.
    local function SameButton()
        local top = State.Top()
        if top == Question.NAME then return Question.CancelButton() end
        if top == FacetingOptions.NAME and IsAllowed(top) then return FacetingOptions.StoneButton() end
        return nil
    end

    local function GetUp(top)
        if os.clock() - lastClose < SAME_PRESS_SECONDS then return end
        local didSomething
        if top == FacetingOptions.NAME then
            local button = FacetingOptions.StoneButton()
            if button and not button.Button:GetIsEnabled() then return end
        end
        if FACETING[top] then
            didSomething = Faceting.GoBack()
        elseif not IsAllowed(top) then
            return
        elseif top == "Dialogue" then
            didSomething = InConversation.Leave()
        elseif top == Question.NAME then
            didSomething = Question.Cancel()
        else
            didSomething = Close(top)
        end
        if didSomething then lastClose = os.clock() end
    end

    local action = {
        What = "Get Up", Row = "LeaveWorkPawn", Default = GetUpKey.DEFAULT, In = HANDLED,
        Context = context, GameUsesIt = true, Run = GetUp,
        Line = InConversation.Line, -- so Leave shows the key
        Button = SameButton,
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
        Attempt("Following the game's buttons", InConversation.Connect)
    end

    InConversation.Start({ IsAllowed = IsAllowed, Log = context.Log, Attempt = Attempt })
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

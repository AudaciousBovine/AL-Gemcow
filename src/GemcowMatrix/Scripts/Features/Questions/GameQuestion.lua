--[[
    Game Question
    Our own look for when the game asks if you're sure. The game's window stays open behind ours, where it can't be
    seen, and our buttons press its buttons. So the game still does the work, and a question from an update gets our
    look too. The guided lessons have a window of their own for it, which works the same.

    - One that only tells you something has a single OK. The game makes those the same way, but nothing waits for their
      Confirm, and they're on a layer of their own.
    - The buttons show the keys that answer it (see SpaceInMenus), where those work.
    - However the game's one closes, ours goes with it. If ours can't be shown, the game's is.
    - Clicking beside the window does nothing. You have to pick an answer.

    Shares the on/off switch of our main menu, Gemcow Menus.
]]

local Actions = require("Framework.Actions")
local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local GameClick = require("Framework.GameClick")
local GameKeys = require("Framework.GameKeys")
local OverGame = require("Framework.OverGame")
local OwnQuestion = require("Framework.OwnQuestion")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text
local WhenGone = require("Framework.WhenGone")

local GameQuestion = {}

local YES, NO = "Button_Confirm", "Button_Cancel"
local YES_ICON, NO_ICON = "Talent_灵巧手腕_OK", "CrossFinger_Skip"
local MESSAGE_LAYER = 100 -- where the game puts everything that's only a message
local VIEWPORT = "GameViewportSubsystem" -- the engine's own list of what's on the screen

-- Frames is how long to wait before ours goes up. A lesson can be skipped for you by then (see SkipTutorials).
local WINDOWS = {
    { Class = "/Game/AGCMC/UIMisc/WBPs/WBP_ConfirmWindow.WBP_ConfirmWindow_C", Frames = 1, HasKeys = true },
    { Class = "/Game/AGCMC/Tutorial/RockSample/WBP_TutorialConfirmWindow.WBP_TutorialConfirmWindow_C", Frames = 3 },
}

local attempt, log, isActive
local open = {} -- by the name of the game's window: what hides it, and ours once it's up

local function LayerOf(window) return FindFirstOf(VIEWPORT):GetWidgetSlot(window).ZOrder end

-- The ore box can add a line to the words after it has asked, and only what's shown has that.
local function WordsOf(window)
    local worked, words = pcall(function() return window.RichTextBlock_Description:GetText():ToString() end)
    return worked and words ~= "" and words or window.TextDescription:ToString()
end

-- If it can't be told, it's a question, so you can always say no.
local function IsMessage(window, layer)
    if layer ~= MESSAGE_LAYER then return false end
    local worked, count = pcall(function() return #window.Confirm:GetBindings() end)
    return worked and count == 0
end

-- The first of these rows that has a key.
local function KeysOf(...)
    if Actions.AreBlocked() then return nil end
    for _, row in ipairs({ ... }) do
        local keys, isTaken = Actions.KeysOfRow(row)
        if keys and not isTaken and keys[1] ~= GameKeys.UNBOUND then return keys end
    end
    return nil
end

local function Forget(path)
    local mine = open[path]
    open[path] = nil
    return mine
end

local function GiveBack(path)
    local mine = Forget(path)
    if not mine then return end
    if mine.Ours then mine.Ours:Close() end
    mine.Over:Show()
end

local function OnAnswered(window)
    local mine = Forget(ByName.PathOf(window))
    if mine and mine.Ours then mine.Ours:Close() end
end

local function Ask(path, info)
    local mine, window = open[path], ByName.OnScreen(path)
    if not (mine and window and window:IsVisible()) then return GiveBack(path) end
    local layer = LayerOf(window)
    local function Press(button)
        return function()
            local worked = attempt("Answering the game's question", function()
                local now = mine.Over:Window()
                if now and not GameClick(now, button) then error("the game's button is gone", 0) end
            end)
            if not worked then GiveBack(path) end
        end
    end
    local look = { Layer = layer, Words = WordsOf(window), NoWords = Text("Question.OK"), NoIcon = YES_ICON,
        OnNo = Press(YES) }
    local yesKeys = info.HasKeys and KeysOf("ContinueKey") or nil
    if IsMessage(window, layer) then
        look.NoKeys = yesKeys
    else
        look.YesWords, look.YesIcon, look.YesKeys = window[YES].Text:ToString(), YES_ICON, yesKeys
        look.NoWords, look.NoIcon = window[NO].Text:ToString(), NO_ICON
        look.NoKeys = info.HasKeys and KeysOf("CloseTutorial", "LeaveWorkPawn") or nil
        look.OnYes, look.OnNo = Press(YES), Press(NO)
    end
    mine.Ours = OwnQuestion.Ask(window:GetOwningPlayer(), look, attempt)
    WhenGone(window, function() -- in case it goes without an answer
        if open[path] == mine then
            open[path] = nil
            mine.Ours:Close()
        end
    end)
end

-- Hidden right away, so the game's never flashes up first. Only what's inside it, since the game fades the window.
local function OnOpens(window, info)
    if not isActive() then return end
    local path, over = ByName.PathOf(window), OverGame.New(window)
    over:Hide(window.WidgetTree.RootWidget)
    open[path] = { Over = over }
    ExecuteInGameThreadAfterFrames(info.Frames, function()
        if attempt("Showing the game's question", function() Ask(path, info) end) then return end
        GiveBack(path)
        log("The game's own question is back.")
    end)
end

function GameQuestion.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active
    -- Made once, since Follow goes by the function it's given to tell if it's connected.
    for _, info in ipairs(WINDOWS) do info.OnOpens = function(window) OnOpens(window, info) end end
    local function Connect()
        attempt("Following the game's questions", function()
            for _, info in ipairs(WINDOWS) do
                Pieces.Class(info.Class) -- so it's loaded, since it can't be followed until then
                Follow(info.Class, "Construct", info.OnOpens, attempt)
                for _, name in ipairs({ YES, NO, "Button_Background", "Esc_Handle" }) do
                    Follow(info.Class, name, OnAnswered, attempt)
                end
            end
        end)
    end
    State.OnArrive(Connect)
    ExecuteInGameThread(Connect)
end

return GameQuestion

--[[
    Questions
    The game asks before two guided lessons: the one on your first rock sample, and the Jewelry Station's guide.
    This presses Skip for you when Skip Tutorials says to, and otherwise remembers that you've been asked.

    Questions.Start(context, seen, Remember, Soon, Close) gives back what to run each time a save has loaded, to follow
    the game. Questions.WasLessonSkipped() is whether that happened to the rock sample's lesson since the game started.

    The jewellery guide's other questions are left alone: leaving it while it's on, and asking to see it again. The
    free materials for it are given before the game asks, so skipping it doesn't lose them.
]]

local Follow = require("Framework.Follow")
local IsReal = require("Framework.Pieces").IsReal

local Questions = {}

local QUESTION_CLASS =
    "/Game/AGCMC/Tutorial/RockSample/WBP_TutorialConfirmWindow.WBP_TutorialConfirmWindow_C"
local BENCH_CLASS = "/Game/AGCMC/OreAndGem/Adornment/BP_AdornmentWorkbench.BP_AdornmentWorkbench_C"
local PAGE_CLASS = "/Game/AGCMC/OreAndGem/Adornment/Widgets/WBP_JewelryMaking.WBP_JewelryMaking_C"
local GUIDE_LIBRARY = "/Script/GCMC.Default__JewelryTutorialLibrary"

local LESSON = "^RockSample_" -- what the names of the lesson's popups start with
-- Our names for the questions. The guide has a few different ones, so its number goes after.
local LESSON_QUESTION, GUIDE_QUESTION = "RockSample_Question", "Jewellery_Question_"
local FRAMES_TO_KEEP = 3 -- one more than it takes for a question to be looked at

local wasLessonSkipped = false
local asking -- what the jewellery guide is asking, until its question has been looked at

function Questions.WasLessonSkipped() return wasLessonSkipped end

function Questions.Start(context, seen, Remember, Soon, Close)
    -- Leaves it up or skips it. Gives back whether it was skipped.
    local function Decide(popup, name, wasSeen, words)
        local show = context.Active().Show
        if show == "Disabled" or show == "NewOnly" and wasSeen then
            Close(popup, words)
            return true
        end
        Remember({ name }, seen)
        return false
    end

    local function OnGuideAsks(bench)
        local guide = StaticFindObject(GUIDE_LIBRARY):GetJewelryTutorial(bench)
        local mine = { Kind = guide.PromptKind, IsOn = guide.Stage > 0 }
        asking = mine
        ExecuteInGameThreadAfterFrames(FRAMES_TO_KEEP, function()
            if asking == mine then asking = nil end
        end)
    end

    -- You pressed the button to see the guide again, and the game may have asked something because of it.
    local function OnAskedAgain()
        if asking then asking.IsWanted = true end
    end

    local function OnQuestion(popup)
        local guide = asking
        asking = nil
        if guide then
            local isOn = guide.IsOn and ", while it's on" or ""
            context.Log(("The jewellery guide asks question %s%s."):format(guide.Kind, isOn))
            if guide.IsOn or guide.IsWanted then return end
            local name = GUIDE_QUESTION .. guide.Kind
            Decide(popup, name, seen[name] == true, "the jewellery guide")
            return
        end
        if not IsReal(FindFirstOf("BP_RockSampleTutorialDirector_C")) then return end -- it runs the lesson
        local hadLesson = false
        for name in pairs(seen) do hadLesson = hadLesson or name:find(LESSON) ~= nil end
        wasLessonSkipped = Decide(popup, LESSON_QUESTION, hadLesson, "the rock sample lesson")
    end

    -- Made once, since Follow goes by the function it's given to tell if it's connected.
    local onOpened = Soon(OnQuestion)

    return function()
        if not IsReal(StaticFindObject(QUESTION_CLASS)) then LoadAsset(QUESTION_CLASS:match("^[^.]+")) end
        Follow(QUESTION_CLASS, "Construct", onOpened, context.Attempt)
        Follow(BENCH_CLASS, "ShowJewelryTutorialPrompt", OnGuideAsks, context.Attempt)
        Follow(PAGE_CLASS, "OpenTutorialReview", OnAskedAgain, context.Attempt)
    end
end

return Questions

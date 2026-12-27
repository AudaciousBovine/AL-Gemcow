--[[
    Don't Auto-Track Quests
    Only you choose which quest is tracked. The game normally picks one for you in two places:

      New quests: it starts tracking each one as soon as you get it. This goes back to the quest you were
      tracking before, or to none. New quests are still added, and the game still tells you about them.

      Loading a save: if nothing was tracked, it tracks your licence quest. This goes back to none.

    Tracking a quest yourself, or the game moving on after you finish the one you're tracking, works
    like normal.

    AutoTrack in config.lua lets the game do both again. In the settings it's called Quest Auto-Tracking.
]]

local Follow = require("Framework.Follow")
local IsReal = require("Framework.Pieces").IsReal
local State = require("Framework.State.State")

local DontAutoTrackQuests = {}

local QUESTS_CLASS = "/Game/AGCMC/Quest/BP_QuestSubsystem.BP_QuestSubsystem_C"

local tracked -- the quest that's tracked now, or nil
local change -- what was tracked before and after the last change, until the next frame
local checkAgain = false -- a save with nothing tracked was just loaded, so look once more in a moment

local function IsSame(a, b)
    if not (IsReal(a) and IsReal(b)) then return not IsReal(a) and not IsReal(b) end
    return a:GetAddress() == b:GetAddress()
end

local function NameOf(quest) return IsReal(quest) and quest:GetFName():ToString() or "nothing" end

local function TrackedNow(quests)
    local quest = quests.CurrentFocusedQuest
    return IsReal(quest) and quest or nil
end

-- The save that's being played, or nil.
local function CurrentSave()
    local keeper = FindFirstOf("GCMCSaveSafetySubsystem")
    local save = IsReal(keeper) and keeper.LiveCustomSave
    return save and IsReal(save) and save or nil
end

function DontAutoTrackQuests.Start(context)
    local function IsOn()
        local settings = context.Active()
        return settings ~= nil and not settings.AutoTrack
    end

    -- New quests -------------------------------------------------------------

    -- Remembers each change for a moment, in case it turns out to be because of a new quest.
    local function OnTrackedChanged(quests)
        local before, after = tracked, TrackedNow(quests)
        tracked = after
        if IsSame(before, after) then return end
        local this = { Before = before, After = after }
        change = this
        ExecuteInGameThreadAfterFrames(1, function()
            if change == this then change = nil end
        end)
    end

    -- The game has just added a quest. If it also started tracking it, put back the one before.
    local function OnQuestAdded(quests, questParam)
        local quest, last = questParam:get(), change
        change, checkAgain = nil, false
        if not (IsOn() and last and IsReal(quest)) then return end
        if not (IsSame(last.After, quest) and IsSame(TrackedNow(quests), quest)) then return end
        local before = last.Before
        if IsReal(before) and not quests:HasQuest(before) then before = nil end -- it's finished
        quests:SetFocusedQuest(before, false)
        tracked, change = TrackedNow(quests), nil
        if IsSame(tracked, before) then
            context.Log(("Got %s. Still tracking %s."):format(NameOf(quest), NameOf(before)))
        else
            context.Log(("Got %s, but couldn't go back to tracking %s."):format(NameOf(quest), NameOf(before)))
        end
    end

    -- Anything that changes the quest without it being new, such as finishing one.
    local function OnOtherChange(quests)
        tracked, change = TrackedNow(quests), nil
    end

    -- Loading and saving -----------------------------------------------------

    local function Untrack(quests, why)
        local quest = TrackedNow(quests)
        if not (IsOn() and quest) then return end
        quests:SetFocusedQuest(nil, false)
        context.Log(("The game started tracking %s %s. Now tracking %s.")
            :format(NameOf(quest), why, NameOf(quests.CurrentFocusedQuest)))
    end

    local function OnLoaded(quests)
        OnOtherChange(quests)
        local save = CurrentSave()
        if not save then
            context.Log("The save wasn't found, so it's not known if a quest was tracked.")
            return
        end
        checkAgain = not IsReal(save.CurrentFocusedQuest)
        if checkAgain then Untrack(quests, "while loading") end
    end

    -- Make sure the save says so too, in case it still has the last one you tracked.
    local function OnSaved(quests)
        local save = IsOn() and CurrentSave()
        if not save or TrackedNow(quests) or not IsReal(save.CurrentFocusedQuest) then return end
        context.Log("The save still had " .. NameOf(save.CurrentFocusedQuest) .. " as tracked, so cleared it.")
        save.CurrentFocusedQuest = nil
    end

    -- After loading, the game checks your licence quest, and tracks it if nothing else was.
    local function OnLicenceChecked(quests, before)
        if not IsReal(before:get()) then Untrack(quests, "because nothing was tracked") end
    end

    local function OnTrackButton() checkAgain = false end

    -- Connecting -------------------------------------------------------------

    local function FollowQuests(name, callback)
        if IsReal(StaticFindObject(QUESTS_CLASS .. ":" .. name)) then
            Follow(QUESTS_CLASS, name, callback, context.Attempt)
        else
            context.Log(name .. " wasn't found, so the game may still pick quests to track.")
        end
    end

    local function Connect()
        context.Attempt("Following quests", function()
            if not IsReal(StaticFindObject(QUESTS_CLASS)) then return end -- not loaded yet
            FollowQuests("SetFocusedQuest", OnTrackedChanged)
            FollowQuests("AddNewQuest", OnQuestAdded)
            FollowQuests("FinishQuest", OnOtherChange)
            FollowQuests("LoadGame", OnLoaded)
            FollowQuests("SaveGame", OnSaved)
            FollowQuests("RestoreLicenseQuestFocus", OnLicenceChecked)
            FollowQuests("OnQuestDetailClick_Focus", OnTrackButton)

            local quests = FindFirstOf("BP_QuestSubsystem_C")
            if not IsReal(quests) then return end
            OnOtherChange(quests)
            -- Anything else that started tracking one between loading and now.
            if checkAgain then Untrack(quests, "after loading") end
            checkAgain = false
        end)
    end

    -- The game does this when a save loads, and when you sit down at or leave a station.
    State.OnArrive(Connect)
    ExecuteInGameThread(Connect)
end

return DontAutoTrackQuests

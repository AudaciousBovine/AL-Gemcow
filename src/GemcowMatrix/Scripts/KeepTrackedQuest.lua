--[[
    Keep Tracked Quest
    The game starts tracking each new quest as soon as you get it. This puts it back to the quest you
    were tracking before, or to none if you weren't tracking any. New quests are still added, and the
    game still tells you about them.

    Only getting a new quest is undone. Tracking one yourself, or the game moving on after you finish
    the one you're tracking, works like normal.
]]

local KeepTrackedQuest = {}

local QUESTS_CLASS = "/Game/AGCMC/Quest/BP_QuestSubsystem.BP_QuestSubsystem_C"

local hooked = {}
local tracked -- the quest that's tracked now, or nil
local change -- what was tracked before and after the last change, until the next frame

local function IsReal(object) return object ~= nil and object:IsValid() end

local function IsSame(a, b)
    if not (IsReal(a) and IsReal(b)) then return not IsReal(a) and not IsReal(b) end
    return a:GetAddress() == b:GetAddress()
end

local function NameOf(quest) return IsReal(quest) and quest:GetFName():ToString() or "nothing" end

local function TrackedNow(quests)
    local quest = quests.CurrentFocusedQuest
    return IsReal(quest) and quest or nil
end

function KeepTrackedQuest.Start(context)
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
        change = nil
        if not (context.Active() and last and IsReal(quest)) then return end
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

    -- Anything that changes the quest without it being new, such as loading a save.
    local function OnOtherChange(quests)
        tracked, change = TrackedNow(quests), nil
    end

    -- Runs the callback after the game's function. Safe to call again; it only connects once.
    local function Follow(name, callback)
        local path = QUESTS_CLASS .. ":" .. name
        local fn = StaticFindObject(path)
        if not IsReal(fn) then
            context.Log(name .. " wasn't found, so new quests may still be tracked.")
            return
        end
        if hooked[name] == fn:GetAddress() then return end
        RegisterHook(path, function(self, first)
            local ok, problem = pcall(function() callback(self:get(), first) end)
            if not ok then context.Log("Following quests didn't work: " .. tostring(problem)) end
        end)
        hooked[name] = fn:GetAddress()
    end

    local function Connect()
        local ok, problem = pcall(function()
            if not IsReal(StaticFindObject(QUESTS_CLASS)) then return end -- not loaded yet
            Follow("SetFocusedQuest", OnTrackedChanged)
            Follow("AddNewQuest", OnQuestAdded)
            Follow("FinishQuest", OnOtherChange)
            Follow("LoadGame", OnOtherChange)
            local quests = FindFirstOf("BP_QuestSubsystem_C")
            if IsReal(quests) then OnOtherChange(quests) end
        end)
        if not ok then context.Log("Following quests didn't work: " .. tostring(problem)) end
    end

    -- The game does this when a save loads, and when you sit down at or leave a station.
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)
end

return KeepTrackedQuest

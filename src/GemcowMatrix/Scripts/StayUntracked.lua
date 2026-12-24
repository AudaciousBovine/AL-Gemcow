--[[
    Stay Untracked
    If you weren't tracking a quest when you saved, you still aren't after loading. Normally the game
    sees that nothing is tracked and starts tracking your licence quest.
]]

local StayUntracked = {}

local QUESTS_CLASS = "/Game/AGCMC/Quest/BP_QuestSubsystem.BP_QuestSubsystem_C"

local hooked = {}
local checkAgain = false -- a save with nothing tracked was just loaded, so look once more in a moment

local function IsReal(object) return object ~= nil and object:IsValid() end

local function NameOf(quest) return IsReal(quest) and quest:GetFName():ToString() or "nothing" end

-- The save that's being played, or nil.
local function CurrentSave()
    local keeper = FindFirstOf("GCMCSaveSafetySubsystem")
    local save = IsReal(keeper) and keeper.LiveCustomSave
    return save and IsReal(save) and save or nil
end

function StayUntracked.Start(context)
    local function Untrack(quests, why)
        local quest = quests.CurrentFocusedQuest
        if not (context.Active() and IsReal(quest)) then return end
        quests:SetFocusedQuest(nil, false)
        context.Log(("The game started tracking %s %s. Now tracking %s.")
            :format(NameOf(quest), why, NameOf(quests.CurrentFocusedQuest)))
    end

    local function OnLoaded(quests)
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
        local save = context.Active() and CurrentSave()
        if not save or IsReal(quests.CurrentFocusedQuest) or not IsReal(save.CurrentFocusedQuest) then return end
        context.Log("The save still had " .. NameOf(save.CurrentFocusedQuest) .. " as tracked, so cleared it.")
        save.CurrentFocusedQuest = nil
    end

    -- After loading, the game checks your licence quest, and tracks it if nothing else was.
    local function OnLicenceChecked(quests, before)
        if not IsReal(before:get()) then Untrack(quests, "because nothing was tracked") end
    end

    local function OnTrackedSince() checkAgain = false end

    -- Runs the callback after the game's function. Safe to call again; it only connects once.
    local function Follow(name, callback)
        local path = QUESTS_CLASS .. ":" .. name
        local fn = StaticFindObject(path)
        if not IsReal(fn) or hooked[name] == fn:GetAddress() then return end
        RegisterHook(path, function(self, first)
            local ok, problem = pcall(function() callback(self:get(), first) end)
            if not ok then context.Log("Following tracked quests didn't work: " .. tostring(problem)) end
        end)
        hooked[name] = fn:GetAddress()
    end

    local function Connect()
        local ok, problem = pcall(function()
            Follow("LoadGame", OnLoaded)
            Follow("SaveGame", OnSaved)
            Follow("RestoreLicenseQuestFocus", OnLicenceChecked)
            Follow("OnQuestDetailClick_Focus", OnTrackedSince) -- the Track button
            Follow("AddNewQuest", OnTrackedSince)
            -- Anything else that started tracking one between loading and now.
            local quests = checkAgain and FindFirstOf("BP_QuestSubsystem_C")
            checkAgain = false
            if quests and IsReal(quests) then Untrack(quests, "after loading") end
        end)
        if not ok then context.Log("Following tracked quests didn't work: " .. tostring(problem)) end
    end

    -- The game does this when a save loads, and when you sit down at or leave a station.
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)
end

return StayUntracked

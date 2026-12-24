--[[
    Hatch Logger (moved here from GemcowOreTest)
    Sometimes only the top commission can be selected at the hatch. This logs every click in the
    game's commission list, what was selected before and after, and what the game did in between.
]]

local HatchLogger = {}

local SUBSYSTEM = "/Game/AGCMC/Quest/BP_QuestSubsystem.BP_QuestSubsystem_C"
local LIST = "/Game/AGCMC/Quest/WBP_QuestContainer.WBP_QuestContainer_C"
local ROW = "/Game/AGCMC/Quest/WBP_QuestUnit.WBP_QuestUnit_C"
local FRAMES_TO_WAIT = 3 -- lets the game finish with the click first

local hooked, names = {}, {}
local lastSelected = "nothing yet"

local writeLog, isOn

local function Log(text) writeLog("[Hatch] " .. text) end

local function IsReal(object) return object ~= nil and object:IsValid() end

-- Runs one reading by itself, so one that fails doesn't stop the rest.
local function Read(name, fn)
    local ok, result = pcall(fn)
    return name .. " = " .. (ok and tostring(result) or "FAILED (" .. tostring(result) .. ")")
end

local function IdOf(quest)
    local id = quest.CustomerRequest.RequestGUID
    if id.A == 0 and id.B == 0 and id.C == 0 and id.D == 0 then return "none" end
    return table.concat({ id.A, id.B, id.C, id.D }, ",")
end

local function NameOf(id) return names[id] and ("%s [%s]"):format(names[id], id:match("^[^,]+")) or id end

local function AddressOf(object) return IsReal(object) and ("%X"):format(object:GetAddress()) or "none" end

local function Selected(quests) return IdOf(quests.CurrentSelectedQuest) end

local function State(quests)
    return table.concat({
        Read("mode", function() return quests["Show Request State"] end),
        Read("comparing", function() return quests.bProductionReference end),
        Read("game's list", function() return AddressOf(quests.currentWBP_QuestContainer) end),
        Read("game's panel", function() return AddressOf(quests.WBP_QuestPanel) end),
        Read("game's card", function() return AddressOf(quests.currentWBP_QuestDetail) end),
        Read("card shows", function()
            local card = quests.currentWBP_QuestDetail
            return IsReal(card) and NameOf(IdOf(card.Quest)) or "no card"
        end),
    }, "; ")
end

-- The game may look for the selected commission by comparing everything in it, so log whether its copy
-- still has the same times as the one in the list.
local function Times(quests)
    local wanted, listed = Selected(quests), "not in the list"
    quests.Quests:ForEach(function(i, entry)
        local quest = entry:get()
        if wanted ~= "none" and IdOf(quest) == wanted then
            local request = quest.CustomerRequest
            listed = ("number %d, time left %s, day %s"):format(i, request.TimeLeft, request.DeadlineDay)
        end
    end)
    local request = quests.CurrentSelectedQuest.CustomerRequest
    return ("selected copy: time left %s, day %s; list's copy: %s"):format(request.TimeLeft, request.DeadlineDay, listed)
end

local function OnRowClicked(row)
    local clicked = IdOf(row.Quest)
    names[clicked] = row.Text_Name.Text:ToString()
    local before = lastSelected
    local quests = FindFirstOf("BP_QuestSubsystem_C")
    Log(("CLICK on %s; selected before: %s; selected right after: %s")
        :format(NameOf(clicked), NameOf(before), NameOf(Selected(quests))))
    Log("    " .. State(quests))
    ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
        local ok, problem = pcall(function()
            if not IsReal(quests) then return end
            local now = Selected(quests)
            lastSelected = now
            Log((now == clicked and "    WORKED: " or "    STUCK: ") .. "a moment later, selected is " .. NameOf(now))
            Log("    " .. State(quests))
            Log("    " .. Read("times", function() return Times(quests) end))
        end)
        if not ok then Log("Looking again didn't work: " .. tostring(problem)) end
    end)
end

local function OnGameStep(name)
    return function(quests)
        local now = Selected(quests)
        Log(("  game ran %s; selected is %s%s; %s"):format(name, NameOf(now),
            now ~= lastSelected and " (CHANGED)" or "", Read("mode", function() return quests["Show Request State"] end)))
        lastSelected = now
    end
end

local function OnListFilled(list, _, _, _, _, index)
    Log("  the list " .. AddressOf(list) .. " was filled in; "
        .. Read("row to highlight", function() return index:get() end))
end

local function OnListHeardClick(list) Log("  the list " .. AddressOf(list) .. " heard the click") end

-- Runs the callback after that function. Safe to call again; it only connects once.
local function Follow(classPath, partOfName, callback)
    local class = StaticFindObject(classPath)
    if not IsReal(class) then
        LoadAsset(classPath:match("^[^.]+"))
        class = StaticFindObject(classPath)
    end
    if not IsReal(class) then return Log(classPath .. " wasn't found.") end
    local found = false
    class:ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if name ~= partOfName and not (name:find("^BndEvt") and name:find(partOfName, 1, true)) then return end
        found = true
        local path = fn:GetFullName():match("^%S+%s+(.+)$")
        if hooked[path] == fn:GetAddress() then return end
        RegisterHook(path, function(self, ...)
            if not isOn() then return end
            local ok, problem = pcall(callback, self:get(), ...)
            if not ok then Log(name .. " didn't work: " .. tostring(problem)) end
        end)
        hooked[path] = fn:GetAddress()
        Log("Following " .. name .. ".")
    end)
    if not found then Log(partOfName .. " wasn't found.") end
end

local GAME_STEPS = {
    "TryCreateQuestPanel", "DestroyQuestPanel", "InitWidgets", "SelectDefaultNewQuest", "OnUnitClick_Event",
    "UpdateAllWBP", "UpdateQuestContainer", "BeginRequestDelivery", "LeaveDeliverState",
    "OpenProductionReference", "CloseProductionReference",
}

local function Connect()
    local ok, problem = pcall(function()
        for _, name in ipairs(GAME_STEPS) do Follow(SUBSYSTEM, name, OnGameStep(name)) end
        Follow(LIST, "Update", OnListFilled)
        Follow(LIST, "OnUnitClick_Event", OnListHeardClick)
        Follow(ROW, "_Click__DelegateSignature", OnRowClicked)
    end)
    if not ok then Log("Couldn't connect: " .. tostring(problem)) end
end

function HatchLogger.Start(context)
    writeLog, isOn = context.Log, context.IsOn
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)
end

return HatchLogger

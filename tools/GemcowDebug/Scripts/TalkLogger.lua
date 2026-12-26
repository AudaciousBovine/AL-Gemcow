--[[
    TalkLogger
    Writes what's in a conversation: each line you can pick, whether you can see it, what the game counts it as, and how
    many pieces are around its words (a keycap is one more). Also when the game runs the steps that change them. While
    someone's talking it looks a few times a second, and only writes when something is different. Lines start with TALK.
]]

local Shared = require("Shared")

local TalkLogger = {}

local WINDOW = "/Game/AGCMC/Narrative/WBP_Dialogue.WBP_Dialogue_C"
local LINE = "/Game/AGCMC/Narrative/WBP_DlgOption.WBP_DlgOption_C"
local STEPS = {
    [WINDOW] = { "Construct", "Initialize", "UpdateNode", "AddDialogueNodeOption", "AddRuntimeOption",
        "AddBuyerOption", "TypeWriter", "OnTypewriterFinished_Event", "TempShowDialogue", "TempHideDialogue" },
    [LINE] = { "Initialize", "SyncSummaryRichText", "SetAsRead" },
}
local SUBSYSTEM = "BP_DialogueSubsystem_C"
local FRAMES_BETWEEN = 10
-- What a line can do besides ending the conversation. The same list as in Matrix's Conversation.lua.
local DOES_MORE = { "QuestsToAdd", "QuestsToFinish", "GainedItems", "TriggerEvents", "ModifyStoryVar",
    "Requests", "RequestPresets", "NewUnlockGuests", "LockGuests", "BroadcastMessages" }

local context
local followed = {} -- the address of each step that's being followed
local isWatching = false
local lastWritten

local function Log(text) context.Log("TALK " .. text) end

-- One thing about a piece, or why it couldn't be read.
local function Ask(fn)
    local worked, answer = pcall(fn)
    return worked and tostring(answer) or "? (" .. tostring(answer):sub(1, 80) .. ")"
end

local function DescribeNode(node)
    if not Shared.IsReal(node) then return "no node" end
    local more = {}
    for _, name in ipairs(DOES_MORE) do
        local count = Ask(function() return #node[name] end)
        if count ~= "0" then more[#more + 1] = name .. " " .. count end
    end
    return ("%s, ends=%s, guest function=%s, money=%s, more=[%s]"):format(
        Ask(function() return node:GetFName():ToString() end), Ask(function() return node.EndDialogue end),
        Ask(function() return node.TriggerGuestFunction end), Ask(function() return node.GainCurrencyNum end),
        table.concat(more, ", "))
end

local function DescribeLine(line)
    if not Shared.IsReal(line) then return "gone" end
    local text = line.Text_OptionSummary
    return ('"%s" visible=%s parent=%s continue=%s locked=%s pieces=%s opacity=%s | %s'):format(
        Ask(function() return text.Text:ToString() end), Ask(function() return line:IsVisible() end),
        Ask(function() return Shared.NameOf(line:GetParent()) end), Ask(function() return line.IsContinueOption end),
        Ask(function() return line.Locked end), Ask(function() return text:GetParent():GetChildrenCount() end),
        Ask(function() return line:GetRenderOpacity() end), DescribeNode(line.DialogueNode))
end

-- The game keeps the window here, which is where Matrix looks for it.
local function KeptWindow()
    local subsystem = FindFirstOf(SUBSYSTEM)
    return Shared.IsReal(subsystem) and subsystem.WBP_Dialogue or nil
end

local function Describe(window)
    local kept = KeptWindow()
    local about = "window showing=%s in viewport=%s parent=%s, the one Matrix finds=%s, X=%s, after a panel=%s"
    local words = { about:format(
        Ask(function() return Shared.IsShowing(window) end), Ask(function() return window:IsInViewport() end),
        Ask(function() return Shared.NameOf(window:GetParent()) end),
        Ask(function() return Shared.IsReal(kept) and kept:GetAddress() == window:GetAddress() end),
        Ask(function() return Shared.IsShowing(window.WBP_CloseButton) end),
        Ask(function() return window.bResumeAfterRequestPanel end)) }
    window.OptionWidgets:ForEach(function(i, entry)
        words[#words + 1] = "  " .. i .. ": " .. DescribeLine(entry:get())
    end)
    return table.concat(words, "\n[GemcowDebug] TALK ")
end

local function Write(window)
    local worked, words = pcall(Describe, window)
    if not worked then words = "couldn't be read: " .. tostring(words) end
    if words == lastWritten then return end
    lastWritten = words
    Log(words)
end

local function Watch(window)
    if isWatching then return end
    isWatching = true
    local function Again()
        ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN, function()
            local worked, isOpen = pcall(function() return context.IsOn() and Shared.IsShowing(window) end)
            if not (worked and isOpen) then
                isWatching, lastWritten = false, nil
                return Log("the conversation is over.")
            end
            Write(window)
            Again()
        end)
    end
    Again()
end

local function Connect()
    for class, names in pairs(STEPS) do
        for _, name in ipairs(names) do
            local path = class .. ":" .. name
            local step = StaticFindObject(path)
            if Shared.IsReal(step) and followed[path] ~= step:GetAddress() then
                if followed[path] then Log(name .. " was made again, so it's followed again.") end
                followed[path] = step:GetAddress()
                RegisterHook(path, function(self)
                    if not context.IsOn() then return end
                    Log((class == WINDOW and "window ran " or "a line ran ") .. name)
                    if class == WINDOW then pcall(Watch, self:get()) end
                end)
            end
        end
    end
end

-- For the mark key, in case the game never said anything.
function TalkLogger.Look()
    pcall(Connect)
    local window = KeptWindow()
    if not Shared.IsReal(window) then return Log("nobody's talking.") end
    lastWritten = nil
    Write(window)
end

function TalkLogger.Start(given)
    context = given
    Shared.OnController(function()
        for class in pairs(STEPS) do
            if not Shared.IsReal(StaticFindObject(class)) then LoadAsset(class:match("^[^.]+")) end
        end
        Connect()
    end)
end

return TalkLogger

--[[
    Tutorial Popups
    Show in config.lua says which tutorial popups you get:
      "Enabled"   all of them, like the game normally does
      "NewOnly"   only ones you haven't seen on any save
      "Disabled"  none of them

    A popup is hidden by pressing its own Close button as soon as it opens. So the game counts it as
    read, and the ones it keeps can still be read again from the pause menu.

    Which ones you've seen is saved in tutorials_seen.lua, one folder up. It's kept up to date whatever
    Show is set to, and it's filled in from your save's own history when you load one. Delete that file
    to start fresh.

    The guided lesson on your first rock sample is different: the game asks if you want it. "NewOnly"
    presses Skip for you if you've been asked or had the lesson before, and "Disabled" always does. Once
    you've started the lesson its popups are left alone, because its steps need them.

    Left alone:
      The jewellery bench's own guide, which also asks first. It can give you free materials.
      Any popup the game has locked open, or that's showing your progress.
      Reading old tutorials from the pause menu.
]]

local TutorialPopups = {}

local FOLDER = "/Game/AGCMC/Tutorial/"
local SMALL_CLASS = FOLDER .. "WBP_Tutorial_AtCornerSmallWindow.WBP_Tutorial_AtCornerSmallWindow_C"
local BIG_CLASS = FOLDER .. "WBP_Tutorial_BigWindow.WBP_Tutorial_BigWindow_C"
local QUESTION_CLASS = FOLDER .. "RockSample/WBP_TutorialConfirmWindow.WBP_TutorialConfirmWindow_C"
local GAME_CLASS = FOLDER .. "BP_TutorialSubsystem.BP_TutorialSubsystem_C"
local TABLE = FOLDER .. "DT_Tutorial.DT_Tutorial" -- the game's list of every tutorial
-- The game's own name in that list. The long ending belongs to the game and could change with an update.
local DESCRIPTION = "DescriptionText_41_A70E360D4B7E8CB6CD01CC9BC51360EF"

local LESSON = "^RockSample_" -- what the names of the guided lesson's popups start with
local LESSON_QUESTION = "RockSample_Question" -- our name for the game asking if you want it
local JEWELLERY_BENCH = "BP_AdornmentWorkbench_C"
local HIDDEN = 1
local FRAMES_TO_WAIT = 2 -- the game finishes setting a popup up just after it opens
local MOST_WAIT = 1.5 -- in seconds, how long closing one can take before it's shown again

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowMatrix"
local SAVE_FILE = modFolder .. "/tutorials_seen.lua"

local hooked = {}
local seen = {} -- the names of the ones you've been shown
local skipped = {} -- ones that were closed for you before you ever saw them
local lessonSkipped = false -- whether Skip was pressed for you since the game started
local decided = {} -- popups that have been left open or closed already, by address

local function IsReal(object) return object ~= nil and object:IsValid() end

-- Saving -----------------------------------------------------------------------

local function LoadSaved()
    local ok, saved = pcall(dofile, SAVE_FILE)
    if not ok or type(saved) ~= "table" then return end
    for _, name in ipairs(saved.Seen or {}) do seen[name] = true end
    for _, name in ipairs(saved.Skipped or {}) do skipped[name] = true end
end

local function Save()
    local function Lines(names)
        local lines = {}
        for name in pairs(names) do table.insert(lines, ("        %q,\n"):format(name)) end
        table.sort(lines)
        return table.concat(lines)
    end
    local file, problem = io.open(SAVE_FILE, "w")
    if not file then error(problem) end
    file:write("-- Which tutorials you've been shown, on any save, and which were closed before you saw them.\n",
        "-- Delete this file to start fresh.\n",
        "return {\n    Seen = {\n", Lines(seen), "    },\n    Skipped = {\n", Lines(skipped), "    },\n}\n")
    file:close()
end

-- Which tutorial is it? --------------------------------------------------------

-- The big window doesn't say which tutorials it has, so look each one's text up in the game's list.
-- Returns their names, or nil if any of them isn't in there.
local function NamesInBigWindow(popup)
    local byText = {}
    StaticFindObject(TABLE):ForEachRow(function(name, row) byText[row[DESCRIPTION]:ToString()] = name end)
    local names, isMissing = {}, false
    popup.Tutorials:ForEach(function(_, entry)
        local name = byText[entry:get()[DESCRIPTION]:ToString()]
        if name then table.insert(names, name) else isMissing = true end
    end)
    return not isMissing and #names > 0 and names or nil
end

-- The full name has a number in it that updates can change.
local function FindPress(popup, button)
    local found
    popup:GetClass():ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if name:find("^BndEvt") and name:find(button, 1, true) then found = name end
    end)
    return found
end

-- Starting ---------------------------------------------------------------------

function TutorialPopups.Start(context)
    local function Attempt(what, fn)
        local ok, problem = pcall(fn)
        if not ok then context.Log(what .. " didn't work: " .. tostring(problem)) end
        return ok
    end

    local function Remember(names, list)
        local changed = false
        for _, name in ipairs(names) do
            if not seen[name] and not list[name] then
                list[name], changed = true, true
                if list == seen then skipped[name] = nil end
            end
        end
        if changed then Attempt("Saving which tutorials you've seen", Save) end
    end

    -- Runs once a frame, only until the popup is gone. If it won't close, it comes back, so nobody gets
    -- stuck behind something they can't see.
    local function CheckClosed(popup, visibility, words)
        local began = os.clock()
        local function Check()
            if not (IsReal(popup) and popup:IsInViewport()) then
                context.Log("Closed a tutorial: " .. words .. ".")
            elseif os.clock() - began < MOST_WAIT then
                ExecuteInGameThreadAfterFrames(1, function() Attempt("Closing a tutorial", Check) end)
            else
                popup:SetVisibility(visibility)
                context.Log("A tutorial wouldn't close, so it's showing again: " .. words .. ".")
            end
        end
        Check()
    end

    local function Close(popup, words, button)
        button = button or "Button_Close"
        local close = FindPress(popup, button)
        if not close then error("its " .. button .. " wasn't found") end
        local visibility = popup:GetVisibility()
        popup:SetVisibility(HIDDEN)
        if Attempt("Pressing Close on a tutorial", function() popup[close](popup) end) then
            CheckClosed(popup, visibility, words)
        else
            popup:SetVisibility(visibility)
        end
    end

    -- Leaves it open or closes it. If the name isn't known, New Only shows it, to be safe.
    local function Decide(popup, names)
        local address = popup:GetAddress()
        if decided[address] then -- another page was added to one that's already open
            if decided[address] == "shown" then Remember(names or {}, seen) end
            return
        end
        local settings = context.Active()
        local show = settings and settings.Show
        local allSeen = names ~= nil
        for _, name in ipairs(names or {}) do allSeen = allSeen and seen[name] == true end
        if show == "Disabled" or show == "NewOnly" and allSeen then
            decided[address] = "closed"
            if names then Remember(names, skipped) end
            Close(popup, names and table.concat(names, ", ") or "its name isn't known")
        else
            decided[address] = "shown"
            Remember(names or {}, seen)
        end
    end

    local function OnSmall(popup)
        if popup.ReviewMode then return end
        local name = popup["Tutorial Name"]:ToString()
        local isLesson = name:find(LESSON) and not lessonSkipped
        if popup.bLockedByCode or popup.bHasRows or popup.bCompactMode or isLesson then
            Remember({ name }, seen)
            return
        end
        Decide(popup, { name })
    end

    -- The game asking if you want the lesson. The jewellery bench asks about its guide the same way.
    local function OnQuestion(popup)
        local controller = FindFirstOf("BP_GCMCPlayerController_C")
        local seat = IsReal(controller) and controller.Pawn
        if seat and IsReal(seat) and seat:GetClass():GetFName():ToString() == JEWELLERY_BENCH then return end
        if not IsReal(FindFirstOf("BP_RockSampleTutorialDirector_C")) then return end -- it runs the lesson

        local hadLesson = false
        for name in pairs(seen) do hadLesson = hadLesson or name:find(LESSON) ~= nil end
        local show = context.Active().Show
        lessonSkipped = show == "Disabled" or show == "NewOnly" and hadLesson
        if lessonSkipped then
            Close(popup, "the rock sample lesson", "Button_Cancel") -- this one says Skip
        else
            Remember({ LESSON_QUESTION }, seen)
        end
    end

    -- The pause menu uses the same big window for reading old ones, so only look at the game's own.
    local function OnBig(popup)
        local game = FindFirstOf("BP_TutorialSubsystem_C")
        local current = IsReal(game) and game.WBP_Tutorial_BigWindow
        if not (current and IsReal(current)) or current:GetAddress() ~= popup:GetAddress() then return end
        local names
        Attempt("Finding a tutorial's name", function() names = NamesInBigWindow(popup) end)
        Decide(popup, names)
    end

    -- The save keeps its own list of the ones it has shown. Leave out any that are on screen right now,
    -- since those are still being decided.
    local function ReadHistory(game)
        local open = {}
        game.WBPs_TutorialCorner:ForEach(function(_, entry)
            local popup = entry:get()
            if IsReal(popup) then open[popup["Tutorial Name"]:ToString()] = true end
        end)
        local big = game.WBP_Tutorial_BigWindow
        if IsReal(big) and big:IsInViewport() then
            for _, name in ipairs(NamesInBigWindow(big) or {}) do open[name] = true end
        end
        local names = {}
        game.TutorialReviewHistory:ForEach(function(_, entry)
            local name = entry:get():ToString()
            if not open[name] and not skipped[name] then table.insert(names, name) end
        end)
        Remember(names, seen)
    end

    -- Runs the callback after the game's function. Safe to call again; it only connects once.
    -- Returns true if it just connected.
    local function Follow(classPath, name, callback)
        local path = classPath .. ":" .. name
        local fn = StaticFindObject(path)
        if not IsReal(fn) or hooked[path] == fn:GetAddress() then return false end
        RegisterHook(path, function(self)
            Attempt("Following tutorials", function() callback(self:get()) end)
        end)
        hooked[path] = fn:GetAddress()
        return true
    end

    local function Soon(callback)
        return function(popup)
            ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
                Attempt("Checking a tutorial", function()
                    if context.Active() and IsReal(popup) and popup:IsInViewport() then callback(popup) end
                end)
            end)
        end
    end

    -- A new popup can get the address of an old one that's gone.
    local function Opened(callback)
        local soon = Soon(callback)
        return function(popup)
            decided[popup:GetAddress()] = nil
            soon(popup)
        end
    end

    local function Connect()
        Attempt("Following tutorials", function()
            for _, class in ipairs({ SMALL_CLASS, BIG_CLASS, QUESTION_CLASS }) do
                if not IsReal(StaticFindObject(class)) then LoadAsset(class:match("^[^.]+")) end
            end
            Follow(SMALL_CLASS, "Construct", Opened(OnSmall))
            Follow(BIG_CLASS, "Construct", Opened(OnBig))
            Follow(BIG_CLASS, "AddTutorial", Soon(OnBig)) -- another page, on one that's already open
            Follow(QUESTION_CLASS, "Construct", Soon(OnQuestion))
            if Follow(GAME_CLASS, "LoadGame", ReadHistory) then
                local game = FindFirstOf("BP_TutorialSubsystem_C") -- a save may be loaded already
                if IsReal(game) then ReadHistory(game) end
            end
        end)
    end

    LoadSaved()

    -- The game does this when a save loads, and when you sit down at or leave a station.
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)
end

return TutorialPopups

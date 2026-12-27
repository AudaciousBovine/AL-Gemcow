--[[
    Game Settings Test
    Checks that a script can read and change the game's own settings, before we build our own settings pages. It flips
    Quick Move and puts it back, then turns the game to French for a few seconds and puts that back too.

    Gemcow Settings runs this file when its button is pressed (see mod.json). Everything it finds goes in the log, and
    each step is written there before it runs, so if the game crashes, the last line says where.
]]

local CONSOLE, MANAGER = "/Script/AutoSettings.Default__ConsoleUtils", "/Script/AutoSettings.Default__SettingsManager"
local LANGUAGES = "/Script/Engine.Default__KismetInternationalizationLibrary"
local QUICK_MOVE, LANGUAGE = "gcmc.QuickMove", "gcmc.language"
local FRAMES_BETWEEN, FRAMES_TO_LOOK = 10, 240 -- the second is how long the game stays in French
local RUNNING = "GemcowDebug.GameSettingsTest" -- so pressing it twice doesn't run two at once

if package.loaded[RUNNING] then return end
package.loaded[RUNNING] = true

local function Log(text) print("[GemcowDebug] [GameSettings] " .. text .. "\n") end

local function Console() return StaticFindObject(CONSOLE) end
local function Manager() return StaticFindObject(MANAGER) end

local function Plain(value) return type(value) == "userdata" and value:ToString() or value end

local function QuickMove() return Console():GetBoolCVar(FName(QUICK_MOVE)) end
local function Language() return Plain(Console():GetStringCVar(FName(LANGUAGE))) end
local function Spoken() return Plain(StaticFindObject(LANGUAGES):GetCurrentLanguage()) end

local function Data(name, value) return { Key = FName(name), Value = value } end

local function Check(what, isRight) Log((isRight and "OK: " or "NOT RIGHT: ") .. what) end

local before = {} -- what to put back

-- Each has a name, what it does, and how many frames to wait after it.
local STEPS = {
    { "Reading", function()
        before.QuickMove, before.Language = QuickMove(), Language()
        Log("Quick Move is " .. tostring(before.QuickMove) .. ", the language is " .. tostring(before.Language)
            .. ", and the game is speaking " .. tostring(Spoken()) .. ".")
        Check("both could be read", type(before.QuickMove) == "boolean" and type(before.Language) == "string")
    end },
    { "Changing Quick Move", function() Console():SetBoolCVar(FName(QUICK_MOVE), not before.QuickMove) end },
    { "Checking Quick Move", function() Check("Quick Move changed", QuickMove() == not before.QuickMove) end },
    { "Putting Quick Move back, the way the game's own page does", function()
        Manager():ApplySettingStatic(Data(QUICK_MOVE, tostring(before.QuickMove)))
    end },
    { "Checking it's back", function() Check("Quick Move is back", QuickMove() == before.QuickMove) end },
    { "Saving Quick Move, as it was", function()
        Manager():SaveSettingStatic(Data(QUICK_MOVE, tostring(before.QuickMove)))
    end },
    { "Turning the game French", function()
        Manager():ApplySettingStatic(Data(LANGUAGE, before.Language == "fr" and "en" or "fr"))
    end, FRAMES_TO_LOOK },
    { "Checking the language", function()
        Log("The language is " .. tostring(Language()) .. ", and the game is speaking " .. tostring(Spoken()) .. ".")
        Check("the language changed", Language() ~= before.Language)
    end },
}

local function PutBack()
    if before.QuickMove ~= nil and QuickMove() ~= before.QuickMove then
        Console():SetBoolCVar(FName(QUICK_MOVE), before.QuickMove)
    end
    if before.Language and Language() ~= before.Language then
        Console():SetStringCVar(FName(LANGUAGE), before.Language)
    end
end

local function Finish()
    local worked, problem = pcall(PutBack)
    if not worked then Log("Putting things back didn't work: " .. tostring(problem)) end
    ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN, function()
        pcall(function()
            Check("everything is how it was", QuickMove() == before.QuickMove and Language() == before.Language)
            Log("The game is speaking " .. tostring(Spoken()) .. ". Done.")
        end)
        package.loaded[RUNNING] = nil
    end)
end

local function Run(number)
    local step = STEPS[number]
    if not step then return Finish() end
    Log("Step " .. number .. ": " .. step[1])
    local worked, problem = pcall(step[2])
    if not worked then
        Log("That didn't work: " .. tostring(problem))
        if number == 1 then return Finish() end -- it doesn't know what to put back
    end
    ExecuteInGameThreadAfterFrames(step[3] or FRAMES_BETWEEN, function() Run(number + 1) end)
end

Run(1)

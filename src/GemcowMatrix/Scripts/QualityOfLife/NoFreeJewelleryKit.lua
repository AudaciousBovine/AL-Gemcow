--[[
    No Free Jewellery Kit
    The first time you design at the Jewelry Station, the game gives you copper and a small gem for its guide, even
    if you don't want the guide. With this on, you only get them once you've started the guide.

    The save has a note for each one that says it's been given. This sets both ahead of time, so the game doesn't.
    The guide needs that exact gem, so if it starts without one, the notes are cleared and the game gives you both.
    The notes stay in your save, so turning this off later doesn't bring them back.
]]

local Follow = require("Framework.Follow")
local IsReal = require("Framework.Pieces").IsReal
local State = require("Framework.State.State")

local NoFreeJewelleryKit = {}

local BENCH_CLASS = "/Game/AGCMC/OreAndGem/Adornment/BP_AdornmentWorkbench.BP_AdornmentWorkbench_C"
local GUIDE_LIBRARY = "/Script/GCMC.Default__JewelryTutorialLibrary"
local WEARING = 30 -- from this stage on, the guide is about wearing what you made, which doesn't need the kit

local hasTried = false -- so it's only given once each time you sit down, even if something goes wrong

-- The save that's being played, or nil.
local function CurrentSave()
    local keeper = FindFirstOf("GCMCSaveSafetySubsystem")
    local save = IsReal(keeper) and keeper.LiveCustomSave
    return save and IsReal(save) and save or nil
end

local function SetGiven(save, isGiven)
    save.bFirstJewelryMetalGranted, save.bFirstJewelryGemGranted = isGiven, isGiven
end

-- The save keeps the gem's ID once the game has really given it to you.
local function HasHadGem(save)
    local id = save.FirstJewelryGem
    return id.A ~= 0 or id.B ~= 0 or id.C ~= 0 or id.D ~= 0
end

function NoFreeJewelleryKit.Start(context)
    local function KeepFromGiving()
        context.Attempt("Keeping the free jewellery kit away", function()
            local save = context.Active() and CurrentSave()
            if not save or save.bFirstJewelryMetalGranted and save.bFirstJewelryGemGranted then return end
            SetGiven(save, true)
            context.Log("The game won't give you the free jewellery kit.")
        end)
    end

    local function GiveForGuide(bench)
        local save = CurrentSave()
        if not save or HasHadGem(save) then return end
        SetGiven(save, false)
        bench:GrantFirstJewelryKit()
        if HasHadGem(save) then
            context.Log("The jewellery guide started, so the game gave you its kit.")
        else
            SetGiven(save, true)
            context.Log("The jewellery guide started, but the game didn't give you its gem.")
        end
    end

    -- The game does this each time something in the guide changes. The kit is given a frame later, once it's done.
    local function OnGuideChanged(bench)
        if hasTried or not context.Active() then return end
        local stage = StaticFindObject(GUIDE_LIBRARY):GetJewelryTutorial(bench).Stage
        if stage <= 0 or stage >= WEARING then return end
        hasTried = true
        ExecuteInGameThreadAfterFrames(1, function()
            context.Attempt("Giving the jewellery kit for the guide", function()
                if IsReal(bench) then GiveForGuide(bench) end
            end)
        end)
    end

    local function OnArrive()
        hasTried = false
        KeepFromGiving()
        Follow(BENCH_CLASS, "RefreshJewelryTutorial", OnGuideChanged, context.Attempt)
    end
    State.OnArrive(OnArrive)
    ExecuteInGameThread(OnArrive)

    NoFreeJewelleryKit.OnSettingsChanged = KeepFromGiving
end

return NoFreeJewelleryKit

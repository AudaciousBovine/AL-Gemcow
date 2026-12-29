--[[
    Scene Logger
    Counts how many textures and models are still getting sharper after the game starts, to find out when the main
    menu's background stops being blurry. Press the mark key when it looks sharp, then compare the times in the log.
    Lines start with SCENE.

    Each look goes through every loaded texture and model, which is slow, so it stops after a while. Nothing is kept
    between looks, so it can't touch one the game has thrown away.
]]

local Shared = require("Shared")

local SceneLogger = {}

local KIND = "StreamableRenderAsset" -- what the engine calls anything that can start blurry
local MENU_PAWN = "BP_MenuPawn_C" -- what you control on the main menu
local FRAMES_FIRST = 2 -- so the mod is done loading before this runs
local FRAMES_BETWEEN = 5
local LONGEST = 20 -- seconds
local MOST_NAMES = 3

local log

-- How many there are, how many are still changing, and the names of a few of those.
local function Count()
    local all, changing, names = FindAllOf(KIND) or {}, 0, {}
    for _, asset in ipairs(all) do
        if Shared.IsReal(asset) then
            local isChanging = asset.bHasStreamingUpdatePending
            if type(isChanging) ~= "boolean" then error("the game gave back a " .. type(isChanging), 0) end
            if isChanging then
                changing = changing + 1
                if #names < MOST_NAMES then names[#names + 1] = asset:GetFName():ToString() end
            end
        end
    end
    return #all, changing, names
end

-- Only counts once you've been on the menu, since you can have nothing, or something else, while the game starts.
local wasOnMenu = false
local function HasLeftMenu()
    local controller = Shared.Controller()
    local pawn = controller and controller.Pawn
    if not Shared.IsReal(pawn) then return false end
    local isOnMenu = Shared.NameOf(pawn) == MENU_PAWN
    wasOnMenu = wasOnMenu or isOnMenu
    return wasOnMenu and not isOnMenu
end

local function Watch()
    local start, last = os.clock(), os.clock()
    local lastChanging, lastAll
    local function Look()
        local now = os.clock()
        local passed, frame = now - start, (now - last) / FRAMES_BETWEEN
        if passed > LONGEST then return log("SCENE done looking.") end
        if HasLeftMenu() then return log("SCENE a save loaded, so stopping.") end
        local worked, all, changing, names = pcall(Count)
        if not worked then return log("SCENE couldn't look: " .. tostring(all)) end
        last = os.clock()
        if changing ~= lastChanging or all ~= lastAll then
            log(("SCENE %.2f s: %d of %d still sharpening. %.1f ms a frame, %.1f ms to look. %s"):format(
                passed, changing, all, frame * 1000, (last - now) * 1000, table.concat(names, ", ")))
        end
        lastChanging, lastAll = changing, all
        ExecuteInGameThreadAfterFrames(FRAMES_BETWEEN, Look)
    end
    Look()
end

function SceneLogger.Start(context)
    log = context.Log
    if context.IsOn() then ExecuteInGameThreadAfterFrames(FRAMES_FIRST, Watch) end
end

return SceneLogger

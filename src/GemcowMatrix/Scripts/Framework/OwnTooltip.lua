--[[
    Own Tooltip
    OwnTooltip.Add(owner, piece, words) shows a small box with those words when the mouse rests on the piece. Owner is
    the window it's on, and the piece has to be one the mouse can touch.

    The engine has these too, but it hides them whenever the mouse is clicked, and that can't be turned off. So this
    looks once a frame where the mouse is, only while there's something with words to look for. TooltipBox is the box.
]]

local ByName = require("Framework.ByName")
local MouseOn = require("Framework.MouseOn")
local TooltipBox = require("Framework.TooltipBox")

local OwnTooltip = {}

local WAIT = 0.15 -- seconds the mouse has to rest on it, the same as the engine's

local watched = {} -- each has its Owner and Piece by name, its Words, and its Mouse
local over, since, box -- the one the mouse is on, since when, and its box once that's open
local isLooking = false

-- A window can be put on the screen after its pieces are made, so it's only gone if it was there before.
local function IsGone(one)
    if not ByName.Find(one.Piece) then return true end
    local isUp = ByName.OnScreen(one.Owner) ~= nil
    local wasUp = one.WasUp
    one.WasUp = isUp
    return wasUp and not isUp
end

local function FindOver()
    local found
    for i = #watched, 1, -1 do
        local one = watched[i]
        if IsGone(one) then
            table.remove(watched, i)
        elseif one.Mouse:Look(ByName.Find(one.Piece)) then
            found = one
        end
    end
    return found
end

local function CloseBox()
    if box then box:Close() end
    box = nil
end

local function Look()
    local now = FindOver()
    if now ~= over then
        CloseBox()
        over, since = now, os.clock()
    end
    if over and not box and os.clock() - since >= WAIT then
        box = TooltipBox.Open(ByName.Find(over.Owner):GetOwningPlayer(), over.Words)
    end
    if box then box:Follow() end
end

local function EveryFrame()
    local worked, problem = pcall(Look)
    if not worked then -- it would only go wrong again every frame
        print("[GemcowMatrix] The words by the mouse didn't work: " .. tostring(problem) .. "\n")
        pcall(CloseBox)
        watched, over, box = {}, nil, nil
    end
    isLooking = #watched > 0
    if isLooking then ExecuteInGameThreadAfterFrames(1, EveryFrame) end
end

function OwnTooltip.Add(owner, piece, words)
    watched[#watched + 1] = { Owner = ByName.PathOf(owner), Piece = ByName.PathOf(piece), Words = words,
        Mouse = MouseOn.New() }
    if isLooking then return end
    isLooking = true
    ExecuteInGameThreadAfterFrames(1, EveryFrame)
end

return OwnTooltip

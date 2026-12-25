--[[
    JustOne
    When the game asks how many, this answers one, without you seeing the window. Only for a window the Space key
    opened. One you opened by clicking works like normal.

    JustOne.Answer(window, log) is run each frame, and gives back true once it's done. It only confirms after the
    window itself says 1. If it doesn't, it shows you the window, so you never use up more than you meant to.
    JustOne.IsDone(window) is whether it already answered that one, since the game takes a moment to close it.
    JustOne.Show(window) lets you see it again.
]]

local Pieces = require("Framework.Pieces")
local Press = require("Framework.Press")

local JustOne = {}

local MOST_FRAMES = 90 -- to keep it hidden for, while it closes

local ready -- the address of the window that was set to one, which gets confirmed on the next frame
local answered -- and of the one that was confirmed, until it's gone

-- The game fades either the window or what's in it, so this covers both.
local function SetOpacity(window, opacity)
    window:SetRenderOpacity(opacity)
    local inside = Pieces.IsReal(window.WidgetTree) and window.WidgetTree.RootWidget
    if inside and Pieces.IsReal(inside) then inside:SetRenderOpacity(opacity) end
end

local function SaysOne(window)
    return window.Text_Num.Text:ToString():match("%d[%d.,]*") == "1"
end

-- Moves the slider, the same as dragging it. The full name has a number in it that updates can change.
local function MoveSlider(window, value)
    local name
    window:GetClass():ForEachFunction(function(fn)
        local full = fn:GetFName():ToString()
        if full:find("^BndEvt") and full:find("OnFloatValueChangedEvent", 1, true) then name = full end
    end)
    if not name then error("the slider for how many has no event") end
    window.Slider_210:SetValue(value)
    window[name](window, value)
end

local function KeepHidden(window, framesLeft)
    ExecuteInGameThreadAfterFrames(1, function()
        pcall(function()
            if framesLeft > 0 and Pieces.IsShowing(window) then
                SetOpacity(window, 0)
                return KeepHidden(window, framesLeft - 1)
            end
            answered = nil
            if Pieces.IsReal(window) then SetOpacity(window, 1) end -- in case the game uses it again
        end)
    end)
end

function JustOne.IsDone(window) return answered ~= nil and window:GetAddress() == answered end

function JustOne.Show(window)
    ready = nil
    if Pieces.IsShowing(window) then SetOpacity(window, 1) end
end

function JustOne.Answer(window, log)
    SetOpacity(window, 0)
    local address = window:GetAddress()
    if ready ~= address then
        -- The slider may count from one, or go from the least to the most.
        for _, value in ipairs({ 1, window.Slider_210.MinValue }) do
            MoveSlider(window, value)
            if SaysOne(window) then
                ready = address
                return false -- confirms on the next frame, in case the game is still filling it in
            end
        end
        log("Couldn't set it to one. It says: " .. window.Text_Num.Text:ToString())
        JustOne.Show(window)
        return true
    end
    if not SaysOne(window) then
        ready = nil
        return false
    end
    if not Press(window.Button_Num_Confirm) then return false end
    log("Set it to one, and confirmed.")
    ready, answered = nil, address
    KeepHidden(window, MOST_FRAMES)
    return true
end

return JustOne

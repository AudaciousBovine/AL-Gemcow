--[[
    Notice
    A short message near the top of the screen that goes away by itself.
]]

local Dragging = require("Framework.Dragging")
local Pieces = require("Framework.Pieces")

local Notice = {}

local LAYER = 1002 -- above every other window of ours
local FRAMES_SHOWN = 150 -- about two seconds
local MIDDLE_OF_IT = { X = 0.5, Y = 0.5 }
local ACROSS, DOWN = 50, 12 -- where it goes, in percent of the screen
local EDGE = { Left = 32, Top = 14, Right = 32, Bottom = 14 }

local window
local turn = 0 -- goes up with each message, so an older one's wait doesn't hide a newer one

function Notice.IsOurs(address) return Pieces.IsReal(window) and window:GetAddress() == address end

function Notice.Hide()
    turn = turn + 1
    if Pieces.IsReal(window) then window:RemoveFromParent() end
    window = nil
end

function Notice.Show(controller, words)
    Notice.Hide()
    window = Pieces.Window(controller)
    local content = Pieces.Plain("Overlay", window)
    Pieces.Layer(content, Pieces.Text(controller, words, "L"), Pieces.MIDDLE, Pieces.MIDDLE, EDGE)
    window.NamedSlot:SetContent(content)
    window:SetVisibility(Pieces.CLICK_THROUGH)
    window:AddToViewport(LAYER)
    Dragging.Place(window, controller, MIDDLE_OF_IT, ACROSS, DOWN)
    local this = turn
    ExecuteInGameThreadAfterFrames(FRAMES_SHOWN, function()
        if turn == this then Notice.Hide() end
    end)
end

return Notice

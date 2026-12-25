--[[
    Hide UI
    Hides everything on the screen that isn't Bezel's, and puts it back just as it was. The game is paused
    meanwhile, so it can't change any of it.
]]

local Pieces = require("Framework.Pieces")

local HideUI = {}

local hidden = {} -- each window, and how visible it was
local isHidden = false

function HideUI.IsHidden() return isHidden end

-- IsOurs(address) says which windows to leave alone.
function HideUI.Hide(isOurs)
    if isHidden then return end
    isHidden = true
    for _, widget in ipairs(FindAllOf("UserWidget") or {}) do
        -- Only whole windows are on the screen by themselves. What's inside them goes with them.
        if widget:IsValid() and widget:IsInViewport() and not isOurs(widget:GetAddress()) then
            hidden[#hidden + 1] = { Widget = widget, Visibility = widget:GetVisibility() }
            widget:SetVisibility(Pieces.HIDDEN)
        end
    end
end

function HideUI.Show()
    local before = hidden
    hidden, isHidden = {}, false
    for _, window in ipairs(before) do
        if window.Widget:IsValid() then window.Widget:SetVisibility(window.Visibility) end
    end
end

return HideUI

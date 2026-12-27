--[[
    Tab List
    A column of tabs down the side of a screen. It scrolls if there are more than fit, with the bar on its left.

    - TabList.New(owner, tabs, onPick, isLeft) is one. Each tab has a Name, and an Icon if it has one. onPick(place)
      runs when one is clicked. IsLeft puts their icons and names at the left side.
    - list.Piece is what goes on the screen, and list.Buttons are for OwnButton.Watch.
    - list:Pick(place) shows which one is picked. It doesn't run onPick.
]]

local OwnButton = require("Framework.OwnButton")
local OwnScroll = require("Framework.OwnScroll")
local Pieces = require("Framework.Pieces")

local TabList = {}
TabList.__index = TabList

function TabList.New(owner, tabs, onPick, isLeft)
    local self = setmetatable({ Buttons = {} }, TabList)
    self.Piece = OwnScroll.Make(owner)
    OwnScroll.BarOnLeft(self.Piece)
    for i, tab in ipairs(tabs) do
        local button = OwnButton.Make(owner, { Words = tab.Name, Icon = tab.Icon, Kind = "Tab", Left = isLeft,
            OnClick = function() onPick(i) end })
        OwnScroll.MirrorBack(button.Piece)
        self.Piece:AddChild(button.Piece):SetHorizontalAlignment(Pieces.LEFT) -- mirrored, so it's at the right
        self.Buttons[i] = button
    end
    return self
end

function TabList:Pick(place)
    for i, button in ipairs(self.Buttons) do button:Pick(i == place) end
end

return TabList

--[[
    Continue Card
    Shows which playthrough Continue will load, on a card at the right of the button while the mouse is on it. It's the
    same card as on Load Game. There's none while the save system is off.

    - ContinueCard.New(menu, attempt, log) is one for our main menu (see MenuPieces). It fades along with the menu.
    - card:Follow(looks) is for once the menu's buttons are made. Looks is all of the big ones, from the top. If
      Continue isn't one of them, the card never shows.
    - It goes in the list for OwnButton.Watch, like a button, but it's never clicked.
]]

local Pieces = require("Framework.Pieces")
local PlaythroughCard = require("Features.SaveCard.PlaythroughCard")
local PlaythroughNames = require("Features.SaveSystem.PlaythroughNames")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveLook = require("Features.SaveCard.SaveLook")
local SaveNotes = require("Features.SaveSystem.SaveNotes")
local Slide = require("Framework.Slide")
local Style = require("Framework.Style")

local ContinueCard = {}
ContinueCard.__index = ContinueCard

local CONTINUE = "Continue" -- its name on our main menu
local SIZE = Style.PlaythroughCard

function ContinueCard.New(menu, attempt, log)
    local self = setmetatable({ Menu = menu, Attempt = attempt, Log = log, IsOver = false }, ContinueCard)
    local owner = menu:Holder()
    self.Box = Pieces.Plain("SizeBox", owner)
    self.Box:SetWidthOverride(SIZE.Width)
    self.Box:SetHeightOverride(SIZE.Height)
    local outside = Pieces.InBox(owner, self.Box) -- the menu fades this one, so the two fades don't fight
    menu:AddRight(outside)
    self.Fade = Slide.New(function(now) self.Box:SetRenderOpacity(now.Opacity) end, { Opacity = 0 })
    self.Box:SetVisibility(Pieces.CLICK_THROUGH)
    return self
end

-- Only makes the card again if it's a different save now.
local function Refresh(self)
    local owner = self.Menu:Holder()
    if not owner then return end
    local newest = SaveKeeper.IsReady() and SaveFiles.Safely(SaveNotes.Playthroughs)[1]
    local key = newest and table.concat({ newest.Name, PlaythroughNames.Shown(newest.Name), newest.Main.Date }, "\n")
    if key == self.Key then return end
    self.Box:ClearChildren()
    self.Key, self.Name = key, nil
    if not newest then return end
    local piece, _, name = PlaythroughCard.New(owner, SaveLook.Of(owner, newest.Name, newest.Main, self.Log))
    self.Box:SetContent(piece)
    self.Name = name
end

local function TryRefresh(self) self.Attempt("Reading what Continue loads", function() Refresh(self) end) end

function ContinueCard:Follow(looks)
    self.Button, self.Key = nil, nil -- made again, since the language may have changed
    for i, look in ipairs(looks) do
        if look.Name == CONTINUE then
            self.Button = look.Button
            self.Menu:MoveRight(i, #looks)
            TryRefresh(self) -- so it's there right away
        end
    end
end

function ContinueCard:Look(seconds)
    local isOver = self.Button ~= nil and self.Button.IsOver == true
    if isOver ~= self.IsOver then
        self.IsOver = isOver
        if isOver then TryRefresh(self) end
        self.Fade:To({ Opacity = isOver and 1 or 0 }, isOver and Style.Fade.In or Style.Fade.Out)
    end
    self.Fade:Look(seconds)
    if self.Name then self.Name:Look(seconds, isOver) end
    return false
end

return ContinueCard

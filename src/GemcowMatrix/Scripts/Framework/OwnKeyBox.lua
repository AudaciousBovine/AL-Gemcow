--[[
    Own Key Box
    A button that shows a key, for picking another one. Click it, then press the new key. It stays pressed in until
    then. Escape cancels that, and a right click unbinds it. The engine's own key picker is over it, but can't be seen.

    - OwnKeyBox.Make(owner, look) is one. Look has the Key it starts with, by its name in UE4SS, and OnPick(key,
      name), where name is the game's name for it, or nothing when it's unbound. Shift, Ctrl and Alt can only be picked
      if it has IsAny. OnCant(name) gets the game's name for a key that can't be. IsAll is for one of the game's own
      keys, which can be anything. Draw(key) gives back something else to show for it.
    - box.Piece is what goes on the screen. box.Catcher is what gets the clicks. It can go over something bigger.
    - box:Set(key) shows another key, and box:Redraw() draws the same one again.
    - box:Step(seconds) looks at the mouse. Call it once a frame. Gives back true if it was just clicked.
]]

local Cap = require("Framework.Cap")
local GameKeys = require("Framework.GameKeys")
local OwnButton = require("Framework.OwnButton")
local Pieces = require("Framework.Pieces")
local Presses = require("Framework.Presses")
local Text = require("Framework.Localization").Text

local OwnKeyBox = {}
OwnKeyBox.__index = OwnKeyBox

local RightClicks = Presses.Of("RIGHT_MOUSE_BUTTON")

local CAP_SCALE = 1.5 -- how much bigger the key is than on the game's small buttons
local QUIET = 4 -- frames after picking a key when a right click doesn't count, since it can be what was picked
-- Pressing the right button makes the engine lose track of what the mouse is on, sometimes before we hear about the
-- click. So this many frames after the mouse was on it still count.
local NEAR = 8
local lastOver -- the box it was on last, since the next one can be that close
local NO_KEY, CANCEL = "None", "Escape" -- the game's names for them

local function ShowKey(self, name) self.Catcher:SetSelectedKey({ Key = { KeyName = FName(name) } }) end

function OwnKeyBox.Make(owner, look)
    local self = setmetatable({ Owner = owner, OnPick = look.OnPick, OnCant = look.OnCant,
        IsAny = look.IsAny, IsAll = look.IsAll, DrawKey = look.Draw, Quiet = 0, Near = 0,
        Clicks = RightClicks() }, OwnKeyBox)
    self.Button = OwnButton.Make(owner, { Words = Text("Keybinds.PressAKey"), Kind = "Control" })
    self.Holder = Pieces.Plain("Overlay", owner)
    self.Button:Carry(self.Holder, Pieces.MIDDLE)
    self.Piece = self.Button.Piece
    self.Piece:SetVisibility(Pieces.CLICK_THROUGH)

    self.Catcher = Pieces.Plain("InputKeySelector", owner)
    self.Catcher:SetAllowModifierKeys(false)
    self.Catcher:SetAllowGamepadKeys(false)
    self.Catcher:SetRenderOpacity(0.0)
    self:Set(look.Key)
    self:ShowWaiting(false)
    return self
end

-- These two are so a button can use this to know about the mouse.
function OwnKeyBox:IsHovered() return self.Catcher:IsHovered() end

function OwnKeyBox:IsPressed() return false end

function OwnKeyBox:Set(key)
    if key == self.Key then return end
    self.Key = key
    self:Redraw()
end

function OwnKeyBox:Redraw()
    self.Holder:ClearChildren()
    local piece = self.DrawKey and self.DrawKey(self.Key)
        or Cap.Make(self.Owner:GetOwningPlayer(), self.Owner, self.Key, CAP_SCALE)
    Pieces.Layer(self.Holder, piece, Pieces.MIDDLE, Pieces.MIDDLE)
end

function OwnKeyBox:ShowWaiting(isWaiting)
    self.IsWaiting, self.Button.StaysDown = isWaiting, isWaiting
    self.Button.Words:SetVisibility(isWaiting and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
    self.Holder:SetVisibility(isWaiting and Pieces.HIDDEN or Pieces.CLICK_THROUGH)
end

-- What was just pressed. Nothing changes for Escape, or a key that can't be used, such as one UE4SS can't hear.
function OwnKeyBox:TakeKey()
    local name = self.Catcher.SelectedKey.Key.KeyName:ToString()
    ShowKey(self, NO_KEY) -- so the same one can be picked again
    if name == NO_KEY or name == CANCEL then return end
    local key = GameKeys.NameOf(name)
    if key == self.Key then return end
    if self.IsAll or Key[key] or self.IsAny and GameKeys.Modifier(key) then return self.OnPick(key, name) end
    if self.OnCant then self.OnCant(name) end
end

function OwnKeyBox:Step()
    local clicks, isOver = RightClicks(), self:IsHovered()
    local isRightClick = clicks ~= self.Clicks
    self.Clicks, self.Quiet = clicks, math.max(0, self.Quiet - 1)
    self.Near = isOver and NEAR or math.max(0, self.Near - 1)
    if isOver then lastOver = self end
    if self.Near == 0 and not self.IsWaiting then return false end
    local wasWaiting, isWaiting = self.IsWaiting, self.Catcher:GetIsSelectingKey() == true
    if isWaiting ~= wasWaiting then
        self:ShowWaiting(isWaiting)
        if not isWaiting then
            self.Quiet = QUIET
            self:TakeKey()
        end
        return isWaiting
    end
    if isRightClick and lastOver == self and self.Quiet == 0 and not isWaiting and self.Key ~= GameKeys.UNBOUND then
        self.Button:Tap()
        self.OnPick(GameKeys.UNBOUND)
        return true
    end
    return false
end

function OwnKeyBox.OnClick() end -- the engine's picker already did it

return OwnKeyBox

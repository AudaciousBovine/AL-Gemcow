--[[
    Own Key Pair
    Two key boxes side by side, for the two keys that something can have. Each works by itself (see OwnKeyBox).

    - OwnKeyPair.Make(owner, look) is one. Look is the same as for OwnKeyBox, but Keys is both of them as words, from
      OwnKeyPair.Both, and OnPick(keys, name, place) gets both too, then the game's name for the new one, and which
      it was, 1 or 2.
    - OwnKeyPair.Both(first, second) is two keys as words, and OwnKeyPair.Split(keys) is each of them again.
    - pair.Piece is what goes on the screen, and pair.Parts are its boxes, for SettingRow.
    - pair:Set(keys) shows others, pair:Redraw() draws the same ones again, and pair:Enable(false) greys them out.
]]

local OwnKeyBox = require("Framework.OwnKeyBox")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnKeyPair = {}
OwnKeyPair.__index = OwnKeyPair

local BOX, GAP = Style.Button.Control, Style.Space.Small

OwnKeyPair.WIDTH = BOX.Width * 2 + GAP

function OwnKeyPair.Both(first, second) return first .. " " .. second end

function OwnKeyPair.Split(keys) return keys:match("^(%S+) (%S+)$") end

-- One box, as something that SettingRow can look at like a button.
local function MakePart(box)
    local part = { Box = box, Light = 0, OnClick = box.OnClick }
    function part.Look(_, seconds)
        local isClicked = box:Step(seconds)
        box.Button:Draw(box:IsHovered(), false, seconds)
        part.Light = box.Button.Light
        return isClicked
    end
    return part
end

function OwnKeyPair.Make(owner, look)
    local self = setmetatable({ Keys = look.Keys, Parts = {} }, OwnKeyPair)
    self.Piece = Pieces.Plain("HorizontalBox", owner)
    self.Piece:SetVisibility(Pieces.ONLY_INSIDE)
    for place, key in ipairs({ OwnKeyPair.Split(look.Keys) }) do
        local box = OwnKeyBox.Make(owner, { Key = key, IsAny = look.IsAny, IsAll = look.IsAll, Draw = look.Draw,
            OnCant = look.OnCant, OnPick = function(new, name) look.OnPick(self:With(place, new), name, place) end })
        local layers = Pieces.Plain("Overlay", owner)
        layers:SetVisibility(Pieces.ONLY_INSIDE)
        Pieces.Layer(layers, box.Piece, Pieces.FILL, Pieces.FILL)
        Pieces.Layer(layers, box.Catcher, Pieces.FILL, Pieces.FILL)
        -- The engine's picker asks for more room than that, and would stretch the button.
        local sized = Pieces.InBox(owner, layers, BOX.Width, BOX.Height)
        sized:SetVisibility(Pieces.ONLY_INSIDE)
        Pieces.NextInLine(self.Piece, sized, place > 1 and GAP or 0)
        self.Parts[place] = MakePart(box)
    end
    return self
end

-- Both, with one of them changed.
function OwnKeyPair:With(place, key)
    local first, second = OwnKeyPair.Split(self.Keys)
    if place == 1 then return OwnKeyPair.Both(key, second) end
    return OwnKeyPair.Both(first, key)
end

function OwnKeyPair:Set(keys)
    self.Keys = keys
    for place, key in ipairs({ OwnKeyPair.Split(keys) }) do self.Parts[place].Box:Set(key) end
end

function OwnKeyPair:Redraw()
    for _, part in ipairs(self.Parts) do part.Box:Redraw() end
end

function OwnKeyPair:Enable(isOn)
    for _, part in ipairs(self.Parts) do
        part.Box.Button:Enable(isOn)
        part.Box.Catcher:SetVisibility(isOn and Pieces.VISIBLE or Pieces.HIDDEN)
    end
end

return OwnKeyPair

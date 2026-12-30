--[[
    Key Hint
    A small hint on one of our own screens: a keycap, and what the key does. There are none while Show Key Hints is off
    in the game's settings.

    KeyHint.New(owner, keys, words) gives back one, as tall as KeyHint.HEIGHT, or nothing while they're off. Keys are
    by their names in UE4SS. It's hidden until hint:Show(true).
]]

local GameSettings = require("Framework.GameSettings")
local Keycap = require("Framework.Keycap")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local KeyHint = { HEIGHT = 40 }
KeyHint.__index = KeyHint

local SETTING, ON = "gcmc.ShowInputHints", { ["true"] = true, ["1"] = true }
local SCALE = 1.25 -- the same as in the game's own hints

function KeyHint.New(owner, keys, words)
    if not ON[GameSettings.Read(SETTING)] then return nil end
    local line = Pieces.Plain("HorizontalBox", owner)
    Pieces.NextInLine(line, (Keycap.Line(owner, keys, SCALE)), 0)
    Pieces.NextInLine(line, Pieces.Words(owner, words, Style.Text.Medium, Style.Colour.Text), Style.Space.Small)
    line:SetVisibility(Pieces.HIDDEN)
    return setmetatable({ Piece = line, IsShown = false }, KeyHint)
end

function KeyHint:Show(isShown)
    if isShown == self.IsShown then return end
    self.IsShown = isShown
    self.Piece:SetVisibility(isShown and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
end

return KeyHint

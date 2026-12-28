--[[
    Language Bar
    The button in the bottom right corner of our menus that changes the game's language. Clicking it opens the list of
    languages, each in its own language, so you can always find yours.

    - LanguageBar.New(owner, canvas, look) puts one on a "CanvasPanel" that fills the screen. Look can have OnPicked,
      for once the language has changed, and Hold(cancel), which gives Escape to the list while it's open (see
      SettingsScreen). Without that, it listens for Escape by itself, and Window is the one it closes (see EscapeGuard).
    - It goes in the list for OwnButton.Watch, like a button. bar.Piece is what to hide or fade.
    - LanguageBar.MIDDLE is how far its middle is from the bottom of the screen, to line things up with it.
    - bar:Release() gives Escape back to that window, for when the menu closes.
    - bar:Refresh() is for when the language may have changed somewhere else.
]]

local EscapeGuard = require("Framework.EscapeGuard")
local GameSettings = require("Framework.GameSettings")
local Localization = require("Framework.Localization")
local OwnButton = require("Framework.OwnButton")
local OwnDropdown = require("Framework.OwnDropdown")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local LanguageBar = {}
LanguageBar.__index = LanguageBar

local SETTING = "gcmc.language"
local LANGUAGES = { -- the ones the game has, in its order
    { Name = "English", Value = "en" }, { Name = "简体中文", Value = "zh" }, { Name = "繁體中文", Value = "zh-Hant" },
    { Name = "Español", Value = "es" }, { Name = "Deutsch", Value = "de" }, { Name = "Français", Value = "fr" },
    { Name = "日本語", Value = "ja" }, { Name = "한국어", Value = "ko" }, { Name = "Русский", Value = "ru" },
    { Name = "Português (Brasil)", Value = "pt-BR" },
}
local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local ICON, ARROW = TEXTURES .. "T_Icon_World", TEXTURES .. "T_TriArrow" -- it already points up
local SIZE, SPACE, ARROW_SIZE = Style.Button.Menu, Style.Space, Style.Icon.Small
local FROM_RIGHT, FROM_BOTTOM = 200, 80 -- the same spot on every menu
LanguageBar.MIDDLE = FROM_BOTTOM + SIZE.Height / 2
local CORNER = { X = 1.0, Y = 1.0 }
local EVERYWHERE = { Minimum = { X = 0.0, Y = 0.0 }, Maximum = CORNER }

local function NameOf(code)
    for _, language in ipairs(LANGUAGES) do
        if language.Value == code then return language.Name end
    end
    return code
end

local function PutInCorner(canvas, piece, up)
    local slot = canvas:AddChildToCanvas(piece)
    slot:SetAnchors({ Minimum = CORNER, Maximum = CORNER })
    slot:SetAlignment(CORNER)
    slot:SetPosition({ X = -FROM_RIGHT, Y = -FROM_BOTTOM - up })
    return slot
end

function LanguageBar.New(owner, canvas, look)
    local self = setmetatable({ Owner = owner, Canvas = canvas, OnPicked = look.OnPicked, Hold = look.Hold },
        LanguageBar)
    self.Button = OwnButton.Make(owner, { Words = NameOf(GameSettings.Read(SETTING)), Icon = ICON })
    local arrow = Pieces.InBox(owner, Pieces.Picture(owner, ARROW, Style.Colour.Icon), ARROW_SIZE, ARROW_SIZE)
    arrow:SetVisibility(Pieces.CLICK_THROUGH)
    self.Button:Carry(arrow, Pieces.RIGHT, { Right = SPACE.Medium })
    self.Piece = self.Button.Piece
    PutInCorner(canvas, self.Piece, 0):SetAutoSize(true)
    if not self.Hold then
        local guard = EscapeGuard.New(owner, canvas, look.Window)
        self.Guard = guard
        self.Hold = function(cancel) guard:Block(cancel ~= nil) end
    end
    return self
end

function LanguageBar:Release()
    if self.Guard then self.Guard:Release() end
end

function LanguageBar:Refresh() self.Button:SetWords(NameOf(GameSettings.Read(SETTING))) end

function LanguageBar:Pick(code)
    GameSettings.Set(SETTING, code)
    Localization.AskAgain()
    self:Refresh()
    if self.OnPicked then self.OnPicked() end
end

function LanguageBar:Open()
    local list = OwnDropdown.List(self.Owner, { Options = LANGUAGES, Value = GameSettings.Read(SETTING),
        Width = SIZE.Width, Most = #LANGUAGES, OnPick = function(code) self:Pick(code) end })
    local behind = self.Canvas:AddChildToCanvas(list.Behind)
    behind:SetAnchors(EVERYWHERE)
    behind:SetOffsets({ Left = 0, Top = 0, Right = 0, Bottom = 0 })
    local slot = PutInCorner(self.Canvas, list.Piece, SIZE.Height + SPACE.Small)
    slot:SetSize({ X = SIZE.Width, Y = list:Fit() })
    self.List = list
    self.Hold(function() self:Close() end)
end

function LanguageBar:Close()
    if not self.List then return end
    self.List.Behind:RemoveFromParent()
    self.List.Piece:RemoveFromParent()
    self.List = nil
    self.Hold(nil)
end

-- The same as a button's (see OwnButton). While the list is open, it's the list that gets looked at.
function LanguageBar:Look(seconds)
    if self.List and (self.List.IsDone or self.Guard and self.Guard:WasPressed()) then self:Close() end
    if not self.List then
        self.OnClick = function() self:Open() end
        return self.Button:Look(seconds)
    end
    self.Button:Draw(true, false, seconds) -- stays lit
    local clicked = self.List:Look(seconds)
    self.OnClick = clicked and clicked.OnClick
    return clicked ~= nil
end

return LanguageBar

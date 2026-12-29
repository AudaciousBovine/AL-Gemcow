--[[
    Menu Pieces
    Draws our main menu and pause menu: the logo, the column of big buttons, the small ones in the bottom left corner,
    and the language bar. It only draws. What's on it and what the buttons do comes from MainMenu or PauseMenu.

    MenuPieces.New(player, onLanguage, look) puts an empty one on the screen. onLanguage runs when the language is
    changed. Look can have a Layer, and the Window it's over, by its full name, if Escape closes that. With IsCentred,
    the big buttons are in the middle of the screen, without a logo. Then:
    - menu:Fill(big, small) makes the buttons again. Each is a look for OwnButton, and one without an OnClick is
      only something to read. One with IsOff is greyed out. Gives back the ones that can be clicked.
    - menu:AddBeside(piece, across) puts something else at the left of centred buttons. Across is how far its right side
      is from the middle of the screen. It fades along with the buttons.
    - menu:AddRight(piece) puts something at the right of the buttons, for a menu with a logo. It fades along with them
      too. menu:MoveRight(place, count) lines its top up with one of them, counted from the top, out of how many.
    - menu:SetLogo(picture) changes the logo.
    - menu:FadeLogo(isSeen, seconds) and menu:FadeButtons(isSeen, seconds) fade each part in or out. Both start hidden,
      and can't be clicked.
    - menu:Close(seconds) fades it all out and takes it down. menu:Remove() takes it down right away.
    - menu:Holder() is the window, or nil once it's gone. menu.Canvas is what everything is on, and menu.Window is the
      same as in look.
]]

local Fade = require("Framework.Fade")
local LanguageBar = require("Framework.LanguageBar")
local OwnButton = require("Framework.OwnButton")
local OwnScreen = require("Framework.OwnScreen")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local Style = require("Framework.Style")

local MenuPieces = {}
MenuPieces.__index = MenuPieces

-- About where things are on the game's own menu, in steps of 4. These are the real sizes on the screen.
local LAYER = 2
local LEFT = 272
local LOGO_WIDTH, LOGO_HEIGHT, LOGO_INDENT, LOGO_GAP = 656, 220, 20, 28
local SMALL_GAP, FROM_BOTTOM = 8, 44 -- right above the game's version number, and lined up with it
local MIDDLE_LEFT, MIDDLE, TOP_LEFT = { X = 0.0, Y = 0.5 }, Place.CENTRE, { X = 0.0, Y = 0.0 }
local MIDDLE_RIGHT = { X = 1.0, Y = 0.5 } -- the part of a piece beside the buttons that's lined up
local BOTTOM_LEFT = { X = 0.0, Y = 1.0 }

local function AddColumn(menu, canvas, holder, isCentred)
    local column = Pieces.Plain("VerticalBox", holder)
    menu.Logo = Pieces.Block(holder, Style.Colour.White)
    menu.Big = Pieces.Plain("VerticalBox", holder)
    local logoBox = Pieces.InBox(holder, menu.Logo, LOGO_WIDTH, LOGO_HEIGHT)
    column:AddChildToVerticalBox(logoBox):SetPadding(Place.Edges(LOGO_INDENT))
    column:AddChildToVerticalBox(menu.Big):SetPadding(Place.Edges(0, isCentred and 0 or LOGO_GAP))
    if isCentred then logoBox:SetVisibility(Pieces.HIDDEN) end
    local spot = isCentred and MIDDLE or MIDDLE_LEFT
    Place.From(canvas, column, spot, spot, isCentred and 0 or LEFT, 0)
    column:SetVisibility(Pieces.ONLY_INSIDE)
    menu.Big:SetVisibility(Pieces.CLICK_THROUGH) -- until it fades in
end

local function AddCorner(menu, canvas, holder)
    menu.Small = Pieces.Plain("VerticalBox", holder)
    Place.From(canvas, menu.Small, BOTTOM_LEFT, BOTTOM_LEFT, 0, -FROM_BOTTOM)
    menu.Small:SetVisibility(Pieces.CLICK_THROUGH)
end

-- For some of the menu's pieces together. They start see-through.
local function MakeFade(menu, pieces)
    return Fade.New(function(opacity)
        if not menu:Holder() then return false end
        for _, piece in ipairs(pieces) do piece:SetRenderOpacity(opacity) end
    end, 0)
end

function MenuPieces.New(player, onLanguage, look)
    look = look or {}
    local menu = setmetatable({ Window = look.Window }, MenuPieces)
    local screen, holder = OwnScreen.Make(player)
    local canvas = screen.Canvas
    menu.Screen, menu.Canvas = screen, canvas
    AddColumn(menu, canvas, holder, look.IsCentred)
    AddCorner(menu, canvas, holder)
    menu.Language = LanguageBar.New(holder, canvas, { OnPicked = onLanguage, Window = look.Window })
    menu.Language.Piece:SetVisibility(Pieces.CLICK_THROUGH)
    holder:AddToViewport(look.Layer or LAYER)
    menu.LogoFade = MakeFade(menu, { menu.Logo })
    menu.Parts = { menu.Big, menu.Small, menu.Language.Piece }
    menu.ButtonFade = MakeFade(menu, menu.Parts)
    return menu
end

function MenuPieces:Holder() return self.Screen:Holder() end

function MenuPieces:Fill(big, small)
    local holder, clickable = self:Holder(), {}
    if not holder then return clickable end
    self.Big:ClearChildren()
    self.Small:ClearChildren()
    local function Make(look)
        local button = OwnButton.Make(holder, look)
        if look.IsOff then button:Enable(false) end
        if look.OnClick then clickable[#clickable + 1] = button end
        look.Button = button
        return button.Piece
    end
    for _, look in ipairs(big) do
        self.Big:AddChildToVerticalBox(Make(look)):SetHorizontalAlignment(Pieces.LEFT)
    end
    for i, look in ipairs(small) do
        Place.Under(self.Small, Make(look), i > 1 and SMALL_GAP or 0)
    end
    self.Language:Refresh()
    clickable[#clickable + 1] = self.Language
    return clickable
end

-- Fades in along with the buttons.
local function AddPart(menu, piece)
    piece:SetVisibility(Pieces.CLICK_THROUGH)
    piece:SetRenderOpacity(0.0)
    menu.Parts[#menu.Parts + 1] = piece
end

function MenuPieces:AddBeside(piece, across)
    Place.From(self.Canvas, piece, MIDDLE, MIDDLE_RIGHT, -across, 0)
    AddPart(self, piece)
end

function MenuPieces:AddRight(piece)
    self.Right = Place.From(self.Canvas, piece, MIDDLE_LEFT, TOP_LEFT, 0, 0)
    AddPart(self, piece)
end

-- The logo and the buttons are in the middle of the screen together, from top to bottom.
function MenuPieces:MoveRight(place, count)
    local top, each = LOGO_HEIGHT + LOGO_GAP, Style.Button.Menu.Height
    self.Right:SetPosition({ X = LEFT + Style.Button.Menu.Width + Style.Space.Large,
        Y = top + each * (place - 1) - (top + each * count) / 2 })
end

function MenuPieces:SetLogo(picture) self.Logo:SetBrushFromTexture(picture, false) end

function MenuPieces:FadeLogo(isSeen, seconds) self.LogoFade:To(isSeen and 1 or 0, seconds) end

-- They can't be clicked from the moment they start fading out.
function MenuPieces:FadeButtons(isSeen, seconds, done)
    if not self:Holder() then return end
    for _, part in ipairs(self.Parts) do
        part:SetVisibility(isSeen and Pieces.ONLY_INSIDE or Pieces.CLICK_THROUGH)
    end
    self.ButtonFade:To(isSeen and 1 or 0, seconds, done)
end

function MenuPieces:Close(seconds)
    if not self:Holder() then return end
    self.Language:Release()
    self:FadeLogo(false, seconds)
    self:FadeButtons(false, seconds, function() self:Remove() end)
end

function MenuPieces:Remove() self.Screen:Remove() end

return MenuPieces

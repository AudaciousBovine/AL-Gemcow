--[[
    Menu Pieces
    Draws our main menu: the logo, the column of big buttons, and the small ones along the bottom. It only draws. What's
    on it and what the buttons do comes from MainMenu.

    MenuPieces.New(player) puts an empty one on the screen. Then:
    - menu:Fill(big, small) makes the buttons again. Each is a look for OwnButton, and one without an OnClick is
      only something to read. Gives back the ones that can be clicked.
    - menu:SetLogo(picture) changes the logo.
    - menu:FadeLogo(isSeen, seconds) and menu:FadeButtons(isSeen, seconds) fade each part in or out. Both start hidden,
      and can't be clicked.
    - menu:Holder() is the window, or nil once it's gone.
]]

local Fade = require("Framework.Fade")
local OwnButton = require("Framework.OwnButton")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local MenuPieces = {}
MenuPieces.__index = MenuPieces

-- About where things are on the game's own menu, in steps of 4. These are the real sizes on the screen.
local LAYER = 2
local LEFT, FROM_BOTTOM = 272, 80
local LOGO_WIDTH, LOGO_HEIGHT, LOGO_INDENT, LOGO_GAP = 656, 220, 20, 28
local SMALL_GAP, SMALL_RIGHT = 80, 200

local function Edges(left, top, right) return { Left = left or 0, Top = top or 0, Right = right or 0, Bottom = 0 } end

local function AddColumn(menu, canvas, holder)
    local column = Pieces.Plain("VerticalBox", holder)
    menu.Logo = Pieces.Block(holder, Style.Colour.White)
    menu.Big = Pieces.Plain("VerticalBox", holder)
    local logoBox = Pieces.InBox(holder, menu.Logo, LOGO_WIDTH, LOGO_HEIGHT)
    column:AddChildToVerticalBox(logoBox):SetPadding(Edges(LOGO_INDENT))
    column:AddChildToVerticalBox(menu.Big):SetPadding(Edges(0, LOGO_GAP))
    local slot = canvas:AddChildToCanvas(column)
    slot:SetAnchors({ Minimum = { X = 0.0, Y = 0.5 }, Maximum = { X = 0.0, Y = 0.5 } })
    slot:SetAlignment({ X = 0.0, Y = 0.5 })
    slot:SetPosition({ X = LEFT, Y = 0.0 })
    slot:SetAutoSize(true)
    column:SetVisibility(Pieces.ONLY_INSIDE)
    menu.Big:SetVisibility(Pieces.CLICK_THROUGH) -- until it fades in
end

local function AddBottomRow(menu, canvas, holder)
    menu.Small = Pieces.Plain("HorizontalBox", holder)
    local slot = canvas:AddChildToCanvas(menu.Small)
    slot:SetAnchors({ Minimum = { X = 1.0, Y = 1.0 }, Maximum = { X = 1.0, Y = 1.0 } })
    slot:SetAlignment({ X = 1.0, Y = 1.0 })
    slot:SetPosition({ X = -SMALL_RIGHT, Y = -FROM_BOTTOM })
    slot:SetAutoSize(true)
    menu.Small:SetVisibility(Pieces.CLICK_THROUGH)
end

-- For some of the menu's pieces together. They start see-through.
local function MakeFade(menu, pieces)
    return Fade.New(function(opacity)
        if not menu:Holder() then return false end
        for _, piece in ipairs(pieces) do piece:SetRenderOpacity(opacity) end
    end, 0)
end

function MenuPieces.New(player)
    local menu = setmetatable({}, MenuPieces)
    local holder = Pieces.Make(Pieces.TEXT_CLASS, player) -- only used as something to hold the rest
    local canvas = Pieces.Plain("CanvasPanel", holder)
    AddColumn(menu, canvas, holder)
    AddBottomRow(menu, canvas, holder)
    canvas:SetVisibility(Pieces.ONLY_INSIDE)
    holder.WidgetTree.RootWidget = canvas
    holder:SetVisibility(Pieces.ONLY_INSIDE)
    holder:AddToViewport(LAYER)
    menu.Path = holder:GetFullName():match("^%S+%s+(.+)$")
    menu.LogoFade, menu.ButtonFade = MakeFade(menu, { menu.Logo }), MakeFade(menu, { menu.Big, menu.Small })
    return menu
end

-- Asked for by name each time, since a window that's gone can leave something else at its address.
function MenuPieces:Holder()
    local holder = StaticFindObject(self.Path)
    return Pieces.IsReal(holder) and holder:IsInViewport() and holder or nil
end

function MenuPieces:Fill(big, small)
    local holder, clickable = self:Holder(), {}
    if not holder then return clickable end
    self.Big:ClearChildren()
    self.Small:ClearChildren()
    local function Make(look)
        local button = OwnButton.Make(holder, look)
        if look.OnClick then clickable[#clickable + 1] = button end
        return button.Piece
    end
    for _, look in ipairs(big) do
        self.Big:AddChildToVerticalBox(Make(look)):SetHorizontalAlignment(Pieces.LEFT)
    end
    for i, look in ipairs(small) do Pieces.NextInLine(self.Small, Make(look), i > 1 and SMALL_GAP or 0) end
    return clickable
end

function MenuPieces:SetLogo(picture) self.Logo:SetBrushFromTexture(picture, false) end

function MenuPieces:FadeLogo(isSeen, seconds) self.LogoFade:To(isSeen and 1 or 0, seconds) end

-- They can't be clicked from the moment they start fading out.
function MenuPieces:FadeButtons(isSeen, seconds)
    if not self:Holder() then return end
    for _, list in ipairs({ self.Big, self.Small }) do
        list:SetVisibility(isSeen and Pieces.ONLY_INSIDE or Pieces.CLICK_THROUGH)
    end
    self.ButtonFade:To(isSeen and 1 or 0, seconds)
end

return MenuPieces

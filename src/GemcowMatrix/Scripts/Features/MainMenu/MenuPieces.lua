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
      too. menu:MoveRight(place) lines its top up with one of them, counted from the top.
    - menu:SetLogo(picture) changes the logo, and keeps the picture's own shape.
    - menu:FadeLogo(isSeen, seconds, done), menu:FadeBig(isSeen, seconds, done) and menu:FadeRest(isSeen, seconds, done)
      fade each part in or out, then run done if there is one. Big has whatever's beside the big buttons too. The rest
      is the small buttons and the language bar. They all start hidden, and can't be clicked.
    - menu:FadeButtons(isSeen, seconds, done) is for the big ones and the rest together.
    - menu:CascadeBig(seconds, gap, done) fades the big buttons in one at a time, from the top. Gap is how long each
      waits after the one above it. They can be clicked once they're all there. If something else fades them before
      that, it takes over, and done never runs.
    - menu:ShowAll() shows everything right away, whatever was still fading in.
    - menu:Close(seconds) fades it all out and takes it down. menu:Remove() takes it down right away.
    - menu.IsHiding is whether any of it was last told to fade out.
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

-- The real sizes on the screen, in steps of 4. Across is from the left. Up and down is from the middle, so what's above
-- that is less than 0. The logo's spot is its own middle, since each language's is a different shape.
local LAYER = 2
local LOGO_X, LOGO_Y, LOGO_WIDTH, LOGO_HEIGHT = 560, -280, 1000, 392
local LEFT, BUTTONS_TOP = 148, -104
local SMALL_GAP, FROM_BOTTOM = 8, 44 -- right above the game's version number, and lined up with it
local MIDDLE_LEFT, MIDDLE, TOP_LEFT = { X = 0.0, Y = 0.5 }, Place.CENTRE, { X = 0.0, Y = 0.0 }
local MIDDLE_RIGHT = { X = 1.0, Y = 0.5 } -- the part of a piece beside the buttons that's lined up
local BOTTOM_LEFT = { X = 0.0, Y = 1.0 }

local LONGEST_FRAME = 0.05 -- seconds, the same as in Fade

-- The logo stays put when there are more or fewer buttons.
local function AddLogo(menu, canvas, holder)
    menu.Logo = Pieces.Block(holder, Style.Colour.White)
    menu.LogoSpot = Place.From(canvas, menu.Logo, MIDDLE_LEFT, MIDDLE, LOGO_X, LOGO_Y, LOGO_WIDTH, LOGO_HEIGHT)
end

local function AddButtons(menu, canvas, holder, isCentred)
    menu.Big = Pieces.Plain("VerticalBox", holder)
    if isCentred then
        Place.From(canvas, menu.Big, MIDDLE, MIDDLE, 0, 0)
    else
        Place.From(canvas, menu.Big, MIDDLE_LEFT, TOP_LEFT, LEFT, BUTTONS_TOP)
    end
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
    local menu = setmetatable({ Window = look.Window, Column = {} }, MenuPieces)
    local screen, holder = OwnScreen.Make(player)
    local canvas = screen.Canvas
    menu.Screen, menu.Canvas = screen, canvas
    if not look.IsCentred then AddLogo(menu, canvas, holder) end
    AddButtons(menu, canvas, holder, look.IsCentred)
    AddCorner(menu, canvas, holder)
    menu.Language = LanguageBar.New(holder, canvas, { OnPicked = onLanguage, Window = look.Window })
    menu.Language.Piece:SetVisibility(Pieces.CLICK_THROUGH)
    holder:AddToViewport(look.Layer or LAYER)
    menu.LogoFade = MakeFade(menu, { menu.Logo })
    menu.Parts, menu.Rest = { menu.Big }, { menu.Small, menu.Language.Piece }
    menu.BigFade, menu.RestFade = MakeFade(menu, menu.Parts), MakeFade(menu, menu.Rest)
    return menu
end

function MenuPieces:Holder() return self.Screen:Holder() end

function MenuPieces:Fill(big, small)
    local holder, clickable = self:Holder(), {}
    if not holder then return clickable end
    self.Big:ClearChildren()
    self.Small:ClearChildren()
    self.Column = {}
    local function Make(look)
        local button = OwnButton.Make(holder, look)
        if look.IsOff then button:Enable(false) end
        if look.OnClick then clickable[#clickable + 1] = button end
        look.Button = button
        return button.Piece
    end
    for i, look in ipairs(big) do
        self.Column[i] = Make(look)
        self.Big:AddChildToVerticalBox(self.Column[i]):SetHorizontalAlignment(Pieces.LEFT)
    end
    if self.DrawCascade then self.DrawCascade() end -- so new ones don't pop in halfway
    for i, look in ipairs(small) do
        Place.Under(self.Small, Make(look), i > 1 and SMALL_GAP or 0)
    end
    self.Language:Refresh()
    clickable[#clickable + 1] = self.Language
    return clickable
end

-- Fades in along with the big buttons.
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

function MenuPieces:MoveRight(place)
    local size = Style.Button.Menu
    self.Right:SetPosition({ X = LEFT + size.Width + Style.Space.Large, Y = BUTTONS_TOP + size.Height * (place - 1) })
end

function MenuPieces:SetLogo(picture)
    self.Logo:SetBrushFromTexture(picture, false)
    pcall(function() -- the English one's shape is fine if this doesn't work
        local width, height = picture:Blueprint_GetSizeX(), picture:Blueprint_GetSizeY()
        if width > 0 then self.LogoSpot:SetSize({ X = LOGO_WIDTH, Y = LOGO_WIDTH * height / width }) end
    end)
end

function MenuPieces:FadeLogo(isSeen, seconds, done)
    self.IsHiding = not isSeen
    self.LogoFade:To(isSeen and 1 or 0, seconds, done)
end

-- They can't be clicked from the moment they start fading out.
local function FadeParts(menu, parts, fade, isSeen, seconds, done)
    if not menu:Holder() then return end
    menu.IsHiding = not isSeen
    for _, part in ipairs(parts) do part:SetVisibility(isSeen and Pieces.ONLY_INSIDE or Pieces.CLICK_THROUGH) end
    fade:To(isSeen and 1 or 0, seconds, done)
end

function MenuPieces:FadeBig(...)
    self.Cascading = nil
    FadeParts(self, self.Parts, self.BigFade, ...)
end

function MenuPieces:FadeRest(...) FadeParts(self, self.Rest, self.RestFade, ...) end

function MenuPieces:FadeButtons(isSeen, seconds, done)
    self:FadeRest(isSeen, seconds)
    self:FadeBig(isSeen, seconds, done)
end

-- Each button fades by itself here, with all of them together already showing. If something else takes over, this still
-- finishes, so none are left see-through.
function MenuPieces:CascadeBig(seconds, gap, done)
    if not self:Holder() then return end
    local passed, last, mine = 0, os.clock(), {}
    local isAllThere
    local function Draw()
        isAllThere = true
        for i, piece in ipairs(self.Column) do
            local part = math.max(0, math.min(1, (passed - gap * (i - 1)) / seconds))
            piece:SetRenderOpacity(part * part * (3 - 2 * part)) -- starts and stops gently, so they flow together
            isAllThere = isAllThere and part == 1
        end
    end
    local function Next()
        if not self:Holder() or self.DrawCascade ~= Draw then return end
        local now = os.clock()
        passed, last = passed + math.min(now - last, LONGEST_FRAME), now
        local worked, problem = pcall(Draw)
        if worked and not isAllThere then return ExecuteInGameThreadAfterFrames(1, Next) end
        if not worked then print("[GemcowMatrix] The cascade didn't work: " .. tostring(problem) .. "\n") end
        self.DrawCascade = nil
        if self.Cascading ~= mine then return end
        self:FadeBig(true, 0) -- so they can be clicked
        if done then done() end
    end
    Draw()
    self.BigFade:To(1, 0)
    self.Cascading, self.DrawCascade = mine, Draw
    ExecuteInGameThreadAfterFrames(1, Next)
end

function MenuPieces:ShowAll()
    self.DrawCascade = nil -- stops the cascade
    for _, piece in ipairs(self.Column) do piece:SetRenderOpacity(1.0) end
    self:FadeLogo(true, 0)
    self:FadeButtons(true, 0)
end

function MenuPieces:Close(seconds)
    if not self:Holder() then return end
    self.Language:Release()
    self:FadeLogo(false, seconds)
    self:FadeButtons(false, seconds, function() self:Remove() end)
end

function MenuPieces:Remove() self.Screen:Remove() end

return MenuPieces

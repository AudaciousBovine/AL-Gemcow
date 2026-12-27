--[[
    Menu Pieces
    Draws our main menu: the logo, the column of big buttons, and the small ones along the bottom. It only draws. What's
    on it and what the buttons do comes from MainMenu.

    MenuPieces.New(player) puts an empty one on the screen. Then:
    - menu:Fill(big, small) makes the buttons again. Each is a look for OwnButton, and one without an OnClick is
      only something to read. Gives back the ones that can be clicked.
    - menu:SetLogo(picture) changes the logo, and menu:Wipe(from, to, seconds) wipes it in or out.
    - menu:Holder() is the window, or nil once it's gone.
]]

local OwnButton = require("Framework.OwnButton")
local Pieces = require("Framework.Pieces")

local MenuPieces = {}
MenuPieces.__index = MenuPieces

-- The sizes and places on the game's own menu.
local LAYER = 2
local SCALE = 0.77
local LEFT, FROM_BOTTOM = 274.3, 80.8
local LOGO_WIDTH, LOGO_HEIGHT, LOGO_INDENT, LOGO_GAP = 851.9, 285.7, 26, 36.8
local SMALL_GAP, SMALL_RIGHT = 80, 200
local WIPE, HOW_FAR = "/Game/AGCMC/UIMisc/TextStyles/M_RetainerFade_Inst", "Progress"
local WHITE = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 }

local function Edges(left, top, right) return { Left = left or 0, Top = top or 0, Right = right or 0, Bottom = 0 } end

local function AddColumn(menu, canvas, holder)
    local column = Pieces.Plain("VerticalBox", holder)
    menu.Logo = Pieces.Block(holder, WHITE)
    menu.Wiper = Pieces.Plain("RetainerBox", holder)
    menu.Wiper:SetEffectMaterial(Pieces.Load(WIPE))
    menu.Wiper:SetContent(Pieces.InBox(holder, menu.Logo, LOGO_WIDTH, LOGO_HEIGHT))
    menu.Big = Pieces.Plain("VerticalBox", holder)
    column:AddChildToVerticalBox(menu.Wiper):SetPadding(Edges(LOGO_INDENT))
    column:AddChildToVerticalBox(menu.Big):SetPadding(Edges(0, LOGO_GAP))
    column:SetRenderTransformPivot({ X = 0.0, Y = 0.5 })
    column:SetRenderScale({ X = SCALE, Y = SCALE })
    local slot = canvas:AddChildToCanvas(column)
    slot:SetAnchors({ Minimum = { X = 0.0, Y = 0.5 }, Maximum = { X = 0.0, Y = 0.5 } })
    slot:SetAlignment({ X = 0.0, Y = 0.5 })
    slot:SetPosition({ X = LEFT, Y = 0.0 })
    slot:SetAutoSize(true)
    column:SetVisibility(Pieces.ONLY_INSIDE)
    menu.Big:SetVisibility(Pieces.ONLY_INSIDE)
end

local function AddBottomRow(menu, canvas, holder)
    menu.Small = Pieces.Plain("HorizontalBox", holder)
    local slot = canvas:AddChildToCanvas(menu.Small)
    slot:SetAnchors({ Minimum = { X = 1.0, Y = 1.0 }, Maximum = { X = 1.0, Y = 1.0 } })
    slot:SetAlignment({ X = 1.0, Y = 1.0 })
    slot:SetPosition({ X = -SMALL_RIGHT, Y = -FROM_BOTTOM })
    slot:SetAutoSize(true)
    menu.Small:SetVisibility(Pieces.ONLY_INSIDE)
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

-- Only runs while it's wiping. A new wipe takes over from one that isn't done.
function MenuPieces:Wipe(from, to, seconds)
    local start, mine = os.clock(), {}
    self.Wiping = mine
    local function Next()
        if self.Wiping ~= mine or not self:Holder() then return end
        local done = math.min(1, (os.clock() - start) / seconds)
        self.Wiper:GetEffectMaterial():SetScalarParameterValue(FName(HOW_FAR), from + (to - from) * done)
        if done < 1 then ExecuteInGameThreadAfterFrames(1, function() pcall(Next) end) end
    end
    Next()
end

return MenuPieces

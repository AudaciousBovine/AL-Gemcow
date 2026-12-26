--[[
    Top Bar
    A bar in the ore box, in the same place as the game's own at the top. It can have a few rows, such as the usual
    buttons and what's selected, and shows the most important one. The game's bar is see-through while ours is there,
    and comes back when ours has nothing left to show. It's never removed, so its buttons can still be pressed for you.

    - TopBar.Put(screen, name, rank, make) adds a row, or makes it again. Screen is the ore box's WBP_Storage. The row
      with the highest rank shows. Make(bar) gives back what's on the row. Bar is the owner for its pieces.
    - TopBar.Take(name) takes that row off.
    - TopBar.Has(screen, name) is whether that row is there.
    - TopBar.GameRow(screen) is the game's own row of buttons.
]]

local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local TopBar = {}

local IsReal = Pieces.IsReal
local DOWN = 19 -- from the top of the screen, the same as the game's bar
local EDGES = { Left = 8, Top = 8, Right = 8, Bottom = 8 }
TopBar.HEIGHT = 50 -- the same as the game's buttons
TopBar.TEXT_COLOUR = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 } -- the same as the game's text

local shown -- our bar, the screen it's on, the game's row, and our own rows. Each has its name, to know it's still it

local function Remember(object) return { Object = object, Name = object:GetFullName() } end
local function IsStill(known) return IsReal(known.Object) and known.Object:GetFullName() == known.Name end

-- Found from one of its buttons, since the row itself doesn't have a name to ask for.
function TopBar.GameRow(screen)
    local whole, row = screen.VerticalBox_AutoArrange:GetAddress(), screen.Button_QuickDiscard_0
    while true do
        local above = row:GetParent()
        if not IsReal(above) then error("the game's bar has moved", 0) end
        if above:GetAddress() == whole then return row end
        row = above
    end
end

-- See-through and not clickable, but still in its place, since the windows under it go by where it is.
local function HideGameRow(screen)
    local row = TopBar.GameRow(screen)
    local known = Remember(row)
    known.Was = row:GetVisibility()
    row:SetVisibility(Pieces.CLICK_THROUGH)
    row:SetRenderOpacity(0.0)
    return known
end

local function Remove()
    if not shown then return end
    if IsStill(shown.Bar) then shown.Bar.Object:RemoveFromParent() end
    if IsStill(shown.GameRow) then
        shown.GameRow.Object:SetVisibility(shown.GameRow.Was)
        shown.GameRow.Object:SetRenderOpacity(1.0)
    end
    shown = nil
end

local function IsOn(screen)
    return shown ~= nil and shown.Screen == screen:GetFullName() and IsStill(shown.Bar)
end

local function Build(screen)
    Remove()
    local bar = Pieces.Window(State.Player())
    local layers = Pieces.Plain("Overlay", bar)
    bar.NamedSlot:SetContent(layers)
    bar:SetVisibility(Pieces.ONLY_INSIDE)

    local slot = screen.CanvasPanel_Main:AddChildToCanvas(bar)
    slot:SetAnchors({ Minimum = { X = 0.5, Y = 0.0 }, Maximum = { X = 0.5, Y = 0.0 } })
    slot:SetAlignment({ X = 0.5, Y = 0.0 })
    slot:SetPosition({ X = 0, Y = DOWN })
    slot:SetAutoSize(true)
    shown = { Bar = Remember(bar), Layers = layers, Screen = screen:GetFullName(), Rows = {} }
    shown.GameRow = HideGameRow(screen)
end

local function ShowHighest()
    local best
    for _, row in pairs(shown.Rows) do
        if not best or row.Rank > best.Rank then best = row end
    end
    if not best then return Remove() end
    for _, row in pairs(shown.Rows) do
        row.Content:SetVisibility(row == best and Pieces.ONLY_INSIDE or Pieces.HIDDEN)
    end
end

function TopBar.Has(screen, name) return IsOn(screen) and shown.Rows[name] ~= nil end

function TopBar.Put(screen, name, rank, make)
    if not IsOn(screen) then Build(screen) end
    local bar = shown.Bar.Object
    local worked, content = pcall(make, bar)
    if not worked then
        ShowHighest() -- so the game's bar comes back if this was the only row
        error(content, 0)
    end
    local old = shown.Rows[name]
    if old then old.Content:RemoveFromParent() end
    local box = Pieces.InBox(bar, content, nil, TopBar.HEIGHT)
    Pieces.Layer(shown.Layers, box, Pieces.MIDDLE, Pieces.MIDDLE, EDGES)
    shown.Rows[name] = { Content = box, Rank = rank }
    ShowHighest()
end

function TopBar.Take(name)
    if not shown then return end
    if not IsStill(shown.Bar) then shown = nil return end -- the ore box closed, and everything on it is gone
    local row = shown.Rows[name]
    if not row then return end
    row.Content:RemoveFromParent()
    shown.Rows[name] = nil
    ShowHighest()
end

return TopBar

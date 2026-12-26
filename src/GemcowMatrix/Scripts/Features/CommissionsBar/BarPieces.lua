--[[
    BarPieces
    What's on the commissions bar: the header, the row of orders to pick from, a row for each commission with its card
    under it, and the small button the bar shrinks to. It only makes them. CommissionsBar decides when, and what's open.
    A key shrinks the bar too, and brings it back.

    BarPieces.Start(bar) gets the table that CommissionsBar shares with its parts.
]]

local Actions = require("Framework.Actions")
local Card = require("Features.CommissionsBar.Card")
local CommissionOrder = require("Features.CommissionsBar.CommissionOrder")
local Commissions = require("Features.CommissionsBar.Commissions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local Found = require("Framework.Found")
local Pieces = require("Framework.Pieces")
local ReserveButtons = require("Features.CommissionsBar.ReserveButtons")
local Scrolls = require("Features.CommissionsBar.Scrolls")
local Stones = require("Features.CommissionsBar.Stones")
local Text = require("Framework.Localization").Text
local Ticks = require("Features.CommissionsBar.Ticks")

local BarPieces = {}

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local ARROW_ICON = TEXTURES .. "T_TriArrow" -- points up; turned over while the list is closed
local SORT_ICON = TEXTURES .. "T_Icon_Direction_" -- and Up or Down, like the ore box's own Auto-Sort
local TIME_ICON = TEXTURES .. "T_Icon_SandTime"
local ROW_PICTURE = TEXTURES .. "T_GFWindow_CenterGradient"

local WIDTH = 460 -- so the title fits between the buttons, even at 10/10
local HEADER_HEIGHT, ROW_HEIGHT = 56, 36
local TITLE_LIFT = 6 -- the letters sit low in their line, so this evens out the space above and below
local BUTTON_SIZE, TYPE_SIZE, TIME_SIZE, TICK_SIZE = 40, 24, 20, 22
local SORT_SIZE = 30 -- the arrow beside the sort button
local TOGGLE_SIZES = { Small = 50, Medium = 60, Large = 70 } -- like the game's trash can, X and leave buttons
local MINUS_WIDTH, MINUS_HEIGHT = 16, 3

local WHITE = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 }
local CREAM = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 } -- the same as the text
local DIM = { R = 1.0, G = 1.0, B = 1.0, A = 0.35 } -- nothing reserved for this one yet

local ROW_OPACITY = 0.7 -- what the game uses for its own rows
local DARK = { R = 0.0, G = 0.0, B = 0.0, A = 0.75 }

-- Everywhere the bar can be, by State's names.
local WHERE = {
    "Ore Box", "Workbench", "Faceting Table", "Jewelry Station", "Gem Case", "Faceting Options", "Choose Facet Cut",
}

BarPieces.WIDTH = WIDTH

local bar

local function OnKey()
    if not Pieces.IsReal(bar.Window) then return end
    bar.IsSmall = not bar.IsSmall
    bar.Rebuild()
end

function BarPieces.Start(shared)
    bar = shared
    local context = { Active = bar.Settings, Log = bar.Log }
    Actions.Add({
        What = "Shrinking the Commissions Bar", Row = "CommissionsBar", Setting = "ToggleKey", Default = "J",
        In = WHERE, Context = context, Run = OnKey,
    })
    ExtraKeyRows.Add({
        Name = "CommissionsBar", Words = "Mod.Commissions", Info = "Mod.ToggleKey.Info",
        Setting = "Features.CommissionsBar.ToggleKey", Context = context,
    })
end

-- With no icon it's a see-through button, for making a whole row clickable.
local function MakeButton(controller, icon, click)
    local button = Pieces.Button(controller, nil, icon)
    button.EnableFrame = icon ~= nil
    if click then bar.Clicks[button:GetAddress()] = click end
    return button
end

local function AddHeader(column, controller, held)
    local window = bar.Window
    local header = Pieces.Plain("Overlay", window)
    local arrow = MakeButton(controller, ARROW_ICON, function()
        if bar.OpenId and bar.ListOpen then bar.OpenId = nil else bar.ListOpen = not bar.ListOpen end
        CommissionOrder.HideChoices()
        bar.Refresh()
    end)
    bar.Kept.Arrow = arrow
    arrow.Icon:SetRenderTransformAngle(bar.ListOpen and 0 or 180)
    bar.DragButton = MakeButton(controller, nil) -- see-through, behind everything else on the header

    local minus = Pieces.Plain("Overlay", window)
    local minusButton = MakeButton(controller, nil, bar.Changed(function() bar.IsSmall = true end))
    minusButton.EnableFrame = true
    Pieces.Layer(minus, minusButton, Pieces.FILL, Pieces.FILL)
    local dash = Pieces.InBox(window, Pieces.Block(window, CREAM), MINUS_WIDTH, MINUS_HEIGHT)
    Pieces.Layer(minus, dash, Pieces.MIDDLE, Pieces.MIDDLE)

    local buttons = Pieces.Plain("HorizontalBox", window)
    Pieces.NextInLine(buttons, Pieces.InBox(window, arrow, BUTTON_SIZE, BUTTON_SIZE), 0)
    Pieces.NextInLine(buttons, Pieces.InBox(window, minus, BUTTON_SIZE, BUTTON_SIZE), 6)

    local title = Pieces.Text(controller, Text("Commissions.Title", { held = held, max = Commissions.MostHeld() }), "L")
    Pieces.Layer(header, bar.DragButton, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(header, title, Pieces.MIDDLE, Pieces.MIDDLE, { Bottom = TITLE_LIFT })
    Pieces.Layer(header, buttons, Pieces.RIGHT, Pieces.MIDDLE, { Right = 10 })
    if bar.ListOpen then
        bar.Kept.SortButton = MakeButton(controller, TEXTURES .. CommissionOrder.Icon(),
            bar.Changed(CommissionOrder.ToggleChoices))
        bar.Kept.SortButton.TooltipTextGCMC = FText(CommissionOrder.Tooltip())
        local way = Pieces.Picture(window, SORT_ICON .. (CommissionOrder.IsDescending() and "Down" or "Up"), CREAM)
        local pair = Pieces.Plain("HorizontalBox", window)
        Pieces.NextInLine(pair, Pieces.InBox(window, bar.Kept.SortButton, BUTTON_SIZE, BUTTON_SIZE), 0)
        Pieces.NextInLine(pair, Pieces.InBox(window, way, SORT_SIZE, SORT_SIZE), 6)
        Pieces.Layer(header, pair, Pieces.LEFT, Pieces.MIDDLE, { Left = 10 })
        bar.Kept.Sorting = pair
    end
    column:AddChildToVerticalBox(Pieces.InBox(window, header, nil, HEADER_HEIGHT))
    if not (bar.ListOpen and CommissionOrder.IsChoosing()) then return end

    -- The orders to pick from, in a row under the header. The rest are faded, like the game's Auto-Sort.
    local row = Pieces.Plain("HorizontalBox", window)
    for i, choice in ipairs(CommissionOrder.Choices()) do
        local button = MakeButton(controller, TEXTURES .. choice.Icon, bar.Changed(choice.Pick))
        button.TooltipTextGCMC = FText(choice.Tooltip)
        if not choice.Picked then button:SetRenderOpacity(0.5) end
        Pieces.NextInLine(row, Pieces.InBox(window, button, BUTTON_SIZE, BUTTON_SIZE), i > 1 and 6 or 0)
    end
    bar.Kept.Choices = row
    local slot = column:AddChildToVerticalBox(row)
    slot:SetHorizontalAlignment(Pieces.LEFT)
    slot:SetPadding({ Left = 10, Top = 0, Right = 0, Bottom = 8 })
end

-- What the bar shrinks to. The game's text piece is only used as something to hold it.
function BarPieces.MakeSmall(controller)
    bar.SmallSize = TOGGLE_SIZES[bar.Settings().ToggleSize] or TOGGLE_SIZES.Large
    local window = Pieces.Make(Pieces.TEXT_CLASS, controller)
    bar.Window = window
    bar.DragButton = MakeButton(controller, Scrolls.PICTURE, function()
        if bar.WasDragged then return end
        bar.IsSmall = false
        bar.Rebuild()
    end)
    local pieces = Pieces.Plain("Overlay", window)
    Pieces.Layer(pieces, Pieces.Block(window, DARK), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(pieces, bar.DragButton, Pieces.FILL, Pieces.FILL)
    window.WidgetTree.RootWidget = Pieces.InBox(window, pieces, bar.SmallSize, bar.SmallSize)
    window:SetVisibility(Pieces.ONLY_INSIDE)
end

-- The picture for what type it is, which is coloured in while something's reserved for it.
local function TypeColour(id) return ReserveButtons.IsReserved(id) and Scrolls.GOLD or DIM end

local function AddRow(list, controller, commission, preview)
    local window = bar.Window
    local name, typeIcon, colour = Commissions.Describe(controller, commission.Quest)

    local text = Pieces.Plain("/Script/GCMC.MarqueeScrollBox", window) -- long names scroll sideways, like the game's
    text.ScrollSpeed, text.StartWaitTime, text.EndWaitTime = 25.0, 1.2, 1.2
    text.bEnableEdgeFade = false
    text:SetVisibility(Pieces.CLICK_THROUGH)
    text:SetContent(Pieces.Text(controller, name))

    local line = Pieces.Plain("HorizontalBox", window)
    line:SetVisibility(Pieces.CLICK_THROUGH)
    local typePicture = Pieces.Picture(window, typeIcon, TypeColour(commission.Id))
    Pieces.NextInLine(line, Pieces.InBox(window, typePicture, TYPE_SIZE, TYPE_SIZE), 0)
    local time = Pieces.Picture(window, TIME_ICON, Commissions.TimeColour(commission.Quest))
    Pieces.NextInLine(line, Pieces.InBox(window, time, TIME_SIZE, TIME_SIZE), 8)
    Pieces.NextInLine(line, text, 10):SetSize({ Value = 1.0, SizeRule = 1 }) -- the rest of the row
    local forOre = bar.Place == Stones.ORE_BOX and commission.Quest.CustomerRequest.RequestType == Commissions.ORE
    if forOre or Ticks.GemFits(controller, commission.Quest, preview) then
        local tick = Pieces.InBox(window, Pieces.Picture(window, Ticks.PICTURE, WHITE), TICK_SIZE, TICK_SIZE)
        Pieces.NextInLine(line, tick, 8)
        if forOre then
            tick:SetVisibility(Pieces.HIDDEN)
            Ticks.AddOnRow(commission.Id, tick)
        end
    end

    local row = Pieces.Plain("Overlay", window)
    local background = Pieces.Picture(window, ROW_PICTURE, colour)
    background:SetRenderOpacity(ROW_OPACITY)
    Pieces.Layer(row, background, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(row, MakeButton(controller, nil, function()
        bar.OpenId = bar.OpenId ~= commission.Id and commission.Id or nil
        bar.Refresh()
    end), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(row, line, Pieces.FILL, Pieces.FILL, { Left = 14, Right = 14 })

    list:AddChild(Pieces.InBox(window, row, nil, ROW_HEIGHT))
    local space = Pieces.Plain("VerticalBox", window) -- for its card, the first time it's opened
    list:AddChild(space)
    bar.Kept.Spaces[commission.Id] = { Space = space, Commission = commission, TypePicture = typePicture }
end

-- Everything the list was made from. If any of it changes, the list has to be made again.
function BarPieces.ListKey(commissions)
    local parts = { Found.First("BP_TimeSubsystem_C"):GetCurrentTotalDays() }
    for _, commission in ipairs(commissions) do
        table.insert(parts, commission.Id)
        table.insert(parts, tostring(ReserveButtons.IsReserved(commission.Id)))
    end
    return table.concat(parts, " ")
end

-- Shows the open commission's card and hides the others. Each one is only made the first time.
function BarPieces.ShowCard(controller, preview)
    for id, row in pairs(bar.Kept.Spaces) do
        if id == bar.OpenId and not row.IsMade then
            local inside = Pieces.Plain("VerticalBox", bar.Window)
            Card.Add(bar.Window, inside, controller, row.Commission, preview, WIDTH, bar.Place == Stones.ORE_BOX)
            row.Space:AddChild(inside)
            row.IsMade = true
        end
        row.Space:SetVisibility(id == bar.OpenId and Pieces.ONLY_INSIDE or Pieces.HIDDEN)
    end
end

-- Only changes what shows that something's reserved, so nothing else on the bar flickers.
function BarPieces.ShowReserved()
    for id, row in pairs(bar.Kept.Spaces) do row.TypePicture:SetColorAndOpacity(TypeColour(id)) end
    bar.Kept.Key = BarPieces.ListKey((Commissions.All()))
end

-- The bar itself, with everything on it.
function BarPieces.Fill(controller, screenHeight, preview)
    local window = Pieces.Make(Pieces.WINDOW_CLASS, controller)
    bar.Window = window
    local column = Pieces.Plain("VerticalBox", window)
    local commissions, held = Commissions.All()
    bar.LastPreview = preview and preview.Name
    AddHeader(column, controller, held)

    if bar.ListOpen then
        local list = Pieces.Plain("ScrollBox", window) -- only scrolls if it doesn't fit on the screen
        bar.Kept.Key, bar.Kept.Spaces = BarPieces.ListKey(commissions), {}
        CommissionOrder.Sort(commissions, function(quest) return Commissions.MineralWanted(controller, quest) end)
        for _, commission in ipairs(commissions) do AddRow(list, controller, commission, preview) end
        BarPieces.ShowCard(controller, preview)
        local box = Pieces.InBox(window, list)
        box:SetMaxDesiredHeight(screenHeight - HEADER_HEIGHT - 40)
        column:AddChildToVerticalBox(box)
        bar.Kept.List = box
    end

    if bar.Place == Stones.ORE_BOX then Ticks.ShowForOre(preview and preview.Ore) end

    window.NamedSlot:SetContent(Pieces.InBox(window, column, WIDTH))
end

return BarPieces

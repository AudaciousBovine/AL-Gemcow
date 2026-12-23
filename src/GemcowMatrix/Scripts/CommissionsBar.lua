--[[
    Commissions Bar
    A bar that lists every commission you've accepted, for the ore box, faceting table,
    workstation and jewellery bench. The number is how many you're holding out of the most you
    can hold. Story commissions are listed too, but not counted.

    The arrow opens the list. Clicking a commission opens it under its name, using the game's own
    commission card. The arrow then closes the open commission first, and the list after that.

    With a stone ready to cut, or a gem picked in the Gem Case, an open gem commission gets the
    same ticks and crosses as the game's Compare Commissions. A closed one gets a tick if
    everything fits.

    In the Gem Case, a gem that fits the open commission can be reserved for it, which colours in
    that commission's picture and puts a scroll on the gem in the list: gold for the open
    commission, silver for another. It's only a marker: the gem can still be sold or used.

    Hold the hand to drag the bar. Each station remembers its own spot, and so do the cutting
    options, Choose Facet Cut and the Gem Case. What's open, what's reserved and where the bar
    goes are saved in commissions_bar.lua, one folder up. Delete that file to start fresh.
]]

local CommissionsBar = {}

local WINDOW_CLASS = "/Game/AGCMC/UIMisc/WBPs/WBP_GCMCWindow.WBP_GCMCWindow_C"
local BUTTON_CLASS = "/Game/AGCMC/UIMisc/WBPs/WBP_GCMCButton.WBP_GCMCButton_C"
local TEXT_CLASS = "/Game/AGCMC/UIMisc/TextStyles/WBP_GCMCText.WBP_GCMCText_C"
local CARD_CLASS = "/Game/AGCMC/Narrative/Request/WBP_QuestDetail.WBP_QuestDetail_C"
local GAME_ROW_CLASS = "/Game/AGCMC/Quest/WBP_QuestUnit.WBP_QuestUnit_C" -- a row in the game's own list
local CUTTING_OPTIONS_CLASS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local ITEM_PAGE_CLASS = "/Game/AGCMC/CharacterAndItem/Pages/WBP_CharacterPage_Inventory.WBP_CharacterPage_Inventory_C"
local GAME_LIBRARY = "/Game/AGCMC/Misc/FunctionLibraryGCMC.Default__FunctionLibraryGCMC_C"
local MINERAL_TABLE = "/Game/AGCMC/OreAndGem/DT_MineralMaterial"
local MENU_CLASS = "/Game/AGCMC/CharacterAndItem/WBP_CharacterWindow.WBP_CharacterWindow_C"

-- The full names have a number in them that updates can change.
local PRESS_FUNCTION = "OnButtonPressedEvent"
local CLICK_FUNCTION = "OnButtonClickedEvent"

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local DRAG_ICON = TEXTURES .. "T_Icon_Hand"
local ARROW_ICON = TEXTURES .. "T_TriArrow" -- points up; turned over while the list is closed
local TIME_ICON = TEXTURES .. "T_Icon_SandTime"
local RESERVED_ICON = TEXTURES .. "T_Icon_Quest" -- the scroll the game uses for commissions
local TICK = TEXTURES .. "T_Mark_Tick"
local ROW_PICTURE = TEXTURES .. "T_GFWindow_CenterGradient"
local LINE_PICTURE = TEXTURES .. "T_GFWindow_Line"
local TITLE_STYLE = "/Game/AGCMC/UIMisc/TextStyles/TS_Text_L"

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\][^/\\]+$") or "Mods/GemcowMatrix"
local SAVE_FILE = modFolder .. "/commissions_bar.lua"

local TITLE = "Commissions"
local RESERVE, UNRESERVE = "Reserve", "Unreserve"
local TRIMMED_WORD = " Commission" -- this is the commissions bar, so the names don't need it

local SHORTER = { ["Faceted Gems"] = "Gem" }

-- The game's numbers for the conditions that say which mineral a commission wants.
local MINERAL_CONDITIONS = {
    [1] = true,  -- this mineral, for ore
    [10] = true, -- this mineral, for gems
    [17] = true, -- this mineral, for the main stone in jewellery
    [20] = true, -- any of these minerals
    [27] = true, -- this type of mineral, like Crystal
}

-- The game's own names in an item. The long endings belong to the game and could change with an update.
local ITEM_ID = "GUID_44_CF0465C64EEA089B43C7A499DA43F817"
local ITEM_LIST = "ItemDatas_3_28F8F1D544E3D5116DBFFAA42FE6A953"
local ITEM_DETAILS = "Details_16_08FF735E42DE547762A391ADC75E158A"

-- The places the bar shows.
local STATIONS = {
    BP_OreStorage_C = true,
    BP_FacetingTable_C = true,
    BP_Workbench_C = true,
    BP_AdornmentWorkbench_C = true,
}

-- The menus where the bar stays readable, by the game's own number for each. Other menus blur it.
local GEM_CASE, CHOOSE_CUT = 7, 8

local CARD_VIEW = 4 -- the game's number for how the card looks on the Deeds page
local FACETED_GEMS = 3 -- the game's number for this kind of item
local GEM = 1 -- the game's number for commissions that want a cut gem
local DAILY = 1 -- the game's number for a normal commission; story ones have another

local WIDTH = 400
local HEADER_HEIGHT, ROW_HEIGHT = 42, 36
local TITLE_LIFT = 6 -- the letters sit low in their line, so this evens out the space above and below
local BUTTON_SIZE, TYPE_SIZE, TIME_SIZE, TICK_SIZE = 28, 24, 20, 22
local SUBTITLE_LINE = 90
local EDGE_GAP = 20 -- from the side of the screen, until it's dragged
local MOST_CARD_HEIGHT = 700
local MARK_SIZE, MARK_OVERHANG = 20, 4 -- the scroll on a reserved gem, and how far it hangs over the corner
local ICON_PIECES = 2 -- what the game puts on an item's icon: the icon, and the equipped mark

local WHITE = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 }
local YELLOW = { R = 1.0, G = 0.6, B = 0.05, A = 1.0 }
local RED = { R = 1.0, G = 0.05, B = 0.15, A = 1.0 }
local GREEN = { R = 0.036, G = 0.26, B = 0.108, A = 1.0 } -- the game's green, if a row doesn't have a colour
local GOLD = { R = 1.0, G = 0.62, B = 0.2, A = 1.0 } -- something is reserved for this one
local SILVER = { R = 0.7, G = 0.75, B = 0.8, A = 1.0 } -- reserved for one that isn't open
local DIM = { R = 1.0, G = 1.0, B = 1.0, A = 0.35 } -- nothing reserved for this one yet

-- The game's windows are a little see-through. These keep ours the same, since things stack up.
local ROW_OPACITY = 0.7 -- what the game uses for its own rows
local CLIENT_GREEN = { R = GREEN.R, G = GREEN.G, B = GREEN.B, A = ROW_OPACITY }
local HALF = { R = 1.0, G = 1.0, B = 1.0, A = 0.5 } -- what the game uses for its divider lines
local CLEAR = { R = 0.0, G = 0.0, B = 0.0, A = 0.0 }

-- The game's numbers for these.
local FILL, LEFT, MIDDLE, RIGHT, TOP, BOTTOM = 0, 1, 2, 3, 1, 3
local HIDDEN, CLICK_THROUGH = 1, 3 -- hidden things don't take up any space

-- Sitting down and clicking are both still happening when we hear about them, so let them finish.
local FRAMES_TO_WAIT = 2

local FADE_IN, FADE_OUT = 0.2, 0.15 -- in seconds, the same as the game's own menus

local listOpen = false
local openId -- the commission that's open, or nil
local reserved = {} -- which gem is kept for each commission
local spots = {} -- where the bar was left, for each place

local bar -- our window on screen, or nil
local barPlace -- which place it was made for
local handButton
local clicks = {} -- what each of our buttons does
local grab -- while dragging: where on the bar the mouse is holding it
local barLayer = 0 -- higher layers are drawn on top; the game keeps most screens on 0
local openScreen -- the cutting options, Choose Facet Cut or Gem Case while it's open, or nil
local gemRows = {} -- the rows in the Gem Case's list
local reserveButton -- ours, under the gem's info in the Gem Case
local gemCase -- the Gem Case's window while it's open, or nil
local lastPreview -- the stone and cut the ticks were last made for
local hooked = {}

local function IsReal(object)
    return object ~= nil and object:IsValid()
end

-- The game may not have loaded this yet, so load it if it's missing.
local function Load(path)
    local fullPath = path .. "." .. path:match("[^/]+$")
    local object = StaticFindObject(fullPath)
    if not IsReal(object) then
        LoadAsset(path)
        object = StaticFindObject(fullPath)
    end
    if not IsReal(object) then error(path .. " wasn't found") end
    return object
end

-- Making pieces ----------------------------------------------------------------

-- Makes another of one of the game's own pieces.
local function Make(classPath, controller)
    local class = StaticFindObject(classPath)
    if not IsReal(class) then
        LoadAsset(classPath:match("^[^.]+"))
        class = StaticFindObject(classPath)
    end
    if not IsReal(class) then error(classPath .. " wasn't found") end
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local piece = library:Create(controller, class, controller)
    if not IsReal(piece) then error("the game didn't make a new " .. classPath) end
    return piece
end

-- Makes one of the engine's plain pieces, such as a box to put things in.
-- It belongs to the bar unless another owner is given.
local function MakePlain(classPath, owner)
    local piece = StaticConstructObject(StaticFindObject(classPath), (owner or bar).WidgetTree)
    if not IsReal(piece) then error("the engine didn't make a " .. classPath) end
    return piece
end

local function InBox(content, width, height)
    local box = MakePlain("/Script/UMG.SizeBox")
    if width then box:SetWidthOverride(width) end
    if height then box:SetHeightOverride(height) end
    box:SetContent(content)
    return box
end

local function MakePicture(texture, colour, owner)
    local picture = MakePlain("/Script/UMG.Image", owner)
    picture:SetBrushFromTexture(texture, false)
    picture:SetColorAndOpacity(colour)
    picture:SetVisibility(CLICK_THROUGH)
    return picture
end

local function MakeText(controller, words, style)
    local text = Make(TEXT_CLASS, controller)
    if style then text.TextStyle = Load(style) end
    text.Text = FText(words)
    text:SetVisibility(CLICK_THROUGH)
    return text
end

-- With no icon it's a see-through button, for making a whole row clickable.
local function MakeButton(controller, icon, click)
    local button = Make(BUTTON_CLASS, controller)
    button.Text = FText("")
    button.TextWithButton = false
    button.EnableIcon = icon ~= nil
    button.EnableFrame = icon ~= nil
    if icon then button.Texture = Load(icon) end
    if click then clicks[button:GetAddress()] = click end
    return button
end

local function Layer(overlay, content, across, down, edge, below)
    local slot = overlay:AddChildToOverlay(content)
    slot:SetHorizontalAlignment(across)
    slot:SetVerticalAlignment(down)
    slot:SetPadding({ Left = edge or 0, Top = 0, Right = edge or 0, Bottom = below or 0 })
end

local function NextInLine(line, content, gap)
    local slot = line:AddChildToHorizontalBox(content)
    slot:SetVerticalAlignment(MIDDLE)
    slot:SetPadding({ Left = gap, Top = 0, Right = 0, Bottom = 0 })
    return slot
end

-- Commissions ------------------------------------------------------------------

-- Every commission has its own ID. Story quests don't, so they're left out.
local function IdOf(quest)
    local id = quest.CustomerRequest.RequestGUID
    if id.A == 0 and id.B == 0 and id.C == 0 and id.D == 0 then return nil end
    return id.A .. "," .. id.B .. "," .. id.C .. "," .. id.D
end

local function GetCommissions()
    local list, held = {}, 0
    FindFirstOf("BP_QuestSubsystem_C").Quests:ForEach(function(_, entry)
        local quest = entry:get()
        local id = IdOf(quest)
        if not id then return end
        table.insert(list, { Id = id, Quest = quest })
        if quest.CustomerRequest.Origin == DAILY then held = held + 1 end
    end)
    return list, held
end

local function MostHeld()
    return math.floor(FindFirstOf("BP_CharacterSubsystem_C"):GetCurrentAttributeValue(FName("MaxRequest")) + 0.5)
end

local function TimeColour(quest)
    local request = quest.CustomerRequest
    if request.DeadlineDay < 0 then return WHITE end
    local daysLeft = request.DeadlineDay - FindFirstOf("BP_TimeSubsystem_C"):GetCurrentTotalDays()
    return daysLeft <= 0 and RED or daysLeft == 1 and YELLOW or WHITE
end

-- Reads which minerals it wants from the game's own card, which lists the conditions in order.
local function MineralWanted(controller, quest)
    local place
    quest.CustomerRequest.Conditions:ForEach(function(i, condition)
        if MINERAL_CONDITIONS[condition:get().ConditionType] then
            place = i - 1 -- the card counts from 0
            return true
        end
    end)
    if not place then return "" end
    local card = Make(CARD_CLASS, controller) -- only for reading, never shown
    card:Update(quest, CARD_VIEW)
    local line = card.VerticalBox_Conditions:GetChildAt(place)
    return IsReal(line) and line.Num:ToString():gsub("、", ", ") or ""
end

-- "Faceted Gems Commission" becomes "Gem: Noble Crystal". Only for English; other languages keep
-- the game's full name.
local function ShortName(controller, quest, name)
    local from = name:find(TRIMMED_WORD, 1, true)
    if not from then return name end
    local kind = name:sub(1, from - 1)
    kind = SHORTER[kind] or kind
    local mineral = MineralWanted(controller, quest)
    return mineral ~= "" and kind .. ": " .. mineral or kind
end

-- Ticks and crosses ------------------------------------------------------------

-- A cut's shape and a gem's weight are kept as text, in a list of names and values.
local function ReadDetail(details, name)
    local found
    details:ForEach(function(key, value)
        if key:get():ToString() == name then found = value:get():ToString() end
    end)
    return found
end

local function IdText(id)
    return table.concat({ id.A, id.B, id.C, id.D }, ",")
end

-- Each mineral has a number in the game's table. A gem keeps a copy of its row, and the row's name.
local function MineralNumber(shape)
    local number = shape.MineralMaterial.MaterialIndex
    if number > 0 then return number end
    local row = Load(MINERAL_TABLE):FindRow(shape.MineralRowName:ToString())
    return row and row.MaterialIndex or 0
end

-- The gem picked in the Gem Case, or nil.
local function PickedGem()
    local page = IsReal(gemCase) and gemCase.Page_Inventory
    if not (page and IsReal(page)) then return nil end
    local item = page.CurrentItemData
    local id = item[ITEM_ID]

    -- What it's made of and how it's cut are saved with its shape.
    local store = FindFirstOf("BP_FacetStoneSaveActor_C")
    if not IsReal(store) then return nil end
    local shape
    store.GemMeshDatas:ForEach(function(key, value)
        if IdText(key:get()) == IdText(id) then shape = value:get() end
    end)
    local weight = tonumber((ReadDetail(item[ITEM_DETAILS], "NetWeight") or ""):match("[%d.]+"))
    if not (shape and weight and IsReal(shape.DA_Item)) then return nil end

    local tier = {}
    StaticFindObject(GAME_LIBRARY):GetTierFromItemData(item, page, tier, {})
    return {
        Name = IdText(id),
        Item = item,
        Mineral = MineralNumber(shape),
        Weight = weight,
        Quality = tier.Rarity,
        Cut = shape.DA_Item,
    }
end

-- The stone on the wheel and the cut that's picked, or nil if there isn't one ready.
local function StoneOnWheel()
    local bench = FindFirstOf("BP_FacetingTable_C")
    local options = IsReal(bench) and bench.WBP_Facet_SelectMethod
    if not (options and IsReal(options)) then return nil end
    local cut = options.ReferenceFacet
    if not IsReal(cut) or options.ReferenceMineralIndex < 0 or options.ReferenceWeight <= 0 then return nil end

    return {
        Mineral = options.ReferenceMineralIndex,
        Weight = options.ReferenceWeight,
        Quality = options.ReferenceQuality,
        Cut = cut,
        Name = table.concat({
            options.ReferenceMineralIndex, options.ReferenceWeight, options.ReferenceQuality, cut:GetFullName(),
        }, " "),
    }
end

-- What the ticks are for, wherever you are.
local function GetPreview()
    if openScreen == "GemCase" then return PickedGem() end
    if openScreen == "CuttingOptions" or openScreen == "ChooseFacetCut" then return StoneOnWheel() end
    return nil
end

-- The game's commission card adds the ticks itself while Compare Commissions is open, using what's
-- in its preview. So say it's open just while the card is being filled in.
local function FillCard(card, quest, preview)
    local quests = FindFirstOf("BP_QuestSubsystem_C")
    if not preview or quest.CustomerRequest.RequestType ~= GEM or quests.bProductionReference then
        card:Update(quest, CARD_VIEW)
        return
    end
    local wanted = quests.ProductionPreview
    wanted.Type = GEM
    wanted.MineralIndex = preview.Mineral
    wanted.NetWeight = preview.Weight
    wanted.Quality = preview.Quality
    wanted.Facet = preview.Cut
    wanted.FacetTier = preview.Cut.Tier
    wanted.FacetShape = ReadDetail(preview.Cut.DefaultDetails, "FacetShape") or ""

    quests.bProductionReference = true
    local ok, problem = pcall(function() card:Update(quest, CARD_VIEW) end)
    quests.bProductionReference = false
    if not ok then error(problem) end
end

local PANELS = { HorizontalBox = true, VerticalBox = true, Overlay = true, SizeBox = true }

-- Counts the ticks inside a piece of the card.
local function CountTicks(piece, tick)
    local kind = piece:GetClass():GetFName():ToString()
    if kind == "Image" then
        local picture = piece.Brush.ResourceObject
        return IsReal(picture) and picture:GetAddress() == tick:GetAddress() and 1 or 0
    end
    local count = 0
    if PANELS[kind] then
        for i = 0, piece:GetChildrenCount() - 1 do count = count + CountTicks(piece:GetChildAt(i), tick) end
    end
    return count
end

-- True if the stone or gem meets every condition.
local function EverythingFits(controller, quest, preview)
    if not preview or quest.CustomerRequest.RequestType ~= GEM then return false end
    if preview.Item then -- it's finished, so the game can say
        local answer = {}
        FindFirstOf("BP_QuestSubsystem_C"):MatchItemAgainstRequest(preview.Item, quest.CustomerRequest, answer)
        return answer.Matched == true
    end
    local conditions = 0
    quest.CustomerRequest.Conditions:ForEach(function() conditions = conditions + 1 end)
    local card = Make(CARD_CLASS, controller) -- only for reading, never shown
    FillCard(card, quest, preview)
    return conditions > 0 and CountTicks(card.VerticalBox_Conditions, Load(TICK)) >= conditions
end

-- Reserving --------------------------------------------------------------------

local function OwnsGem(gemId)
    local found = false
    FindFirstOf("BP_CharacterSubsystem_C").Items:ForEach(function(kind, list)
        if kind:get() ~= FACETED_GEMS then return end
        list:get()[ITEM_LIST]:ForEach(function(_, item)
            if IdText(item:get()[ITEM_ID]) == gemId then found = true end
        end)
    end)
    return found
end

-- A reservation only counts while you still have the gem.
local function IsReserved(commissionId)
    local gemId = reserved[commissionId]
    return gemId ~= nil and OwnsGem(gemId)
end

-- A gem is only ever kept for one commission, so this moves it if it was kept for another.
local function Reserve(commissionId, gemId)
    for other, gem in pairs(reserved) do
        if gem == gemId then reserved[other] = nil end
    end
    reserved[commissionId] = gemId
end

-- Names and pictures -----------------------------------------------------------

-- The game's own row already works out the name, the picture for the type and the colour. So fill
-- one in, read those from it, and never show it.
local function Describe(controller, quest)
    local row = Make(GAME_ROW_CLASS, controller)
    row:Init(quest)
    local name = ShortName(controller, quest, row.Text_Name.Text:ToString())
    local colour = row.RequestTypeGlow.ColorAndOpacity
    if colour.R > 0.9 and colour.G > 0.9 and colour.B > 0.9 then colour = GREEN end
    return name, row.Image_Icon.Brush.ResourceObject, colour
end

-- The bar ----------------------------------------------------------------------

local rebuild -- set when the feature starts

local function Changed(change)
    return function()
        change()
        rebuild()
    end
end

local function AddHeader(column, controller, held)
    local header = MakePlain("/Script/UMG.Overlay")
    local arrow = MakeButton(controller, ARROW_ICON, Changed(function()
        if openId and listOpen then openId = nil else listOpen = not listOpen end
    end))
    arrow.Icon:SetRenderTransformAngle(listOpen and 0 or 180)
    handButton = MakeButton(controller, DRAG_ICON)

    local title = MakeText(controller, ("%s %d/%d"):format(TITLE, held, MostHeld()), TITLE_STYLE)
    Layer(header, title, MIDDLE, MIDDLE, 0, TITLE_LIFT)
    Layer(header, InBox(handButton, BUTTON_SIZE, BUTTON_SIZE), LEFT, MIDDLE, 10)
    Layer(header, InBox(arrow, BUTTON_SIZE, BUTTON_SIZE), RIGHT, MIDDLE, 10)
    column:AddChildToVerticalBox(InBox(header, nil, HEADER_HEIGHT))
end

local function AddRow(list, controller, commission, preview)
    local name, typeIcon, colour = Describe(controller, commission.Quest)

    local text = MakePlain("/Script/GCMC.MarqueeScrollBox") -- long names scroll sideways, like the game's
    text.ScrollSpeed, text.StartWaitTime, text.EndWaitTime = 25.0, 1.2, 1.2
    text.bEnableEdgeFade = false
    text:SetVisibility(CLICK_THROUGH)
    text:SetContent(MakeText(controller, name))

    local line = MakePlain("/Script/UMG.HorizontalBox")
    line:SetVisibility(CLICK_THROUGH)
    local typeColour = IsReserved(commission.Id) and GOLD or DIM
    NextInLine(line, InBox(MakePicture(typeIcon, typeColour), TYPE_SIZE, TYPE_SIZE), 0)
    NextInLine(line, InBox(MakePicture(Load(TIME_ICON), TimeColour(commission.Quest)), TIME_SIZE, TIME_SIZE), 8)
    NextInLine(line, text, 10):SetSize({ Value = 1.0, SizeRule = 1 }) -- the rest of the row
    if EverythingFits(controller, commission.Quest, preview) then
        NextInLine(line, InBox(MakePicture(Load(TICK), WHITE), TICK_SIZE, TICK_SIZE), 8)
    end

    local row = MakePlain("/Script/UMG.Overlay")
    local background = MakePicture(Load(ROW_PICTURE), colour)
    background:SetRenderOpacity(ROW_OPACITY)
    Layer(row, background, FILL, FILL)
    Layer(row, MakeButton(controller, nil, Changed(function()
        openId = openId ~= commission.Id and commission.Id or nil
    end)), FILL, FILL)
    Layer(row, line, FILL, FILL, 14)

    list:AddChild(InBox(row, nil, ROW_HEIGHT))
end

-- "Conditions" and "Rewards" have a black box behind them, to hide the line running through the
-- word. It shows up on a see-through panel, so use a short line on each side instead.
local function ClearSubtitle(subtitle)
    local box = subtitle.WBP_GCMCText:GetParent()
    box:SetBrushColor(CLEAR)
    subtitle.WBP_GCMCLine:GetParent():SetVisibility(HIDDEN)

    local word = box:GetParent()
    local line = word:GetParent()
    NextInLine(line, InBox(MakePicture(Load(LINE_PICTURE), HALF), SUBTITLE_LINE, 2), 0)
    NextInLine(line, word, 4) -- adding it again moves it after the first line
    NextInLine(line, InBox(MakePicture(Load(LINE_PICTURE), HALF), SUBTITLE_LINE, 2), 4)
end

-- The game's own card, without the parts the bar already has.
local function AddCard(list, controller, commission, preview)
    local card = Make(CARD_CLASS, controller)
    list:AddChild(card)
    FillCard(card, commission.Quest, preview)
    card:HideButtons(true) -- so Deliver and Abandon can't be clicked from here

    -- As tall as what's written on it.
    card.SizeBox_52:SetWidthOverride(WIDTH)
    card.SizeBox_52:ClearHeightOverride()
    card.SizeBox_52:ClearMinDesiredHeight()
    card.SizeBox_52:SetMaxDesiredHeight(MOST_CARD_HEIGHT)

    -- It's inside our window, so its own backgrounds would make it too dark. The lines at the top
    -- and bottom are part of one of them, so put those back, with the diamond in front.
    local window = card.WBP_GCMCWindow
    window["Border Brush Color"] = CLEAR
    local inside = window.Border_44:GetContent()
    for _, edge in ipairs({ TOP, BOTTOM }) do
        local slot = inside:AddChildToOverlay(InBox(MakePicture(Load(LINE_PICTURE), WHITE), nil, 2))
        slot:SetHorizontalAlignment(FILL)
        slot:SetVerticalAlignment(edge)
        slot:SetPadding({ Left = 0, Top = 8, Right = 0, Bottom = 1 })
    end
    local diamond = inside:AddChildToOverlay(window.Image_Rec)
    diamond:SetHorizontalAlignment(MIDDLE)
    diamond:SetVerticalAlignment(TOP)
    card.Border_Request:SetBrushColor(CLEAR)
    card.Border_170:SetBrushColor(CLIENT_GREEN)
    window.BackgroundBlur_37:SetVisibility(HIDDEN)

    -- The row above already has the name, so only keep the client.
    local client = card.Text_IntEnt:GetParent()
    local title = client:GetParent()
    for i = 0, title:GetChildrenCount() - 1 do
        local child = title:GetChildAt(i)
        if child:GetAddress() ~= client:GetAddress() then child:SetVisibility(HIDDEN) end
    end

    ClearSubtitle(card.WBP_RequestSubtitle_1) -- Rewards
    ClearSubtitle(card.SizeBox_Conditions:GetParent():GetChildAt(0)) -- Conditions

    -- The line above the buttons, and two labels only client offers use. They're blank here, but
    -- still take up space.
    card.WBP_GCMCLine_197:SetVisibility(HIDDEN)
    card.Text_OfferState_0:SetVisibility(HIDDEN)
    card.Deco_HasDeliverable_0:GetParent():SetVisibility(HIDDEN)

    -- The frame around the text, with the same gap under it as at its sides.
    local frame = card.WBP_GCMCScrollBox_126:GetParent():GetParent()
    frame.Slot:SetPadding({ Left = 12, Top = 15, Right = 12, Bottom = 16 })
end

-- Runs once a frame, and only until the fade is finished.
local function Fade(window, goal, whenDone)
    local start, began = window:GetRenderOpacity(), os.clock()
    local seconds = math.abs(goal - start) * (goal > start and FADE_IN or FADE_OUT)
    local function Step()
        if not IsReal(window) then return end
        local done = seconds > 0 and math.min((os.clock() - began) / seconds, 1) or 1
        window:SetRenderOpacity(start + (goal - start) * done)
        if done < 1 then
            ExecuteInGameThreadAfterFrames(1, function() pcall(Step) end)
        elseif whenDone then
            whenDone()
        end
    end
    Step()
end

local function RemoveBar(fadeOut)
    local old = bar
    bar, barPlace, handButton, grab, clicks = nil, nil, nil, nil, {}
    if not IsReal(old) then return end
    if not fadeOut then
        old:RemoveFromParent()
        return
    end
    old:SetVisibility(CLICK_THROUGH) -- it's on its way out, so it shouldn't catch clicks
    Fade(old, 0, function() old:RemoveFromParent() end)
end

local function PlayerAtStation()
    local controller = FindFirstOf("BP_GCMCPlayerController_C")
    local seat = IsReal(controller) and controller.Pawn
    if seat and IsReal(seat) and STATIONS[seat:GetClass():GetFName():ToString()] then return controller end
    return nil
end

local function CurrentPlace(controller)
    return openScreen or controller.Pawn:GetClass():GetFName():ToString()
end

local function LayoutLibrary()
    return StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
end

local function ScreenSize(controller)
    local size, scale = LayoutLibrary():GetViewportSize(controller), LayoutLibrary():GetViewportScale(controller)
    return size.X / scale, size.Y / scale
end

-- Moves the bar's top left corner there, but never off the screen.
local function MoveBar(controller, spot)
    local width, height = ScreenSize(controller)
    bar:ForceLayoutPrepass()
    local mostX, mostY = width - WIDTH, height - bar:GetDesiredSize().Y
    spot = spot or { X = mostX - EDGE_GAP, Y = height / 6 } -- where it starts: the right side
    spot = {
        X = math.max(0.0, math.min(spot.X, mostX)),
        Y = math.max(0.0, math.min(spot.Y, mostY)),
    }
    bar:SetPositionInViewport(spot, false)
    return spot
end

-- Makes the bar again from scratch, so it always matches what you have and what's open.
-- It fades when it comes, goes or changes place, but not when you're just clicking on it.
local function BuildBar(context)
    local controller = context.Active() and PlayerAtStation()
    if not controller then
        RemoveBar(true)
        return
    end
    local place = CurrentPlace(controller)
    local samePlace = IsReal(bar) and barPlace == place
    local opacity = samePlace and bar:GetRenderOpacity() or 0
    RemoveBar(not samePlace)

    bar, barPlace = Make(WINDOW_CLASS, controller), place
    local _, screenHeight = ScreenSize(controller)
    local column = MakePlain("/Script/UMG.VerticalBox")
    local commissions, held = GetCommissions()
    local worked, preview = pcall(GetPreview)
    if not worked then
        context.Log("Reading the gem didn't work, so there are no ticks: " .. tostring(preview))
        preview = nil
    end
    lastPreview = preview and preview.Name
    AddHeader(column, controller, held)

    if listOpen then
        local list = MakePlain("/Script/UMG.ScrollBox") -- only scrolls if it doesn't fit on the screen
        for _, commission in ipairs(commissions) do
            AddRow(list, controller, commission, preview)
            if commission.Id == openId then AddCard(list, controller, commission, preview) end
        end
        local box = InBox(list)
        box:SetMaxDesiredHeight(screenHeight - HEADER_HEIGHT - 40)
        column:AddChildToVerticalBox(box)
    end

    bar.NamedSlot:SetContent(InBox(column, WIDTH))
    bar:SetRenderOpacity(opacity)
    bar:AddToViewport(barLayer)
    bar:SetDesiredSizeInViewport({ X = 0, Y = 0 }) -- zero means as big as it needs to be
    MoveBar(controller, spots[place])
    if opacity < 1 then Fade(bar, 1) end
end

-- Puts Reserve under the gem's info, where tools have Take Out. The game clears that spot whenever
-- it shows another item, so this puts it back each time.
local function UpdateReserveButton()
    if reserveButton and IsReal(reserveButton.Row) then reserveButton.Row:RemoveFromParent() end
    reserveButton = nil
    local gem = openScreen == "GemCase" and listOpen and openId and PickedGem()
    if not gem then return end

    local page = gemCase.Page_Inventory
    local controller = page:GetOwningPlayer()
    for _, commission in ipairs((GetCommissions())) do
        if commission.Id == openId and EverythingFits(controller, commission.Quest, gem) then
            local isKept = reserved[openId] == gem.Name
            local made = {}
            page:AddItemFunctionButton_Public(FText(isKept and UNRESERVE or RESERVE), false, false, made)
            local buttons = page.VerticalBox_ItemButtons
            reserveButton = {
                Row = buttons:GetChildAt(buttons:GetChildrenCount() - 1),
                Address = made.WBP_Button:GetAddress(),
                Click = Changed(function()
                    if isKept then reserved[commission.Id] = nil else Reserve(commission.Id, gem.Name) end
                end),
            }
        end
    end
end

-- Which colour of scroll this gem gets, if any.
local function MarkColour(gemId)
    if not IsReal(bar) then return nil end
    for _, commission in ipairs((GetCommissions())) do
        if reserved[commission.Id] == gemId then
            return listOpen and commission.Id == openId and GOLD or SILVER
        end
    end
end

-- Puts the scroll in the top left of the item's icon, like the equipped mark in the bottom right.
-- The game reuses rows for other items, so a scroll that's already there is recoloured or hidden.
local function UpdateMark(row)
    local colour = MarkColour(IdText(row.ItemData[ITEM_ID]))
    local icon = row.WBP_GFIcon
    local pieces = icon.Border:GetParent()
    local count = pieces:GetChildrenCount()
    local mark = count > ICON_PIECES and pieces:GetChildAt(count - 1) or nil
    if not colour then
        if mark then mark:SetVisibility(HIDDEN) end
        return
    end
    if not mark then
        mark = MakePicture(Load(RESERVED_ICON), colour, icon)
        mark:SetDesiredSizeOverride({ X = MARK_SIZE, Y = MARK_SIZE })
        local slot = pieces:AddChildToOverlay(mark)
        slot:SetHorizontalAlignment(LEFT)
        slot:SetVerticalAlignment(TOP)
        slot:SetPadding({ Left = -MARK_OVERHANG, Top = -MARK_OVERHANG, Right = 0, Bottom = 0 })
    end
    mark:SetColorAndOpacity(colour)
    mark:SetVisibility(CLICK_THROUGH)
end

local function UpdateMarks()
    for _, row in pairs(gemRows) do
        if IsReal(row) then UpdateMark(row) end
    end
end

-- Saving -----------------------------------------------------------------------

local function LoadSaved()
    local ok, saved = pcall(dofile, SAVE_FILE)
    if not ok or type(saved) ~= "table" then return end
    listOpen = saved.ListOpen == true
    openId = saved.OpenCommission
    reserved = saved.Reserved or {}
    spots = saved.Spots or {}
end

local function Save()
    local lines = {}
    for place, spot in pairs(spots) do
        table.insert(lines, ("        %s = { X = %d, Y = %d },\n"):format(place, spot.X // 1, spot.Y // 1))
    end
    table.sort(lines)
    local kept = {}
    for commission, gem in pairs(reserved) do
        table.insert(kept, ("        [%q] = %q,\n"):format(commission, gem))
    end
    table.sort(kept)
    local file, problem = io.open(SAVE_FILE, "w")
    if not file then error(problem) end
    file:write("-- What's open on the commissions bar, what's reserved, and where it was left in each place.\n",
        "-- Delete this file to start fresh.\n",
        "return {\n",
        ("    ListOpen = %s,\n"):format(listOpen),
        openId and ("    OpenCommission = %q,\n"):format(openId) or "",
        "    Reserved = { -- commission, then gem\n", table.concat(kept), "    },\n",
        "    Spots = {\n", table.concat(lines), "    },\n}\n")
    file:close()
end

-- Starting ---------------------------------------------------------------------

function CommissionsBar.Start(context)
    local function Attempt(what, fn)
        local ok, err = pcall(fn)
        if not ok then context.Log(what .. " didn't work: " .. tostring(err)) end
        return ok
    end

    local function Build()
        if not Attempt("Making the commissions bar", function() BuildBar(context) end) then
            Attempt("Removing the commissions bar", function() RemoveBar() end)
        end
        Attempt("Updating the Reserve button", UpdateReserveButton)
        Attempt("Marking reserved gems", UpdateMarks)
    end

    local function BuildSoon()
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, Build)
    end

    rebuild = function()
        Attempt("Saving the commissions bar", Save)
        BuildSoon()
    end

    -- Runs once a frame, and only while the hand is held down.
    local function FollowMouse()
        local worked = Attempt("Dragging the commissions bar", function()
            if not (grab and IsReal(bar) and IsReal(handButton)) then return end
            local controller = bar:GetOwningPlayer()
            if handButton.Button:IsPressed() then
                local mouse = LayoutLibrary():GetMousePositionOnViewport(controller)
                grab.Spot = MoveBar(controller, { X = mouse.X - grab.X, Y = mouse.Y - grab.Y })
                ExecuteInGameThreadAfterFrames(1, FollowMouse)
                return
            end
            if grab.Spot then
                spots[grab.Place] = grab.Spot
                Attempt("Saving the commissions bar", Save)
            end
            grab = nil
        end)
        if not worked then grab = nil end
    end

    local function OnPress(button)
        if grab or not (IsReal(handButton) and button:GetAddress() == handButton:GetAddress()) then return end
        local controller = bar:GetOwningPlayer()
        local mouse = LayoutLibrary():GetMousePositionOnViewport(controller)
        local place = CurrentPlace(controller)
        local corner = MoveBar(controller, spots[place])
        grab = { Place = place, X = mouse.X - corner.X, Y = mouse.Y - corner.Y }
        ExecuteInGameThreadAfterFrames(1, FollowMouse)
    end

    local function OnClick(button)
        local address = button:GetAddress()
        local click = clicks[address] or reserveButton and reserveButton.Address == address and reserveButton.Click
        if click then click() end
    end

    local screenBehind -- Choose Facet Cut opens over the cutting options, so remember to go back to them

    local function OnMenuOpened(menu)
        if menu.WindowState ~= GEM_CASE and menu.WindowState ~= CHOOSE_CUT then return end
        gemCase = menu.WindowState == GEM_CASE and menu or nil
        screenBehind = openScreen
        openScreen = menu.WindowState == GEM_CASE and "GemCase" or "ChooseFacetCut"
        -- The menu is on a higher layer than the bar, so go one above it.
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            Attempt("Finding the menu's layer", function()
                if not IsReal(menu) then return end
                barLayer = FindFirstOf("GameViewportSubsystem"):GetWidgetSlot(menu).ZOrder + 1
                Build()
            end)
        end)
    end

    -- Back to the normal layer, so the pause menu and everything else can cover the bar again.
    -- Deeds is one of these menus too, so this also catches a commission being abandoned there.
    local function OnMenuClosed()
        gemCase, gemRows = nil, {}
        if barLayer ~= 0 then openScreen, screenBehind, barLayer = screenBehind, nil, 0 end
        BuildSoon()
    end

    -- On the same layer, whatever was added last is on top. So making the bar again puts it in front.
    local function OnCuttingOptionsOpened()
        openScreen = "CuttingOptions"
        BuildSoon()
    end

    -- The stone's numbers arrive a moment after the screen opens, and change with the cut. In the
    -- Gem Case they change with the gem you pick.
    local function OnPreviewChanged()
        if not IsReal(bar) then return end
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            Attempt("Checking the gem", function()
                local preview = GetPreview()
                if (preview and preview.Name) ~= lastPreview then Build() else UpdateReserveButton() end
            end)
        end)
    end

    -- The game fills in a row whenever it scrolls into view.
    local function OnRowFilled(page, rowParam)
        if page.WindowState ~= GEM_CASE then return end
        local row = rowParam:get()
        gemRows[row:GetAddress()] = row
        UpdateMark(row)
    end

    local function OnCuttingOptionsClosed()
        screenBehind = nil
        if openScreen == "CuttingOptions" then openScreen = nil end
        BuildSoon()
    end

    -- Runs the callback after the function on that class. Safe to call again; it only connects once.
    local function Follow(classPath, partOfName, callback)
        local class = StaticFindObject(classPath)
        if not IsReal(class) then return end
        class:ForEachFunction(function(fn)
            local name = fn:GetFName():ToString()
            if name ~= partOfName and not (name:find("^BndEvt") and name:find(partOfName, 1, true)) then return end
            local path = fn:GetFullName():match("^%S+%s+(.+)$")
            if hooked[path] == fn:GetAddress() then return end
            RegisterHook(path, function(self, first)
                Attempt("Following the game's menus", function() callback(self:get(), first) end)
            end)
            hooked[path] = fn:GetAddress()
        end)
    end

    local function Connect()
        Attempt("Following the game's menus", function()
            Follow(BUTTON_CLASS, CLICK_FUNCTION, OnClick)
            Follow(BUTTON_CLASS, PRESS_FUNCTION, OnPress)
            Follow(CUTTING_OPTIONS_CLASS, "Construct", OnCuttingOptionsOpened)
            Follow(CUTTING_OPTIONS_CLASS, "CustomDestroy", OnCuttingOptionsClosed)
            Follow(CUTTING_OPTIONS_CLASS, "Update", OnPreviewChanged)
            Follow(CUTTING_OPTIONS_CLASS, "UpdateEstimate", OnPreviewChanged)
            Follow(ITEM_PAGE_CLASS, "ItemLine_Click", OnPreviewChanged)
            Follow(ITEM_PAGE_CLASS, "ShowItem3D", OnPreviewChanged)
            Follow(ITEM_PAGE_CLASS, "BindVirtualRow", OnRowFilled)
            Follow(MENU_CLASS, "Construct", OnMenuOpened)
            Follow(MENU_CLASS, "CustomDestroy", OnMenuClosed)
        end)
        openScreen, screenBehind, barLayer, gemCase, gemRows = nil, nil, 0, nil, {}
        BuildSoon()
    end

    LoadSaved()

    -- The game does this when a save loads, and when you sit down at or leave a station.
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)

    CommissionsBar.OnSettingsChanged = BuildSoon
end

return CommissionsBar

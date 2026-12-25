--[[
    Commissions Bar
    A bar that lists every commission you've accepted, for the ore box, faceting table,
    workstation and jewellery bench. The number is how many you're holding out of the most you
    can hold. Story commissions are listed too, but not counted.

    The arrow opens the list. Clicking a commission opens it under its name, using the game's own
    commission card. The arrow then closes the open commission first, and the list after that.

    The button beside the arrow opens a row of the orders the list can be in: by time left, by type, by
    mineral, or the way the game has them. Its picture and tooltip say which one it's on. Right-clicking it
    flips the order, and the arrow points the other way.

    With a stone ready to cut, or a gem picked in the Gem Case, an open gem commission gets the
    same ticks and crosses as the game's Compare Commissions. A closed one gets a tick if
    everything fits.

    At the ore box, an open ore commission gets a mark for each condition, for the ore you're
    pointing at, or the one you've picked if you aren't pointing at any. Anything you haven't
    identified yet gets a cross, so it doesn't give away what the ore is.

    In the Gem Case, a gem that fits the open commission can be reserved for it, which colours in
    that commission's picture and puts a scroll on the gem in the list: gold for the open
    commission, silver for another. It's only a marker: the gem can still be sold or used.

    An ore can be reserved too, from its info at the ore box once you've picked it. Reserving one
    colours in the commission's picture the same way, and puts the scroll on the ore's square.

    The same scroll shows when you deliver: gold on the gem or ore kept for that commission, silver on
    the others, and gold on the commissions in the game's own list that have something kept for them.

    Drag the bar by its header. The - button shrinks it to a small button with a scroll on it, which
    can be dragged too. Clicking that brings the bar back the way it was.

    The bar stays in the same spot everywhere. With SharedLocation off in the config, each station
    remembers its own spot instead, and so do the cutting options, Choose Facet Cut and the Gem Case.

    What's open, what's reserved and where the bar goes are saved in commissions_bar.lua, in the mod's
    folder. Delete that file to start fresh. What's reserved is only saved when the game saves.
]]

local CommissionOrder = require("Features.CommissionsBar.CommissionOrder")
local Localization = require("Framework.Localization")
local CommissionChecks = require("Features.CommissionsBar.CommissionChecks")
local Reservations = require("Features.CommissionsBar.Reservations")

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
local ORE_BOX_CLASS = "/Game/AGCMC/OreAndGem/OreStorage/BP_OreStorage.BP_OreStorage_C"
local CONTROLLER_CLASS = "/Game/AGCMC/BP_GCMCPlayerController.BP_GCMCPlayerController_C"
local QUESTS_CLASS = "/Game/AGCMC/Quest/BP_QuestSubsystem.BP_QuestSubsystem_C"
local MENU_CLASS = "/Game/AGCMC/CharacterAndItem/WBP_CharacterWindow.WBP_CharacterWindow_C"

-- The full names have a number in them that updates can change.
local PRESS_FUNCTION = "OnButtonPressedEvent"
local CLICK_FUNCTION = "OnButtonClickedEvent"

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local ARROW_ICON = TEXTURES .. "T_TriArrow" -- points up; turned over while the list is closed
local SORT_ICON = TEXTURES .. "T_Icon_Direction_" -- and Up or Down, like the ore box's own Auto-Sort
local TIME_ICON = TEXTURES .. "T_Icon_SandTime"
local RESERVED_ICON = TEXTURES .. "T_Icon_Quest" -- the scroll the game uses for commissions
local TICK = TEXTURES .. "T_Mark_Tick"
local CROSS = TEXTURES .. "T_Mark_Cross"
local ROW_PICTURE = TEXTURES .. "T_GFWindow_CenterGradient"
local LINE_PICTURE = TEXTURES .. "T_GFWindow_Line"
local TITLE_STYLE = "/Game/AGCMC/UIMisc/TextStyles/TS_Text_L"

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\]") or "Mods/GemcowMatrix"
local SAVE_FILE = modFolder .. "/commissions_bar.lua"

local Text = Localization.Text

-- What each type of commission is called, by the game's number for it.
local TYPE_NAMES = {
    [0] = "Commissions.Ore",
    [1] = "Commissions.Gem",
    [2] = "Commissions.Jewellery",
    [3] = "Commissions.Relic",
}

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
local ORE_BOX = "BP_OreStorage_C"
local STATIONS = {
    [ORE_BOX] = true,
    BP_FacetingTable_C = true,
    BP_Workbench_C = true,
    BP_AdornmentWorkbench_C = true,
}

-- The menus where the bar stays readable, by the game's own number for each. Other menus blur it.
local GEM_CASE, CHOOSE_CUT = 7, 8
local DELIVERING_ORE = 2 -- the game's number for the ore box while you pick an ore to deliver
local DELIVER = 13 -- the menu for picking what to deliver, which has no bar

local CARD_VIEW = 4 -- the game's number for how the card looks on the Deeds page
local FACETED_GEMS = 3 -- the game's number for this kind of item
local ORE, GEM = 0, 1 -- the game's numbers for commissions that want an ore or a cut gem
local DAILY = 1 -- the game's number for a normal commission; story ones have another

local WIDTH = 460 -- so the title fits between the buttons, even at 10/10
local HEADER_HEIGHT, ROW_HEIGHT = 56, 36
local TITLE_LIFT = 6 -- the letters sit low in their line, so this evens out the space above and below
local BUTTON_SIZE, TYPE_SIZE, TIME_SIZE, TICK_SIZE = 40, 24, 20, 22
local SORT_SIZE = 30 -- the arrow beside the sort button
local SUBTITLE_LINE = 90
local MARK_SPACE, CONDITION_MARK_SIZE = 50, 32 -- the ticks and crosses on a commission, like the game's
local TOGGLE_SIZES = { Small = 50, Medium = 60, Large = 70 } -- like the game's trash can, X and leave buttons
local MINUS_WIDTH, MINUS_HEIGHT = 16, 3
local EDGE_GAP = 20 -- from the side of the screen, until it's dragged
local DRAG_START = 5 -- how far the mouse has to move before it's a drag and not a click
local MOST_CARD_HEIGHT = 700
local MARK_SIZE, MARK_OVERHANG = 20, 4 -- the scroll on a reserved gem, and how far it hangs over the corner
local ICON_PIECES = 2 -- what the game puts on an item's icon: the icon, and the equipped mark
local LIST_ICON_PIECES = 2 -- and on a commission's icon in its own list: the frame, and the icon
local LIST_MARK_SIZE = 34
local ORE_MARK_SIZE, ORE_MARK_OVERHANG = 28, 4 -- on an ore's square at the ore box
local UNDER_MENUS = -1 -- a layer below everything else, so the scrolls on ores never cover a window

local WHITE = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 }
local CREAM = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 } -- the same as the text
local YELLOW = { R = 1.0, G = 0.6, B = 0.05, A = 1.0 }
local RED = { R = 1.0, G = 0.05, B = 0.15, A = 1.0 }
local GREEN = { R = 0.036, G = 0.26, B = 0.108, A = 1.0 } -- the game's green, if a row doesn't have a colour
local GOLD = { R = 1.0, G = 0.62, B = 0.2, A = 1.0 } -- something is reserved for this one
local SILVER = { R = 0.7, G = 0.75, B = 0.8, A = 1.0 } -- reserved for one that isn't open
local TICK_GREEN = { R = 0.25, G = 0.9, B = 0.32, A = 1.0 } -- these two are the game's own
local CROSS_RED = { R = 0.95, G = 0.32, B = 0.28, A = 1.0 }
local DIM = { R = 1.0, G = 1.0, B = 1.0, A = 0.35 } -- nothing reserved for this one yet

-- The game's windows are a little see-through. These keep ours the same, since things stack up.
local ROW_OPACITY = 0.7 -- what the game uses for its own rows
local CLIENT_GREEN = { R = GREEN.R, G = GREEN.G, B = GREEN.B, A = ROW_OPACITY }
local HALF = { R = 1.0, G = 1.0, B = 1.0, A = 0.5 } -- what the game uses for its divider lines
local CLEAR = { R = 0.0, G = 0.0, B = 0.0, A = 0.0 }
local DARK = { R = 0.0, G = 0.0, B = 0.0, A = 0.75 }

-- The game's numbers for these.
local FILL, LEFT, MIDDLE, RIGHT, TOP, BOTTOM = 0, 1, 2, 3, 1, 3
local HIDDEN, CLICK_THROUGH = 1, 3 -- hidden things don't take up any space
local ONLY_INSIDE = 4 -- clicks go through it, but not through what's inside it

-- Sitting down and clicking are both still happening when we hear about them, so let them finish.
local FRAMES_TO_WAIT = 2

local FADE_IN, FADE_OUT = 0.2, 0.15 -- in seconds, the same as the game's own menus
local MOST_WAIT = 1 -- in seconds, how long to wait for a closed menu to finish fading

local listOpen = false
local minimized = false -- shrunk to a small button
local smallSize = TOGGLE_SIZES.Large -- how big that button is, from the settings
local sortButton -- the one that changes the order, while it's on the bar
local openId -- the commission that's open, or nil
local spots = {} -- where the bar was left, for each place

local bar -- our window on screen, or nil
local barPlace -- which place it was made for
local dragButton -- the part you can drag it by
local clicks = {} -- what each of our buttons does
local grab -- while the mouse is down on it: where on the bar the mouse is holding it
local wasDragged = false -- whether the last press moved it, so letting go doesn't count as a click
local barLayer = 0 -- higher layers are drawn on top; the game keeps most screens on 0
local openScreen -- the cutting options, Choose Facet Cut or Gem Case while it's open, or nil
local gemRows = {} -- the rows in the Gem Case's list
local reserveButton -- ours, under the gem's info in the Gem Case
local oreScrolls = {} -- the scrolls on reserved ores at the ore box
local oreButton -- ours, under the picked ore's info at the ore box
local gemCase -- the Gem Case's window while it's open, or nil
local oreMarks = {} -- the ticks and crosses on the bar at the ore box, so they can change by themselves
local pointedOre -- the ore under the mouse at the ore box, or nil
local lastPreview -- the stone and cut, or the ore, that the ticks were last made for
local hooked = {}
local isActive = function() return false end -- whether this is switched on, set when the feature starts
local note = function() end -- writes to the log, set when the feature starts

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

-- A plain box of one colour.
local function MakeBlock(colour)
    local block = MakePlain("/Script/UMG.Image")
    block:SetColorAndOpacity(colour)
    block:SetVisibility(CLICK_THROUGH)
    return block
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
    return IsReal(line) and line.Num:ToString():gsub("、", Text("Commissions.Between")) or ""
end

-- The game's names are long, like "Malachite Ore Commission", so this makes "Ore: Malachite" instead.
-- A story commission that doesn't ask for a mineral keeps the game's name, since that's what tells
-- it apart.
local function ShortName(controller, quest, name)
    local request = quest.CustomerRequest
    local kind = TYPE_NAMES[request.RequestType]
    local mineral = MineralWanted(controller, quest)
    if not kind or mineral == "" and request.Origin ~= DAILY then return name end
    if mineral == "" then return Text(kind) end
    return Text("Commissions.Row", { type = Text(kind), mineral = mineral })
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

-- The ore you're pointing at, or the one you've picked, or nil.
local function OreInBox()
    local controller = FindFirstOf("BP_GCMCPlayerController_C")
    local box = IsReal(controller) and controller.Pawn
    if not (box and IsReal(box)) or box:GetClass():GetFName():ToString() ~= ORE_BOX then return nil end
    local ore = pointedOre
    if not IsReal(ore) then ore = box.VoxelWorldCtlCLicked end
    if not IsReal(ore) then return nil end
    local facts = CommissionChecks.Read(ore)
    return { Name = ("ore %s %s"):format(ore:GetAddress(), facts.Identified), Ore = facts }
end

-- What the ticks are for, wherever you are.
local function GetPreview()
    if openScreen == "GemCase" then return PickedGem() end
    if openScreen == "CuttingOptions" or openScreen == "ChooseFacetCut" then return StoneOnWheel() end
    return OreInBox()
end

-- Makes room for a tick or cross at the end of each condition, the same way the game does for gems.
-- The card lists the conditions in the same order. They start out invisible but still take up their
-- space, so nothing moves when they come and go.
local function AddOreMarks(card, quest)
    local list = card.VerticalBox_Conditions
    local rows = {}
    for i = 1, list:GetChildrenCount() do rows[i] = list:GetChildAt(i - 1) end
    list:ClearChildren()
    for i, row in ipairs(rows) do
        local line = MakePlain("/Script/UMG.HorizontalBox")
        list:AddChildToVerticalBox(line)
        NextInLine(line, row, 0):SetSize({ Value = 1.0, SizeRule = 1 }) -- the rest of the line
        local mark = MakePicture(Load(TICK), TICK_GREEN)
        mark:SetDesiredSizeOverride({ X = CONDITION_MARK_SIZE, Y = CONDITION_MARK_SIZE })
        mark:SetRenderOpacity(0)
        local space = InBox(mark, MARK_SPACE)
        mark.Slot:SetHorizontalAlignment(MIDDLE)
        mark.Slot:SetVerticalAlignment(MIDDLE)
        NextInLine(line, space, 0)
        table.insert(oreMarks, { Id = IdOf(quest), Condition = i, Mark = mark })
    end
end

-- The game's commission card adds the ticks itself while Compare Commissions is open, using what's
-- in its preview. So say it's open just while the card is being filled in.
local function FillCard(card, quest, preview)
    local quests = FindFirstOf("BP_QuestSubsystem_C")
    local kind = quest.CustomerRequest.RequestType
    if not preview or preview.Ore or kind ~= GEM or quests.bProductionReference then
        card:Update(quest, CARD_VIEW)
        if kind == ORE and barPlace == ORE_BOX then AddOreMarks(card, quest) end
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

-- The game's own answer for the whole ore. Not given until everything about it is identified.
local function OreFits(quest, facts)
    local unknown, unmarked, crossed = false, false, false
    quest.CustomerRequest.Conditions:ForEach(function(_, condition)
        local mark = CommissionChecks.Check(facts, condition:get())
        unknown = unknown or mark == CommissionChecks.Unknown
        unmarked = unmarked or mark == nil
        crossed = crossed or mark == CommissionChecks.No
    end)
    if unknown then return false end
    local answer = {}
    FindFirstOf("BP_QuestSubsystem_C"):MatchOreAgainstRequest(facts.Ore, quest.CustomerRequest, answer)
    local fits = answer.Matched == true
    if fits == crossed and not (unmarked and not fits) then
        note(("The game says this %s %s a commission, but the ticks say otherwise.")
            :format(facts.Mineral, fits and "fits" or "doesn't fit"))
    end
    return fits
end

-- Shows how the ore does, or hides every mark if there isn't one. This only changes the marks, so the
-- bar doesn't have to be made again each time you point at something.
local function ShowOreMarks(facts)
    local quests = {}
    for _, commission in ipairs((GetCommissions())) do quests[commission.Id] = commission.Quest end
    for _, line in ipairs(oreMarks) do
        local quest = facts and quests[line.Id]
        if line.RowTick then
            line.RowTick:SetVisibility(quest and OreFits(quest, facts) and CLICK_THROUGH or HIDDEN)
        else
            local answer
            if quest then
                quest.CustomerRequest.Conditions:ForEach(function(i, condition)
                    if i == line.Condition then answer = CommissionChecks.Check(facts, condition:get()) end
                end)
            end
            if answer then
                local fits = answer == CommissionChecks.Yes
                line.Mark:SetBrushFromTexture(Load(fits and TICK or CROSS), false)
                line.Mark:SetColorAndOpacity(fits and TICK_GREEN or CROSS_RED)
            end
            line.Mark:SetRenderOpacity(answer and 1 or 0)
        end
    end
end

-- True if the stone or gem meets every condition.
local function EverythingFits(controller, quest, preview)
    if not preview or preview.Ore or quest.CustomerRequest.RequestType ~= GEM then return false end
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

local function OwnsOre(oreId)
    for _, ore in ipairs(FindAllOf("BP_VoxelWorldCtl_C") or {}) do
        if IsReal(ore) and not ore.AsGood and IdText(ore.Guid) == oreId then return true end -- AsGood is for sale
    end
    return false
end

-- A reservation only counts while you still have the gem or ore.
local function IsReserved(commissionId)
    local id = Reservations.Of(commissionId)
    return id ~= nil and (OwnsGem(id) or OwnsOre(id))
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

-- While the bar is shrunk, nothing on it counts as open.
local function ListShown() return listOpen and not minimized end

local function AddHeader(column, controller, held)
    local header = MakePlain("/Script/UMG.Overlay")
    local arrow = MakeButton(controller, ARROW_ICON, Changed(function()
        if openId and listOpen then openId = nil else listOpen = not listOpen end
        CommissionOrder.HideChoices()
    end))
    arrow.Icon:SetRenderTransformAngle(listOpen and 0 or 180)
    dragButton = MakeButton(controller, nil) -- see-through, behind everything else on the header

    local minus = MakePlain("/Script/UMG.Overlay")
    local minusButton = MakeButton(controller, nil, Changed(function() minimized = true end))
    minusButton.EnableFrame = true
    Layer(minus, minusButton, FILL, FILL)
    Layer(minus, InBox(MakeBlock(CREAM), MINUS_WIDTH, MINUS_HEIGHT), MIDDLE, MIDDLE)

    local buttons = MakePlain("/Script/UMG.HorizontalBox")
    NextInLine(buttons, InBox(arrow, BUTTON_SIZE, BUTTON_SIZE), 0)
    NextInLine(buttons, InBox(minus, BUTTON_SIZE, BUTTON_SIZE), 6)

    local title = MakeText(controller, Text("Commissions.Title", { held = held, max = MostHeld() }), TITLE_STYLE)
    Layer(header, dragButton, FILL, FILL)
    Layer(header, title, MIDDLE, MIDDLE, 0, TITLE_LIFT)
    Layer(header, buttons, RIGHT, MIDDLE, 10)
    if listOpen then
        sortButton = MakeButton(controller, TEXTURES .. CommissionOrder.Icon(),
            Changed(CommissionOrder.ToggleChoices))
        sortButton.TooltipTextGCMC = FText(CommissionOrder.Tooltip())
        local way = MakePicture(Load(SORT_ICON .. (CommissionOrder.IsDescending() and "Down" or "Up")), CREAM)
        local pair = MakePlain("/Script/UMG.HorizontalBox")
        NextInLine(pair, InBox(sortButton, BUTTON_SIZE, BUTTON_SIZE), 0)
        NextInLine(pair, InBox(way, SORT_SIZE, SORT_SIZE), 6)
        Layer(header, pair, LEFT, MIDDLE, 10)
    end
    column:AddChildToVerticalBox(InBox(header, nil, HEADER_HEIGHT))
    if not (listOpen and CommissionOrder.IsChoosing()) then return end

    -- The orders to pick from, in a row under the header. The rest are faded, like the game's Auto-Sort.
    local row = MakePlain("/Script/UMG.HorizontalBox")
    for i, choice in ipairs(CommissionOrder.Choices()) do
        local button = MakeButton(controller, TEXTURES .. choice.Icon, Changed(choice.Pick))
        button.TooltipTextGCMC = FText(choice.Tooltip)
        if not choice.Picked then button:SetRenderOpacity(0.5) end
        NextInLine(row, InBox(button, BUTTON_SIZE, BUTTON_SIZE), i > 1 and 6 or 0)
    end
    local slot = column:AddChildToVerticalBox(row)
    slot:SetHorizontalAlignment(LEFT)
    slot:SetPadding({ Left = 10, Top = 0, Right = 0, Bottom = 8 })
end

-- What the bar shrinks to. The game's text piece is only used as something to hold it.
local function MakeSmallButton(controller)
    smallSize = TOGGLE_SIZES[isActive().ToggleSize] or TOGGLE_SIZES.Large
    bar = Make(TEXT_CLASS, controller)
    dragButton = MakeButton(controller, RESERVED_ICON, function()
        if wasDragged then return end
        minimized = false
        rebuild()
    end)
    local pieces = MakePlain("/Script/UMG.Overlay")
    Layer(pieces, MakeBlock(DARK), FILL, FILL)
    Layer(pieces, dragButton, FILL, FILL)
    bar.WidgetTree.RootWidget = InBox(pieces, smallSize, smallSize)
    bar:SetVisibility(ONLY_INSIDE)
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
    local forOre = barPlace == ORE_BOX and commission.Quest.CustomerRequest.RequestType == ORE
    if forOre or EverythingFits(controller, commission.Quest, preview) then
        local tick = InBox(MakePicture(Load(TICK), WHITE), TICK_SIZE, TICK_SIZE)
        NextInLine(line, tick, 8)
        if forOre then
            tick:SetVisibility(HIDDEN)
            table.insert(oreMarks, { Id = commission.Id, RowTick = tick })
        end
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
    bar, barPlace, dragButton, sortButton, grab, clicks, oreMarks = nil, nil, nil, nil, nil, {}, {}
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

-- The ore box is also where you pick an ore to deliver. The game shows that commission itself then,
-- so the bar stays away.
local function IsDeliveringOre(controller)
    local seat = controller.Pawn
    return seat:GetClass():GetFName():ToString() == ORE_BOX and seat.StorageState == DELIVERING_ORE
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

local function IsShared() return isActive().SharedLocation ~= false end

-- Which saved spot to use here: this place's own, or the one they all share. The first time it's
-- shared, it starts from where the bar is now.
local function SpotName(place)
    if not IsShared() then return place end
    spots.Shared = spots.Shared or spots[place]
    return "Shared"
end

-- Moves the bar's top left corner there, but never off the screen. When it's shrunk, the small button
-- goes where the bar's top right corner would be, next to where the - button was.
local function MoveBar(controller, spot)
    local width, height = ScreenSize(controller)
    bar:ForceLayoutPrepass()
    local across = minimized and WIDTH - smallSize or 0
    local mostX = width - (minimized and smallSize or WIDTH)
    local mostY = height - (minimized and smallSize or bar:GetDesiredSize().Y)
    spot = spot or { X = width - WIDTH - EDGE_GAP, Y = height / 6 } -- where it starts: the right side
    local x = math.max(0.0, math.min(spot.X + across, mostX))
    local y = math.max(0.0, math.min(spot.Y, mostY))
    bar:SetPositionInViewport({ X = x, Y = y }, false)
    return { X = x - across, Y = y }
end

-- The bar itself, with everything on it.
local function FillBar(context, controller, place)
    bar = Make(WINDOW_CLASS, controller)
    local _, screenHeight = ScreenSize(controller)
    local column = MakePlain("/Script/UMG.VerticalBox")
    local commissions, held = GetCommissions()
    local worked, preview = pcall(GetPreview)
    if not worked then
        context.Log("Reading the gem or ore didn't work, so there are no ticks: " .. tostring(preview))
        preview = nil
    end
    lastPreview = preview and preview.Name
    AddHeader(column, controller, held)

    if listOpen then
        local list = MakePlain("/Script/UMG.ScrollBox") -- only scrolls if it doesn't fit on the screen
        CommissionOrder.Sort(commissions, function(quest) return MineralWanted(controller, quest) end)
        for _, commission in ipairs(commissions) do
            AddRow(list, controller, commission, preview)
            if commission.Id == openId then AddCard(list, controller, commission, preview) end
        end
        local box = InBox(list)
        box:SetMaxDesiredHeight(screenHeight - HEADER_HEIGHT - 40)
        column:AddChildToVerticalBox(box)
    end

    if place == ORE_BOX then ShowOreMarks(preview and preview.Ore) end

    bar.NamedSlot:SetContent(InBox(column, WIDTH))
end

-- Makes the bar again from scratch, so it always matches what you have and what's open.
-- It fades when it comes or goes, but not when you're just clicking on it. Changing place only fades
-- if each place has its own spot.
local function BuildBar(context)
    local controller = context.Active() and PlayerAtStation()
    if not controller or IsDeliveringOre(controller) then
        RemoveBar(true)
        return
    end
    local place = CurrentPlace(controller)
    local isStaying = IsReal(bar) and (barPlace == place or IsShared())
    local opacity = isStaying and bar:GetRenderOpacity() or 0
    RemoveBar(not isStaying)

    barPlace, lastPreview = place, nil
    if minimized then MakeSmallButton(controller) else FillBar(context, controller, place) end
    bar:SetRenderOpacity(opacity)
    bar:AddToViewport(barLayer)
    bar:SetDesiredSizeInViewport({ X = 0, Y = 0 }) -- zero means as big as it needs to be
    MoveBar(controller, spots[SpotName(place)])
    if opacity < 1 then Fade(bar, 1) end
end

-- Puts Reserve under the gem's info, where tools have Take Out. The game clears that spot whenever
-- it shows another item, so this puts it back each time.
local function UpdateReserveButton()
    if reserveButton and IsReal(reserveButton.Row) then reserveButton.Row:RemoveFromParent() end
    reserveButton = nil
    local gem = openScreen == "GemCase" and ListShown() and openId and PickedGem()
    if not gem then return end

    local page = gemCase.Page_Inventory
    local controller = page:GetOwningPlayer()
    for _, commission in ipairs((GetCommissions())) do
        if commission.Id == openId and EverythingFits(controller, commission.Quest, gem) then
            local isKept = Reservations.Of(openId) == gem.Name
            local made = {}
            page:AddItemFunctionButton_Public(FText(Text(isKept and "Commissions.Unreserve" or "Commissions.Reserve")), false, false, made)
            local buttons = page.VerticalBox_ItemButtons
            reserveButton = {
                Row = buttons:GetChildAt(buttons:GetChildrenCount() - 1),
                Address = made.WBP_Button:GetAddress(),
                Click = Changed(function()
                    if isKept then Reservations.LetGo(commission.Id) else Reservations.Keep(commission.Id, gem.Name) end
                end),
            }
        end
    end
end

-- Puts Reserve above Discard for the ore you've picked, if it fits the open commission.
local function UpdateOreButton()
    local info, ore, quest, isKept
    if IsReal(bar) and barPlace == ORE_BOX and ListShown() and openId then
        local box = bar:GetOwningPlayer().Pawn
        ore, info = box.VoxelWorldCtlCLicked, box["WBP Storage Click Ore"]
        if not (IsReal(ore) and IsReal(info)) then ore = nil end
        for _, commission in ipairs((GetCommissions())) do
            if ore and commission.Id == openId then quest = commission.Quest end
        end
    end
    if quest and quest.CustomerRequest.RequestType == ORE and IdText(ore.Guid) ~= "0,0,0,0" then
        isKept = Reservations.Of(openId) == IdText(ore.Guid)
        if not isKept and not OreFits(quest, CommissionChecks.Read(ore)) then quest = nil end
    else
        quest = nil
    end

    -- The game makes the info again for each ore, so only leave ours if it's still the right one.
    local wanted = quest and table.concat({ openId, IdText(ore.Guid), tostring(isKept), info:GetAddress() }, " ")
    if oreButton and wanted == oreButton.For and IsReal(oreButton.Box) then return end
    if oreButton and IsReal(oreButton.Box) then oreButton.Box:RemoveFromParent() end
    oreButton = nil
    if not wanted then return end

    local commissionId, oreId = openId, IdText(ore.Guid)
    local discard = info.Button_Discard:GetParent() -- so ours is the same size
    local button = Make(BUTTON_CLASS, bar:GetOwningPlayer())
    button.Text = FText(Text(isKept and "Commissions.Unreserve" or "Commissions.Reserve"))
    button.EnableIcon = false
    local box = MakePlain("/Script/UMG.SizeBox", info)
    box:SetWidthOverride(discard.WidthOverride)
    box:SetHeightOverride(discard.HeightOverride)
    box:SetContent(button)
    button.Slot:SetPadding({ Left = 2, Top = 2, Right = 2, Bottom = 2 })

    -- New things can only go at the end, so then put Discard and everything after it back behind ours.
    local buttons = info.VerticalBox_Buttons
    local after = {}
    for i = 0, buttons:GetChildrenCount() - 1 do
        local child = buttons:GetChildAt(i)
        if #after > 0 or child:GetAddress() == discard:GetAddress() then table.insert(after, child) end
    end
    table.insert(after, 1, box)
    for _, child in ipairs(after) do buttons:AddChildToVerticalBox(child):SetHorizontalAlignment(MIDDLE) end
    oreButton = {
        For = wanted,
        Box = box,
        Address = button:GetAddress(),
        Click = Changed(function()
            if isKept then Reservations.LetGo(commissionId) else Reservations.Keep(commissionId, oreId) end
        end),
    }
end

-- Which colour of scroll this gem gets, if any: gold for the commission you're looking at.
local function MarkColour(gemId, currentId)
    for _, commission in ipairs((GetCommissions())) do
        if Reservations.Of(commission.Id) == gemId then return commission.Id == currentId and GOLD or SILVER end
    end
end

-- A picture by itself on the screen. The game's text piece is only used as something to hold it.
local function MakeFloatingPicture(controller, texture, colour, size)
    local holder = Make(TEXT_CLASS, controller)
    holder.WidgetTree.RootWidget = MakePicture(texture, colour, holder)
    holder:SetVisibility(CLICK_THROUGH)
    holder:SetRenderOpacity(0) -- until it's in the right place
    holder:AddToViewport(UNDER_MENUS)
    holder:SetDesiredSizeInViewport({ X = size, Y = size })
    return holder
end

-- Where the top left corner of an ore's square is on the screen, or nil if it can't be seen.
local function SquareCorner(controller, ore)
    if not ore.InStorage or ore.bHidden or not ore.StoragePlane:IsVisible() then return nil end
    local middle, reach = {}, {}
    StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
        :GetComponentBounds(ore.StoragePlane, middle, reach, {})
    middle, reach = middle.Origin or middle, reach.BoxExtent or reach
    local left, top
    for _, x in ipairs({ -1, 1 }) do
        for _, y in ipairs({ -1, 1 }) do
            for _, z in ipairs({ -1, 1 }) do
                local place = { X = middle.X + x * reach.X, Y = middle.Y + y * reach.Y, Z = middle.Z + z * reach.Z }
                local spot = {}
                if not LayoutLibrary():ProjectWorldLocationToWidgetPosition(controller, place, spot, false) then
                    return nil
                end
                spot = spot.ScreenPosition or spot
                left, top = math.min(left or spot.X, spot.X), math.min(top or spot.Y, spot.Y)
            end
        end
    end
    return left, top
end

local function RemoveOreScrolls()
    for _, scroll in ipairs(oreScrolls) do
        if IsReal(scroll.Holder) then scroll.Holder:RemoveFromParent() end
    end
    oreScrolls = {}
end

-- Puts a scroll on each reserved ore: gold for the open commission, or the one you're delivering, and
-- silver for another. The squares
-- move when you zoom, scroll or drag, so the scrolls follow them once a frame, but only at the ore
-- box and only while something is reserved.
local function UpdateOreScrolls()
    RemoveOreScrolls()
    local controller = isActive() and PlayerAtStation()
    if not controller or CurrentPlace(controller) ~= ORE_BOX then return end
    local currentId = ListShown() and openId
    if IsDeliveringOre(controller) then
        currentId = IdOf(FindFirstOf("BP_QuestSubsystem_C").CurrentSelectedQuest)
    end
    local colours, any = {}, false
    for _, commission in ipairs((GetCommissions())) do
        local id = Reservations.Of(commission.Id)
        if id then
            colours[id], any = commission.Id == currentId and GOLD or SILVER, true
        end
    end
    if not any then return end

    local scrolls = {}
    for _, ore in ipairs(FindAllOf("BP_VoxelWorldCtl_C") or {}) do
        local colour = IsReal(ore) and not ore.AsGood and colours[IdText(ore.Guid)]
        if colour then
            local holder = MakeFloatingPicture(controller, Load(RESERVED_ICON), colour, ORE_MARK_SIZE)
            table.insert(scrolls, { Holder = holder, Ore = ore })
            oreScrolls = scrolls -- so they're removed even if a later one goes wrong
        end
    end

    local function Follow()
        if oreScrolls ~= scrolls or #scrolls == 0 then return end -- they've been replaced or removed
        local worked, problem = pcall(function()
            for _, scroll in ipairs(scrolls) do
                if not IsReal(scroll.Holder) then
                    oreScrolls = {}
                    return
                end
                local left, top
                if IsReal(scroll.Ore) then left, top = SquareCorner(controller, scroll.Ore) end
                if left then
                    local spot = { X = left - ORE_MARK_OVERHANG, Y = top - ORE_MARK_OVERHANG }
                    scroll.Holder:SetPositionInViewport(spot, false)
                end
                scroll.Holder:SetRenderOpacity(left and 1 or 0)
            end
        end)
        if not worked then
            note("Following the reserved ores didn't work, so they have no scrolls: " .. tostring(problem))
            pcall(RemoveOreScrolls)
            return
        end
        ExecuteInGameThreadAfterFrames(1, Follow)
    end
    Follow()
end

-- Puts the scroll in the top left of an icon. The game reuses rows for other things, so a scroll
-- that's already there is recoloured, or hidden if there's no colour. Owner is the piece the icon is
-- part of, and gamePieces is how many things the game puts there itself.
local function PutScroll(pieces, owner, gamePieces, colour, size, overhang)
    local count = pieces:GetChildrenCount()
    local mark = count > gamePieces and pieces:GetChildAt(count - 1) or nil
    if not colour then
        if mark then mark:SetVisibility(HIDDEN) end
        return
    end
    if not mark then
        mark = MakePicture(Load(RESERVED_ICON), colour, owner)
        mark:SetDesiredSizeOverride({ X = size, Y = size })
        local slot = pieces:AddChildToOverlay(mark)
        slot:SetHorizontalAlignment(LEFT)
        slot:SetVerticalAlignment(TOP)
        slot:SetPadding({ Left = -overhang, Top = -overhang, Right = 0, Bottom = 0 })
    end
    mark:SetColorAndOpacity(colour)
    mark:SetVisibility(CLICK_THROUGH)
end

-- On a gem in the Gem Case, or in the menu for picking what to deliver.
local function MarkGem(row, colour)
    local icon = row.WBP_GFIcon
    PutScroll(icon.Border:GetParent(), icon, ICON_PIECES, colour, MARK_SIZE, MARK_OVERHANG)
end

local function UpdateMark(row)
    local colour
    if IsReal(bar) then colour = MarkColour(IdText(row.ItemData[ITEM_ID]), ListShown() and openId) end
    MarkGem(row, colour)
end

local function UpdateDeliveryMark(row)
    local colour
    if isActive() then
        local current = IdOf(FindFirstOf("BP_QuestSubsystem_C").CurrentSelectedQuest)
        colour = MarkColour(IdText(row.ItemData[ITEM_ID]), current)
    end
    MarkGem(row, colour)
end

-- On a commission in the game's own list, if something is kept for it.
local function MarkInGameList(row, quest)
    local id = isActive() and IdOf(quest)
    local colour = id and IsReserved(id) and GOLD or nil
    PutScroll(row.Image_Icon:GetParent(), row, LIST_ICON_PIECES, colour, LIST_MARK_SIZE, 0)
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
    minimized = saved.Minimized == true
    openId = saved.OpenCommission
    CommissionOrder.Load(saved)
    Reservations.Load(saved)
    spots = saved.Spots or {}
end

local function Save()
    local lines = {}
    for place, spot in pairs(spots) do
        table.insert(lines, ("        %s = { X = %d, Y = %d },\n"):format(place, spot.X // 1, spot.Y // 1))
    end
    table.sort(lines)
    local file, problem = io.open(SAVE_FILE, "w")
    if not file then error(problem) end
    file:write("-- What's open on the commissions bar, what's reserved, and where it was left in each place.\n",
        "-- Delete this file to start fresh.\n",
        "return {\n",
        ("    ListOpen = %s,\n"):format(listOpen),
        ("    Minimized = %s,\n"):format(minimized),
        CommissionOrder.Saved(),
        openId and ("    OpenCommission = %q,\n"):format(openId) or "",
        Reservations.Saved(),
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
        Attempt("Updating the ore's Reserve button", UpdateOreButton)
        Attempt("Marking reserved gems", UpdateMarks)
        Attempt("Marking reserved ores", UpdateOreScrolls)
    end

    local function BuildSoon()
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, Build)
    end

    note, isActive = context.Log, context.Active

    rebuild = function()
        Attempt("Saving the commissions bar", Save)
        BuildSoon()
    end

    -- Runs once a frame, and only while the mouse is held down on the header or the small button.
    local function FollowMouse()
        local worked = Attempt("Dragging the commissions bar", function()
            if not (grab and IsReal(bar) and IsReal(dragButton)) then return end
            local controller = bar:GetOwningPlayer()
            if dragButton.Button:IsPressed() then
                local mouse = LayoutLibrary():GetMousePositionOnViewport(controller)
                local moved = math.max(math.abs(mouse.X - grab.StartX), math.abs(mouse.Y - grab.StartY))
                wasDragged = wasDragged or moved > DRAG_START
                if wasDragged then
                    grab.Spot = MoveBar(controller, { X = mouse.X - grab.X, Y = mouse.Y - grab.Y })
                end
                ExecuteInGameThreadAfterFrames(1, FollowMouse)
                return
            end
            if grab.Spot then
                spots[grab.SpotName] = grab.Spot
                Attempt("Saving the commissions bar", Save)
            end
            grab = nil
        end)
        if not worked then grab = nil end
    end

    local function OnPress(button)
        if grab or not (IsReal(dragButton) and button:GetAddress() == dragButton:GetAddress()) then return end
        wasDragged = false
        local controller = bar:GetOwningPlayer()
        local mouse = LayoutLibrary():GetMousePositionOnViewport(controller)
        local spotName = SpotName(CurrentPlace(controller))
        local corner = MoveBar(controller, spots[spotName])
        grab = {
            SpotName = spotName,
            X = mouse.X - corner.X, Y = mouse.Y - corner.Y,
            StartX = mouse.X, StartY = mouse.Y,
        }
        ExecuteInGameThreadAfterFrames(1, FollowMouse)
    end

    local function OnClick(button)
        local address = button:GetAddress()
        local click = clicks[address] or reserveButton and reserveButton.Address == address and reserveButton.Click
            or oreButton and oreButton.Address == address and oreButton.Click
        if click then click() end
    end

    local menuIsOpen = false -- the Gem Case or Choose Facet Cut
    local justOpened -- the menu that's opening, until the bar is in front of it
    local menuCount = 0 -- goes up with each one, so an old one can tell it's been replaced
    local screenBehind -- Choose Facet Cut opens over the cutting options, so remember to go back to them

    -- The menu is on a higher layer than the bar, so go one above it.
    local function GoAbove(menu)
        Attempt("Finding the menu's layer", function()
            barLayer = FindFirstOf("GameViewportSubsystem"):GetWidgetSlot(menu).ZOrder + 1
            Build()
        end)
    end

    local function OnMenuOpened(menu)
        if menu.WindowState ~= GEM_CASE and menu.WindowState ~= CHOOSE_CUT then return end
        gemCase = menu.WindowState == GEM_CASE and menu or nil
        menuIsOpen, menuCount = true, menuCount + 1
        screenBehind = openScreen
        openScreen = menu.WindowState == GEM_CASE and "GemCase" or "ChooseFacetCut"
        -- The gem's numbers arrive a moment later, so make the bar again then.
        justOpened = menu
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            if menuIsOpen and IsReal(menu) then GoAbove(menu) end
        end)
    end

    -- The game has just finished opening a menu. It blurs everything behind it right away, so go in
    -- front before the next frame is drawn. It's too early for that while the menu is still being made.
    local function OnMenuReady()
        local menu = justOpened
        justOpened = nil
        if menuIsOpen and IsReal(menu) and menu:IsInViewport() then GoAbove(menu) end
    end

    -- Back to the normal layer, so the pause menu and everything else can cover the bar again. A closed
    -- menu takes a moment to fade away, and would cover the bar while it does, so wait until it's gone.
    -- Runs once a frame, and only until then.
    local function LowerWhenGone(menu)
        local count, began = menuCount, os.clock()
        local function Check()
            if menuCount ~= count then return end -- another one has opened since, or you've changed station
            if IsReal(menu) and menu:IsInViewport() and os.clock() - began < MOST_WAIT then
                ExecuteInGameThreadAfterFrames(1, function() Attempt("Waiting for the menu to close", Check) end)
                return
            end
            barLayer = 0
            Build()
        end
        Check()
    end

    -- Deeds is one of these menus too, so this also catches a commission being abandoned there.
    local function OnMenuClosed(menu)
        gemCase, gemRows = nil, {}
        if menuIsOpen then
            menuIsOpen, openScreen, screenBehind = false, screenBehind, nil
            LowerWhenGone(menu)
        end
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
        if minimized or not IsReal(bar) then return end
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            Attempt("Checking the gem", function()
                local preview = GetPreview()
                if (preview and preview.Name) ~= lastPreview then Build() else UpdateReserveButton() end
            end)
        end)
    end

    -- Moving from one ore to the next stops pointing at the first, then points at the second. So
    -- wait for both, and only change the marks if it ended up on a different ore.
    local checkingOre = false
    local function OnOreChanged()
        if checkingOre or not (ListShown() and IsReal(bar)) then return end
        checkingOre = true
        ExecuteInGameThreadAfterFrames(FRAMES_TO_WAIT, function()
            checkingOre = false
            if not IsReal(bar) or barPlace ~= ORE_BOX then return end
            local worked = Attempt("Checking the ore", function()
                local preview = GetPreview()
                if (preview and preview.Name) == lastPreview then return end
                lastPreview = preview and preview.Name
                ShowOreMarks(preview and preview.Ore)
            end)
            if not worked then
                lastPreview = nil
                Attempt("Hiding the ore's marks", function() ShowOreMarks(nil) end)
            end
            Attempt("Updating the ore's Reserve button", UpdateOreButton)
        end)
    end

    local function OnOrePointedAt(_, ore)
        pointedOre = ore:get()
        OnOreChanged()
    end

    local function OnOreLeft()
        pointedOre = nil
        OnOreChanged()
    end

    -- The game fills in a row whenever it scrolls into view.
    local function OnRowFilled(page, rowParam)
        if page.WindowState == DELIVER then UpdateDeliveryMark(rowParam:get()) end
        if page.WindowState ~= GEM_CASE then return end
        local row = rowParam:get()
        gemRows[row:GetAddress()] = row
        UpdateMark(row)
    end

    local function OnListRowFilled(row, quest)
        MarkInGameList(row, quest:get())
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

    -- The quests are saved and loaded along with everything else in the game.
    local function OnGameSaved()
        Reservations.OnGameSaved()
        Attempt("Saving the commissions bar", Save)
        context.Log("The game saved, so what's reserved is kept.")
    end

    local function OnGameLoaded()
        Reservations.OnGameLoaded()
        BuildSoon()
        context.Log("A save was loaded, so what's reserved is back to the last save.")
    end

    local function Connect()
        Attempt("Following the game's menus", function()
            Follow(QUESTS_CLASS, "SaveGame", OnGameSaved)
            Follow(QUESTS_CLASS, "LoadGame", OnGameLoaded)
            Follow(BUTTON_CLASS, CLICK_FUNCTION, OnClick)
            Follow(BUTTON_CLASS, PRESS_FUNCTION, OnPress)
            Follow(CUTTING_OPTIONS_CLASS, "Construct", OnCuttingOptionsOpened)
            Follow(CUTTING_OPTIONS_CLASS, "CustomDestroy", OnCuttingOptionsClosed)
            Follow(CUTTING_OPTIONS_CLASS, "Update", OnPreviewChanged)
            Follow(CUTTING_OPTIONS_CLASS, "UpdateEstimate", OnPreviewChanged)
            Follow(ITEM_PAGE_CLASS, "ItemLine_Click", OnPreviewChanged)
            Follow(ITEM_PAGE_CLASS, "ShowItem3D", OnPreviewChanged)
            Follow(ITEM_PAGE_CLASS, "BindVirtualRow", OnRowFilled)
            if not IsReal(StaticFindObject(GAME_ROW_CLASS)) then LoadAsset(GAME_ROW_CLASS:match("^[^.]+")) end
            Follow(GAME_ROW_CLASS, "Init", OnListRowFilled)
            Follow(ORE_BOX_CLASS, "ShowHoverInfo", OnOrePointedAt)
            Follow(ORE_BOX_CLASS, "HideHoverInfo", OnOreLeft)
            Follow(ORE_BOX_CLASS, "LMBReleased", OnOreChanged) -- this is when it's picked
            Follow(ORE_BOX_CLASS, "ClearClick", OnOreChanged)
            Follow(ORE_BOX_CLASS, "InteractParentEvent", BuildSoon) -- opening it, to deliver or not
            Follow(ORE_BOX_CLASS, "SetStoragePlaneStyle_DeliverRequest", BuildSoon)
            Follow(MENU_CLASS, "Construct", OnMenuOpened)
            Follow(CONTROLLER_CLASS, "OpenCharacterWindow", OnMenuReady)
            Follow(MENU_CLASS, "CustomDestroy", OnMenuClosed)
        end)
        openScreen, screenBehind, barLayer, gemCase, gemRows = nil, nil, 0, nil, {}
        menuIsOpen, menuCount, justOpened = false, menuCount + 1, nil
        pointedOre = nil
        BuildSoon()
    end

    -- The game's buttons only hear left clicks, so this checks if the mouse is on the sort button.
    local function OnRightClick()
        Attempt("Flipping the order", function()
            if not (IsReal(sortButton) and sortButton.Button:IsHovered()) then return end
            CommissionOrder.Flip()
            rebuild()
        end)
    end

    LoadSaved()
    RegisterKeyBind(Key.RIGHT_MOUSE_BUTTON, function()
        if sortButton then ExecuteInGameThread(OnRightClick) end
    end)

    -- The game does this when a save loads, and when you sit down at or leave a station.
    RegisterHook("/Script/Engine.PlayerController:ClientRestart", Connect)
    ExecuteInGameThread(Connect)

    CommissionsBar.OnSettingsChanged = BuildSoon
end

return CommissionsBar

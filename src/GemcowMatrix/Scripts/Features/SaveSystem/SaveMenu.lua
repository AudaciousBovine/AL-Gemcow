--[[
    Save Menu
    Our own Load Game screen, from the main menu and the pause menu. First there's a card for each playthrough, and
    clicking one opens its page with all of its saves (see PlaythroughPage). From the pause menu it starts on the page
    of the one you're playing. SaveLoader does the loading.

    The game's Load Game window stays open behind it, where it can't be seen, since that's what Escape closes. If ours
    ever fails, the game's shows again. It also does while the save system or Gemcow Menus is off.

    SaveMenu.AddBehind(fade) is for a menu that this can open over. Fade(isSeen) fades it out and back in, and does
    nothing if it isn't on the screen.
]]

local EscapeGuard = require("Framework.EscapeGuard")
local Follow = require("Framework.Follow")
local OverGame = require("Framework.OverGame")
local OwnButton = require("Framework.OwnButton")
local OwnQuestion = require("Framework.OwnQuestion")
local OwnScreen = require("Framework.OwnScreen")
local OwnScroll = require("Framework.OwnScroll")
local Panel = require("Framework.Panel")
local Pieces = require("Framework.Pieces")
local Place = require("Framework.Place")
local PlaythroughCard = require("Features.SaveCard.PlaythroughCard")
local PlaythroughPage = require("Features.SaveSystem.PlaythroughPage")
local ReturnButton = require("Framework.ReturnButton")
local RunInfo = require("Features.SaveCard.RunInfo")
local SaveDeleter = require("Features.SaveSystem.SaveDeleter")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local SaveKeeper = require("Features.SaveSystem.SaveKeeper")
local SaveLoader = require("Features.SaveSystem.SaveLoader")
local SaveLook = require("Features.SaveCard.SaveLook")
local SaveNotes = require("Features.SaveSystem.SaveNotes")
local SaveQuestions = require("Features.SaveSystem.SaveQuestions")
local ScrollAnywhere = require("Framework.ScrollAnywhere")
local State = require("Framework.State.State")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text
local WhenGone = require("Framework.WhenGone")

local SaveMenu = {}

local STARTER = "/Game/AGCMC/MenuAndSetting/BP_MenuSubsystem.BP_MenuSubsystem_C"
local OPENS = "ButtonClicked_LoadSave" -- what both menus run
local LAYER = 12 -- the same as the game's window
local SHADE = { R = 0.0, G = 0.0, B = 0.0, A = 0.5 } -- the same as behind a question
local OK_ICON = "Talent_灵巧手腕_OK"

-- Everything goes on one piece in the middle of the screen, which shrinks to fit on a narrow one.
local SPACE, CARD, SQUARE = Style.Space, Style.PlaythroughCard, Style.Button.Square
local WIDTH, PAGE_HEIGHT = PlaythroughPage.WIDTH, 760
local PAGE_TOP = Panel.TITLE_HEIGHT + SPACE.Medium
local HEIGHT = PAGE_TOP + PAGE_HEIGHT + SPACE.Large + SQUARE.Height
local ACROSS, GAP = 2, SPACE.Large -- how many cards are beside each other
local DOWN = SPACE.Small -- between rows, so the top of the fourth shows there are more
local LIST_WIDTH = CARD.Width * ACROSS + GAP * (ACROSS - 1)
local LIST_LEFT = (WIDTH - LIST_WIDTH) / 2

local attempt, log, isActive
local behind = {} -- the menus' fades
local open -- our screen and what's on it, and the game's window it's over
local notice -- a window that says it didn't work

local function FadeBehind(isSeen)
    for _, fade in ipairs(behind) do attempt("Fading the menu behind", function() fade(isSeen) end) end
end

-- Only ours. The menu behind stays hidden if a save is loading, since that goes away too.
local function TakeDown(isLoading)
    local mine = open
    open = nil
    if not mine then return end
    if mine.Question then mine.Question:Close() end
    mine.Screen:Close()
    if not isLoading then FadeBehind(true) end
end

local function Close()
    local window = open and open.Over:Window()
    TakeDown()
    if window and window:IsInViewport() then window:Esc_Handle() end
end

local function GiveBack()
    local mine = open
    TakeDown()
    if mine then mine.Over:Show() end
end

local Run -- everything goes through this, and if something doesn't work, the game's own Load Game comes back

-- Escape only closes the whole screen from the list of playthroughs.
local function HoldEscape() open.Guard:Block(open.Page ~= nil or open.Question ~= nil) end

local function SetButtons(...)
    local all = { open, ... }
    for _, button in ipairs(open.Page and open.Page.Buttons or open.Cards) do all[#all + 1] = button end
    OwnButton.Replace(open.Buttons, all)
end

local function Say(player, words)
    if notice then notice:Close() end
    notice = OwnQuestion.Ask(player, { Layer = LAYER + 1, Words = words, NoWords = Text("Backup.OK"),
        NoIcon = OK_ICON, OnNo = function() notice = nil end }, attempt)
end

local function Load(playthrough, note)
    local player = open.Player
    if attempt("Loading " .. note.Folder, function() SaveLoader.Load(playthrough.Name, note) end) then
        return TakeDown(true)
    end
    Close()
    Say(player, Text("Saves.CantLoad"))
end

local function StopAsking()
    if open.Question then open.Question:Close() end
    open.Question = nil
    HoldEscape()
end

-- Question is one from SaveQuestions, and name is for one that needs it.
local function Ask(question, onYes, name)
    open.Question = question({ Player = open.Player, Layer = LAYER + 1, OnNo = StopAsking, OnYes = function()
        StopAsking()
        onYes()
    end }, attempt, name)
    HoldEscape()
end

local function AskToLoad(playthrough, note)
    if State.Place() == "Main Menu" then return Load(playthrough, note) end
    Ask(SaveQuestions.Load, function() Load(playthrough, note) end)
end

local function AskToDelete(playthrough, note, name)
    Ask(SaveQuestions.Delete, function()
        if not attempt("Deleting " .. note.Folder, function() SaveDeleter.Delete(playthrough.Name, note, log) end) then
            return Say(open.Player, Text("Saves.CantDelete"))
        end
        log("Deleted " .. note.Folder .. ".")
        open.Page:Forget(note)
        SetButtons(open.Return, open.Page)
    end, name)
end

local function ShowList(isShown)
    open.List:SetVisibility(isShown and Pieces.ONLY_INSIDE or Pieces.HIDDEN)
    open.Wheel:Use(isShown) -- the lists on a page only scroll while you point at them
end

local FillList -- needs OpenPage, which is further down

local function BackToList()
    if open.IsRenamed then FillList(open.Screen:Holder()) end
    open.Page, open.IsRenamed = nil, nil
    open.PageSpace:ClearChildren()
    ShowList(true)
    SetButtons(open.Return)
    HoldEscape()
end

-- X and Y are where its card is on the list.
local function OpenPage(playthrough, x, y)
    ShowList(false)
    open.Page = PlaythroughPage.New(open.Screen:Holder(), open.PageSpace, playthrough, { Height = PAGE_HEIGHT,
        From = { X = x, Y = y - open.List:GetScrollOffset() }, Attempt = attempt, Log = log,
        OnRenamed = function() open.IsRenamed = true end,
        IsAsking = function() return not open or open.Question ~= nil end, -- it's still there while it fades out
        OnDelete = function(note, name)
            Run("Asking to delete a save", function() AskToDelete(playthrough, note, name) end)
        end,
        OnLoad = function(note) Run("Asking to load a save", function() AskToLoad(playthrough, note) end) end })
    SetButtons(open.Return, open.Page)
    HoldEscape()
end

-- In the middle from top to bottom, if there are too few to fill it.
function FillList(owner)
    local playthroughs = open.Playthroughs
    local rows = math.ceil(#playthroughs / ACROSS)
    local tall = rows * CARD.Height + (rows - 1) * DOWN
    local above = math.max(0, (PAGE_HEIGHT - tall) // 2)
    local space = Pieces.Plain("CanvasPanel", owner)
    open.List:ClearChildren()
    open.Cards, open.Openers = {}, {}
    space:SetVisibility(Pieces.ONLY_INSIDE)
    open.List:AddChild(Pieces.InBox(owner, space, LIST_WIDTH, above + tall))
    for i, playthrough in ipairs(playthroughs) do
        local isAlone = i == #playthroughs and i % ACROSS == 1 -- the last one, with none beside it
        local x = isAlone and (LIST_WIDTH - CARD.Width) / 2 or (i - 1) % ACROSS * (CARD.Width + GAP)
        local y = above + (i - 1) // ACROSS * (CARD.Height + DOWN)
        local save = SaveLook.Of(owner, playthrough.Name, playthrough.Main, log)
        local function Opener() OpenPage(playthrough, LIST_LEFT + x, y) end
        local piece, button, name = PlaythroughCard.New(owner, save, function()
            Run("Opening a playthrough", Opener)
        end)
        open.Openers[playthrough.Name] = Opener
        Place.At(space, piece, x, y, CARD.Width, CARD.Height)
        open.Cards[#open.Cards + 1] = button
        open.Cards[#open.Cards + 1] = { Look = function(_, seconds) -- never clicked itself
            name:Look(seconds, button.IsOver)
            return false
        end }
    end
end

local function Return()
    if open.Page then return BackToList() end
    Close()
end

-- What moves it along each frame, and notices Escape and the wheel. It's on the list for OwnButton.Watch, but is never
-- clicked.
local function Look()
    if open then open.Wheel:Look() end
    if not (open and open.Guard.IsBlocked and open.Guard:WasPressed()) then return false end
    if open.Question then StopAsking() elseif not open.Page:Cancel() then BackToList() end
    return false
end

local function Draw(playthroughs)
    local owner = open.Screen:Holder()
    open.Screen:Cover(SHADE)
    open.List = OwnScroll.Make(owner)
    open.Wheel = ScrollAnywhere.New(owner, open.Screen.Canvas, open.List)
    local stage = open.Screen:Stage(WIDTH, HEIGHT)
    local title = Panel.Title(owner, Text("MainMenu.LoadGame"))
    title:SetVisibility(Pieces.CLICK_THROUGH) -- the wheel too
    Place.At(stage, title, LIST_LEFT, 0, LIST_WIDTH, Panel.TITLE_HEIGHT)
    open.PageSpace = Pieces.Plain("CanvasPanel", owner)
    open.PageSpace:SetVisibility(Pieces.ONLY_INSIDE)
    Place.At(stage, open.List, LIST_LEFT, PAGE_TOP, LIST_WIDTH + OwnScroll.WIDTH, PAGE_HEIGHT)
    Place.At(stage, open.PageSpace, 0, PAGE_TOP, WIDTH, PAGE_HEIGHT)
    open.Playthroughs = playthroughs
    FillList(owner)
    open.Return = ReturnButton(owner, Text("Saves.Return"), function() Run("Going back", Return) end)
    -- In line with the tarot cards, since the edge of what's behind them is faded.
    Place.At(stage, open.Return.Piece, LIST_LEFT + CARD.Edge, HEIGHT - SQUARE.Height, SQUARE.Width, SQUARE.Height)
end

-- While you're playing, it starts on that playthrough's page, the same as if you'd clicked its card.
local function OpenCurrent()
    if State.Place() == "Main Menu" then return end
    local opener = open.Openers[RunInfo.Playthrough()]
    if opener then opener() end
end

local function Show(window)
    local started = os.clock()
    local playthroughs = SaveFiles.Safely(function()
        SaveKeeper.CatchUp()
        return SaveNotes.Playthroughs()
    end)
    if #playthroughs == 0 then return end
    local player, over = window:GetOwningPlayer(), OverGame.New(window)
    TakeDown()
    open = { Over = over, Player = player, Screen = OwnScreen.New(player, LAYER), Buttons = {}, Cards = {},
        Look = Look }
    Run("Showing Load Game", function()
        open.Guard = EscapeGuard.New(open.Screen:Holder(), open.Screen.Canvas, over.Path)
        Draw(playthroughs)
        SetButtons(open.Return)
        OpenCurrent()
        over:Hide(window, Pieces.VISIBLE)
        FadeBehind(false)
        OwnButton.Watch(open.Screen:Holder(), open.Buttons, player, attempt, GiveBack)
        WhenGone(window, function() -- Escape closes it
            if open and open.Over == over then TakeDown() end
        end)
        log(("Showing Load Game took %.0f ms."):format((os.clock() - started) * 1000))
    end)
end

local function OnOpens(starter)
    if SaveLoader.IsLoading() or not isActive() or not SaveKeeper.IsReady() then return end
    local window = starter.WBP_SaveWindow
    if Pieces.IsReal(window) and window:IsInViewport() then Show(window) end -- the button also closes it
end

function SaveMenu.AddBehind(fade) behind[#behind + 1] = fade end

function SaveMenu.Start(context)
    attempt, log, isActive = context.Attempt, context.Log, context.Active
    Run = OverGame.Runner("Load Game", GiveBack, attempt, log)
    State.Follow(function()
        if State.Place() == "Main Menu" or State.IsIn("Pause Menu") then return end
        TakeDown(true)
        if notice then notice:Close() end
        notice = nil
    end)
    ExecuteInGameThread(function()
        attempt("Following Load Game", function()
            Pieces.Class(STARTER) -- so it's loaded, since it can't be followed until then
            Follow(STARTER, OPENS, OnOpens, attempt)
        end)
    end)
end

return SaveMenu

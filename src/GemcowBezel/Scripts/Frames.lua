--[[
    Frames
    Puts one of the game's own windows on the screen, with words inside.
]]

local Dragging = require("Dragging")
local Look = require("Look")
local Pieces = require("Pieces")

local Frames = {}

local IsReal = Pieces.IsReal
local LAYER = 10 -- the game's menus are on 2
local WINDOW_STYLES = { Dark = 0, Copper = 1 } -- the game's own numbers. The rest are put together here.

-- Pictures the game puts behind its own names, bright in the middle and dark at the edges.
local GLOWS = {
    Soft = "/Game/AGCMC/UIMisc/Texture/T_GFCenterGradient", -- gem names
    Bright = "/Game/AGCMC/UIMisc/Texture/T_GFWindow_CenterGradient", -- commissions
}

-- How far the backing stays from the edges, so it meets the lines without covering them.
local EDGES = {
    Dark = { Left = 0, Top = 0, Right = 0, Bottom = 3 },
    Copper = { Left = 17, Top = 7, Right = 17, Bottom = 17 },
    Panel = { Left = 8, Top = 8, Right = 8, Bottom = 8 },
    Upgrade = { Left = 8, Top = 8, Right = 8, Bottom = 8 },
    Button = { Left = 6, Top = 6, Right = 6, Bottom = 6 },
    Speech = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
    None = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
}

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local CLEAR = { R = 0.0, G = 0.0, B = 0.0, A = 0.0 }
local SPEECH_BLACK = { R = 0.0, G = 0.0, B = 0.0, A = 0.85 } -- these four are the game's own
local TAIL_SIZE = 60
local LINE_COLOUR = { R = 1.0, G = 0.847, B = 0.533, A = 0.5 }
local DIAMOND_COLOUR = { R = 0.706, G = 0.58, B = 0.478, A = 1.0 }
local TAIL_ACROSS, TAIL_OVERLAP = 30, 8
local DIAMOND_SIZE, DIAMOND_EDGE, DIAMOND_ROOM = 23, 25, 40
local LINE_WIDTH, LINE_HEIGHT, LINE_GAP = 100, 20, 14 -- at the game's title size
local TITLE_SIZE = 25

local MIDDLE_OF_IT = { X = 0.5, Y = 0.5 }

-- Mostly the game's own colours, with where they're from. "Game" isn't here, since that one leaves the
-- text's own colour alone.
local COLOURS = {
    Black = { R = 0.0, G = 0.0, B = 0.0, A = 1.0 }, -- only for behind the words
    White = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 },
    Cream = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 }, -- commission icons
    Parchment = { R = 0.749, G = 0.681, B = 0.584, A = 1.0 }, -- commission descriptions
    Gold = { R = 1.0, G = 0.62, B = 0.2, A = 1.0 }, -- the Commissions Bar's reserved gems
    Ochre = { R = 0.44, G = 0.29, B = 0.042, A = 1.0 }, -- ore commissions, measured from a screenshot
    Bronze = { R = 0.439, G = 0.31, B = 0.2, A = 1.0 }, -- button icons
    Copper = { R = 0.72, G = 0.3, B = 0.13, A = 1.0 },
    Muted = { R = 0.294, G = 0.237, B = 0.16, A = 1.0 }, -- small headings
    Silver = { R = 0.6, G = 0.65, B = 0.7, A = 1.0 },
    Red = { R = 1.0, G = 0.18, B = 0.12, A = 1.0 }, -- the severe awareness flash
    Crimson = { R = 0.78, G = 0.0, B = 0.055, A = 1.0 }, -- the last awareness level
    Orange = { R = 1.0, G = 0.115, B = 0.0, A = 1.0 }, -- awareness going up
    BrightGreen = { R = 0.25, G = 0.9, B = 0.32, A = 1.0 }, -- ticks
    Green = { R = 0.036, G = 0.26, B = 0.108, A = 1.0 }, -- commission cards
    Jade = { R = 0.0, G = 0.707, B = 0.308, A = 1.0 }, -- ability and license upgrades
    Aqua = { R = 0.0, G = 1.0, B = 0.846, A = 1.0 }, -- what a buyer wants
    Blue = { R = 0.0, G = 0.35, B = 0.718, A = 1.0 }, -- the corruption detector
    Periwinkle = { R = 0.225, G = 0.338, B = 1.0, A = 1.0 }, -- auctions
    Violet = { R = 0.199, G = 0.167, B = 0.594, A = 1.0 }, -- the head loupe
}

-- The game's numbers for gem quality. It works these colours out itself, so they're asked for once.
local GAME_LIBRARY = "/Game/AGCMC/Misc/FunctionLibraryGCMC.Default__FunctionLibraryGCMC_C"
local QUALITIES = { Coarse = 1, Common = 2, Fine = 3, Superior = 4, Perfect = 5, Peerless = 6 }

local log
local frame, box, backing, backingSlot, words, handle, player
local canDrag = false

-- Nil means the text's own colour.
function Frames.Colour(name, controller)
    if QUALITIES[name] and COLOURS[name] == nil then
        COLOURS[name] = false -- so one that can't be read is only tried once
        local ok, problem = pcall(function()
            local colour = Pieces.Class(GAME_LIBRARY):GetMineralQualityColor(QUALITIES[name], controller)
            COLOURS[name] = { R = colour.R, G = colour.G, B = colour.B, A = 1.0 }
            log(("%s quality is R %.3f, G %.3f, B %.3f."):format(name, colour.R, colour.G, colour.B))
        end)
        if not ok then
            COLOURS[name] = false
            log("Reading the " .. name .. " quality colour didn't work: " .. tostring(problem))
        end
    end
    return COLOURS[name] or nil
end

function Frames.Start(writeLog) log = writeLog end

function Frames.AreShown() return IsReal(frame) and frame:IsInViewport() end

function Frames.Hide()
    if IsReal(frame) then frame:RemoveFromParent() end
    frame, box, backing, backingSlot, words, handle, player = nil, nil, nil, nil, nil, nil, nil
end

-- Everything that can change without making the frame again.
function Frames.Update()
    if not Frames.AreShown() then return end
    local look = Look.Now
    if look.AutoSize then
        box:ClearWidthOverride()
        box:ClearHeightOverride()
    else
        box:SetWidthOverride(look.Width)
        box:SetHeightOverride(look.Height)
    end
    local space = look.AutoSize and look.Padding or 0
    local sides = space + (look.AutoSize and look.Style == "Upgrade" and DIAMOND_ROOM or 0)
    words:SetPadding({ Left = sides, Top = space, Right = sides, Bottom = space })
    backing:SetColorAndOpacity(Frames.Colour(look.BackColour, player) or COLOURS.Black)
    backing:SetRenderOpacity(look.Backing / 100)
    backingSlot:SetPadding(EDGES[look.Style])
    frame:SetRenderOpacity(look.Opacity / 100)
    if WINDOW_STYLES[look.Style] then frame:SetWindowStyle(WINDOW_STYLES[look.Style]) end
    frame.Image_Rec:SetVisibility(look.Ornament and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
    frame:SetVisibility(canDrag and Pieces.ONLY_INSIDE or Pieces.CLICK_THROUGH)
    look.X, look.Y = Dragging.Place(frame, player, MIDDLE_OF_IT, look.X, look.Y)
end

-- The frame can only be dragged while the settings window is open. The rest of the time, clicks go
-- through it to the game.
function Frames.LetDrag(allowed)
    canDrag = allowed
    Frames.Update()
end

-- If that was the frame's handle, starts dragging it.
function Frames.OnPress(button, attempt)
    if not (canDrag and Frames.AreShown() and button:GetAddress() == handle:GetAddress()) then return end
    Dragging.Start(frame, player, handle, MIDDLE_OF_IT, Look.Now.X, Look.Now.Y,
        function(x, y) Look.Now.X, Look.Now.Y = x, y end, Look.Save, attempt)
end

-- How big the inside of the frame is right now, to the nearest step.
function Frames.Size(step)
    box:ForceLayoutPrepass()
    local size = box:GetDesiredSize()
    return math.floor(size.X / step + 0.5) * step, math.floor(size.Y / step + 0.5) * step
end

-- Hides the game's window, so only what's put on it shows.
local function ClearWindow(window)
    window["Border Brush Color"] = CLEAR
    window.Border_44:SetBrushColor(CLEAR)
    window.BackgroundBlur_37:SetVisibility(Pieces.HIDDEN)
end

-- What goes behind the backing.
local function AddBase(inside, window, controller, style)
    if style == "Button" then
        local button = Pieces.Button(controller)
        button:SetVisibility(Pieces.CLICK_THROUGH)
        Pieces.Layer(inside, Pieces.InBox(window, button, 1, 1), Pieces.FILL, Pieces.FILL)
    elseif style == "Speech" then
        Pieces.Layer(inside, Pieces.Block(window, SPEECH_BLACK), Pieces.FILL, Pieces.FILL)
        local tail = Pieces.Picture(window, TEXTURES .. "T_BubbleEnd", SPEECH_BLACK)
        tail:SetRenderTranslation({ X = TAIL_ACROSS, Y = TAIL_SIZE - TAIL_OVERLAP }) -- hangs off the bottom
        Pieces.Layer(inside, Pieces.InBox(window, tail, TAIL_SIZE, TAIL_SIZE), Pieces.LEFT, Pieces.DOWN)
    end
end

-- What goes over it.
local function AddLines(inside, window, controller, style)
    if style ~= "Panel" and style ~= "Upgrade" then return end
    Pieces.Layer(inside, Pieces.Notched(controller), Pieces.FILL, Pieces.FILL)
    if style ~= "Upgrade" then return end
    for _, side in ipairs({ Pieces.LEFT, Pieces.RIGHT }) do
        local diamond = Pieces.Picture(window, TEXTURES .. "GFWindow_Rec2", DIAMOND_COLOUR)
        Pieces.Layer(inside, Pieces.InBox(window, diamond, DIAMOND_SIZE, DIAMOND_SIZE), side, Pieces.MIDDLE,
            { Left = DIAMOND_EDGE, Right = DIAMOND_EDGE })
    end
end

-- The words by themselves, or with a title line on each side. The lines grow with the words.
local function WithTitleLines(text, window, look)
    if not look.TitleLines then return text end
    local scale = look.FontSize / TITLE_SIZE
    local row = Pieces.Plain("HorizontalBox", window)
    local function Add(content, gap)
        local slot = row:AddChildToHorizontalBox(content)
        slot:SetVerticalAlignment(Pieces.MIDDLE)
        slot:SetPadding({ Left = gap, Top = 0, Right = gap, Bottom = 0 })
    end
    local function Line(angle)
        local line = Pieces.Picture(window, TEXTURES .. "T_GCMCTitleDeco", LINE_COLOUR)
        line:SetRenderTransformAngle(angle)
        return Pieces.InBox(window, line, LINE_WIDTH * scale, LINE_HEIGHT * scale)
    end
    Add(Line(0), 0)
    Add(text, LINE_GAP * scale)
    Add(Line(180), 0)
    return row
end

function Frames.Show(controller)
    Frames.Hide()
    local look = Look.Now
    local window = Pieces.Window(controller)
    window.ShowRec = look.Ornament

    local inside = Pieces.Plain("Overlay", window)
    AddBase(inside, window, controller, look.Style)
    backing = Pieces.Block(window, COLOURS.Black)
    if GLOWS[look.Glow] then backing:SetBrushFromTexture(Pieces.Load(GLOWS[look.Glow]), false) end
    backingSlot = Pieces.Layer(inside, backing, Pieces.FILL, Pieces.FILL)
    AddLines(inside, window, controller, look.Style)
    local text = Pieces.Text(controller, look.Text, Look.TextStyle() or "M", Frames.Colour(look.TextColour, controller))
    words = Pieces.Layer(inside, WithTitleLines(text, window, look), Pieces.MIDDLE, Pieces.MIDDLE)
    local grip
    grip, handle = Pieces.Handle(controller, window)
    Pieces.Layer(inside, grip, Pieces.FILL, Pieces.FILL)
    box = Pieces.InBox(window, inside)
    box:SetMinDesiredWidth(Look.LIMITS.Width[1])
    box:SetMinDesiredHeight(Look.LIMITS.Height[1])
    window.NamedSlot:SetContent(box)

    window:AddToViewport(LAYER)
    frame, player = window, controller
    if not WINDOW_STYLES[look.Style] then ClearWindow(window) end -- the game sets it again when it shows
    if not Look.TextStyle() then
        local ok, problem = pcall(Pieces.ChangeFontSize, text, look.FontSize)
        if not ok then log("Changing the font size didn't work: " .. tostring(problem)) end
    end
    Frames.Update()
end

return Frames

--[[
    Own Button
    A button that's all ours, drawn to look like the ones on the main menu. It's put together from the engine's plain
    pieces, so nothing changes if the game changes its own buttons. Only the pictures, font and sound are the game's.

    - OwnButton.Make(owner, look) is one button. Look has its Words, an Icon if it has one (a picture's path, or one
      that's already loaded), OnClick, Small for the smaller kind along the bottom of the main menu, and Left to
      put it all at the left side. Then the words line up with each other, with or without an icon. Framed is the
      kind in windows, with a line all around it, and its Width is the smallest it can be.
    - button:Fit() makes a framed one wider if its words need it, and gives back how wide it is. Only works once it's
      on the screen.
    - button.Piece is what goes on the screen. button:Enable(false) greys it out, and button:Enable(true) undoes that.
    - OwnButton.Watch(owner, buttons, player, attempt, onProblem) lights them up and notices clicks, for as long as the
      owner is on the screen. Start it once the owner is there. The engine can't tell a script that a plain button was
      clicked, so this looks once a frame, and stops by itself when the owner is gone. The list can be changed while
      it's going. If looking goes wrong it stops for good, and runs onProblem if there is one.
]]

local Pieces = require("Framework.Pieces")

local OwnButton = {}
OwnButton.__index = OwnButton

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local BACKGROUND, GLOW, LINE = TEXTURES .. "T_GFGradient_Black_Center", TEXTURES .. "T_GFSelected",
    TEXTURES .. "T_GFWindow_Line"
local CLICK_SOUND, VOLUME = "/Game/AGCMC/Audio/SoundWave/UI/SW_UIButton_Click", 0.3
local SOUNDS = "/Script/Engine.Default__GameplayStatics"

-- These are the real sizes on the screen, the same as in Bezel. The game draws its own menu bigger, then shrinks it.
local BIG = { Width = 360, Height = 60, Icon = 48, Font = "M", HasLine = true }
local SMALL = { Width = 300, Height = 48, Icon = 40, Font = "M" }
local FRAMED = { Height = 48, Icon = 32, Font = "M" }
local FRAMED_EDGE, STEP = 12, 4 -- the least space beside the words, and widths are a multiple of the step
local ICON_GAP, LINE_HEIGHT, LEFT_EDGE = 8, 2, 20
local GLOW_EDGES = { Left = 4, Top = 4, Right = 4, Bottom = 4 }
local FADE = 0.15 -- seconds for the glow to go away
local function White(opacity) return { R = 1.0, G = 1.0, B = 1.0, A = opacity } end
local GLOW_COLOUR, PRESSED_COLOUR = White(0.6), White(1.0) -- the game doesn't show a press, so that one's ours
local TEXT_COLOUR = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 }
local ICON_COLOUR = { R = 1.0, G = 0.8306, B = 0.590163, A = 1.0 }
local GREY = { R = 0.089583, G = 0.080249, B = 0.067001, A = 1.0 }

local function Colour(colour) return { SpecifiedColor = colour, ColorUseRule = 0 } end

local function MakeWords(owner, words, size)
    local text = Pieces.Plain("TextBlock", owner)
    Pieces.UseOurFont(text, size)
    text:SetText(FText(words))
    text:SetColorAndOpacity(Colour(TEXT_COLOUR))
    return text
end

function OwnButton.Make(owner, look)
    local size = look.Framed and FRAMED or look.Small and SMALL or BIG
    local self = setmetatable({ OnClick = look.OnClick, IsOn = true, Light = 0 }, OwnButton)
    local layers, line = Pieces.Plain("Overlay", owner), Pieces.Plain("HorizontalBox", owner)
    self.Words = MakeWords(owner, look.Words, size.Font)
    if look.Icon then
        self.Icon = Pieces.Picture(owner, look.Icon, ICON_COLOUR)
        Pieces.NextInLine(line, Pieces.InBox(owner, self.Icon, size.Icon, size.Icon), 0)
    end
    local iconRoom = look.Left and not look.Icon and size.Icon or 0
    Pieces.NextInLine(line, self.Words, (look.Icon or look.Left) and iconRoom + ICON_GAP or 0)
    self.Glow = Pieces.Picture(owner, GLOW, GLOW_COLOUR)
    self.Glow:SetRenderOpacity(0.0)

    -- See-through and on top, so it gets the mouse anywhere on it. Not for the keyboard, or Space would press it too.
    self.Button = Pieces.Plain("Button", owner)
    self.Button.IsFocusable = false
    self.Button:SetBackgroundColor(White(0.0))

    local back = look.Framed and Pieces.Frame(owner) or Pieces.Picture(owner, BACKGROUND, White(0.7))
    Pieces.Layer(layers, back, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(layers, self.Glow, Pieces.FILL, Pieces.FILL, GLOW_EDGES)
    Pieces.Layer(layers, line, look.Left and Pieces.LEFT or Pieces.MIDDLE, Pieces.MIDDLE,
        { Left = look.Left and LEFT_EDGE or 0 })
    if size.HasLine then
        Pieces.Layer(layers, Pieces.InBox(owner, Pieces.Picture(owner, LINE, White(0.5)), nil, LINE_HEIGHT),
            Pieces.FILL, Pieces.UP)
    end
    Pieces.Layer(layers, self.Button, Pieces.FILL, Pieces.FILL)
    self.Line, self.Width = line, look.Width or size.Width
    self.Piece = Pieces.InBox(owner, layers, self.Width, size.Height)
    return self
end

function OwnButton:Fit()
    self.Line:ForceLayoutPrepass() -- so the engine works out its size now
    local needs = self.Line:GetDesiredSize().X + FRAMED_EDGE * 2
    if needs > self.Width then
        self.Width = math.ceil(needs / STEP) * STEP
        self.Piece:SetWidthOverride(self.Width)
    end
    return self.Width
end

function OwnButton:Enable(isOn)
    self.IsOn = isOn
    self.Words:SetColorAndOpacity(Colour(isOn and TEXT_COLOUR or GREY))
    if self.Icon then self.Icon:SetColorAndOpacity(isOn and ICON_COLOUR or GREY) end
end

-- Lights up at once and fades out, like the game's. Only touches the screen when something changed.
function OwnButton:Draw(isOver, isDown, seconds)
    local light = isOver and 1 or math.max(0, self.Light - seconds / FADE)
    if light ~= self.Light then
        self.Light = light
        self.Glow:SetRenderOpacity(light)
    end
    if isDown ~= self.LooksDown then
        self.LooksDown = isDown
        self.Glow:SetColorAndOpacity(isDown and PRESSED_COLOUR or GLOW_COLOUR)
    end
end

-- One look at the mouse. Gives back true if it was just clicked: held down here, then let go while still on it.
function OwnButton:Look(seconds)
    local isOver = self.IsOn and self.Button:IsHovered()
    local isDown = (isOver or self.WasDown) and self.IsOn and self.Button:IsPressed() or false
    local isClicked = self.WasDown and not isDown and isOver
    self.WasDown = isDown
    self:Draw(isOver, isDown and isOver, seconds)
    return isClicked
end

local function PlayClick(player)
    StaticFindObject(SOUNDS):PlaySound2D(player, Pieces.Load(CLICK_SOUND), VOLUME, 1.0, 0.0, nil, nil, true)
end

function OwnButton.Watch(owner, buttons, player, attempt, onProblem)
    -- Asked for by name each time, since a window that's gone can leave something else at its address.
    local path, last = owner:GetFullName():match("^%S+%s+(.+)$"), os.clock()
    local function Look()
        local now = StaticFindObject(path)
        if not (Pieces.IsReal(now) and now:IsInViewport()) then return end
        local seconds = os.clock() - last
        last = last + seconds
        local clicked
        local worked = attempt("Watching our buttons", function()
            for _, button in ipairs(buttons) do
                if button:Look(seconds) then clicked = button end
            end
        end)
        if not worked then -- it would only go wrong again every frame
            if onProblem then attempt("Putting things back", onProblem) end
            return
        end
        ExecuteInGameThreadAfterFrames(1, Look)
        -- Last, since a click can close the whole window.
        if clicked then
            attempt("The click sound", function() PlayClick(player) end)
            attempt("Our button", clicked.OnClick)
        end
    end
    ExecuteInGameThreadAfterFrames(1, Look)
end

return OwnButton

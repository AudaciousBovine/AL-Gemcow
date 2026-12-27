--[[
    Own Button
    A button that's all ours, drawn to look like the ones on the main menu. It's put together from the engine's plain
    pieces, so nothing changes if the game changes its own buttons. Only the pictures, font and sound are the game's.

    - OwnButton.Make(owner, look) is one button. Look has its Words, an Icon if it has one (a picture's path, or one
      that's already loaded), OnClick, its Kind from Style.Button (Menu if it's left out), and Left to put it all at
      the left side. Then the words line up with each other, with or without an icon. The Window kind also needs a
      Width, which is the smallest it can be.
    - button:Fit() makes one of the Window kind wider if its words need it, and gives back how wide it is. Only works
      once it's on the screen.
    - button.Piece is what goes on the screen. button:Enable(false) greys it out, and button:Enable(true) undoes that.
    - OwnButton.Watch(owner, buttons, player, attempt, onProblem) lights them up and notices clicks, for as long as the
      owner is on the screen. Start it once the owner is there. The engine can't tell a script that a plain button was
      clicked, so this looks once a frame, and stops by itself when the owner is gone. The list can be changed while
      it's going. If looking goes wrong it stops for good, and runs onProblem if there is one.
]]

local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnButton = {}
OwnButton.__index = OwnButton

local COLOURS = Style.Colour

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"
local BACKGROUND, GLOW, LINE = TEXTURES .. "T_GFGradient_Black_Center", TEXTURES .. "T_GFSelected",
    TEXTURES .. "T_GFWindow_Line"
local CLICK_SOUND, VOLUME = "/Game/AGCMC/Audio/SoundWave/UI/SW_UIButton_Click", 0.3
local SOUNDS = "/Script/Engine.Default__GameplayStatics"

local LINE_HEIGHT = 2
local GLOW_EDGES = { Left = 4, Top = 4, Right = 4, Bottom = 4 }
local function White(opacity) return { R = 1.0, G = 1.0, B = 1.0, A = opacity } end
local BACKGROUND_COLOUR, LINE_COLOUR = White(0.7), White(0.5)

local function Colour(colour) return { SpecifiedColor = colour, ColorUseRule = 0 } end

local function MakeWords(owner, words, size)
    local text = Pieces.Plain("TextBlock", owner)
    Pieces.UseOurFont(text, size)
    text:SetText(FText(words))
    text:SetColorAndOpacity(Colour(COLOURS.Text))
    return text
end

function OwnButton.Make(owner, look)
    local size = Style.Button[look.Kind or "Menu"]
    local self = setmetatable({ OnClick = look.OnClick, IsOn = true, Light = 0, Grown = 0 }, OwnButton)
    local layers, line = Pieces.Plain("Overlay", owner), Pieces.Plain("HorizontalBox", owner)
    self.Words = MakeWords(owner, look.Words, size.Text)
    if look.Icon then
        self.Icon = Pieces.Picture(owner, look.Icon, COLOURS.Icon)
        Pieces.NextInLine(line, Pieces.InBox(owner, self.Icon, size.Icon, size.Icon), 0)
    end
    local iconRoom = look.Left and not look.Icon and size.Icon or 0
    Pieces.NextInLine(line, self.Words, (look.Icon or look.Left) and iconRoom + Style.Space.Small or 0)
    self.Glow = Pieces.Picture(owner, GLOW, COLOURS.Glow)
    self.Glow:SetRenderOpacity(0.0)

    -- See-through and on top, so it gets the mouse anywhere on it. Not for the keyboard, or Space would press it too.
    self.Button = Pieces.Plain("Button", owner)
    self.Button.IsFocusable = false
    self.Button:SetBackgroundColor(COLOURS.Clear)

    local back = size.HasFrame and Pieces.Frame(owner) or Pieces.Picture(owner, BACKGROUND, BACKGROUND_COLOUR)
    Pieces.Layer(layers, back, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(layers, self.Glow, Pieces.FILL, Pieces.FILL, GLOW_EDGES)
    line:SetRenderTransformPivot({ X = look.Left and 0.0 or 0.5, Y = 0.5 }) -- the side it grows from
    Pieces.Layer(layers, line, look.Left and Pieces.LEFT or Pieces.MIDDLE, Pieces.MIDDLE,
        { Left = look.Left and size.Left or 0 })
    if size.HasLine then
        Pieces.Layer(layers, Pieces.InBox(owner, Pieces.Picture(owner, LINE, LINE_COLOUR), nil, LINE_HEIGHT),
            Pieces.FILL, Pieces.UP)
    end
    Pieces.Layer(layers, self.Button, Pieces.FILL, Pieces.FILL)
    self.Size, self.Line, self.Width = size, line, look.Width or size.Width
    self.Piece = Pieces.InBox(owner, layers, self.Width, size.Height)
    return self
end

function OwnButton:Fit()
    self.Line:ForceLayoutPrepass() -- so the engine works out its size now
    local needs = self.Line:GetDesiredSize().X + self.Size.Edge * 2
    if needs > self.Width then
        self.Width = math.ceil(needs / Style.STEP) * Style.STEP
        self.Piece:SetWidthOverride(self.Width)
    end
    return self.Width
end

function OwnButton:Enable(isOn)
    self.IsOn = isOn
    self.Words:SetColorAndOpacity(Colour(isOn and COLOURS.Text or COLOURS.Grey))
    if self.Icon then self.Icon:SetColorAndOpacity(isOn and COLOURS.Icon or COLOURS.Grey) end
end

-- The icon and words get bigger under the mouse, and go back while they're pressed, like they're being pushed in.
-- Only how they're drawn, so nothing around them moves.
function OwnButton:Grow(isBig, isDown, seconds)
    local times = Style.Hover
    local step = seconds / (isBig and times.In or isDown and times.Press or times.Out)
    local grown = isBig and math.min(1, self.Grown + step) or math.max(0, self.Grown - step)
    if grown == self.Grown then return end
    self.Grown = grown
    local eased = grown * grown * (3 - 2 * grown) -- starts and stops gently
    local scale = 1 + self.Size.Grow / self.Size.Icon * eased
    self.Line:SetRenderScale({ X = scale, Y = scale })
end

-- Lights up at once and fades out, like the game's. Only touches the screen when something changed.
function OwnButton:Draw(isOver, isDown, seconds)
    local light = isOver and 1 or math.max(0, self.Light - seconds / Style.Hover.Out)
    if light ~= self.Light then
        self.Light = light
        self.Glow:SetRenderOpacity(light)
    end
    if isDown ~= self.LooksDown then
        self.LooksDown = isDown
        self.Glow:SetColorAndOpacity(isDown and COLOURS.Pressed or COLOURS.Glow)
    end
    if self.Size.Grow then self:Grow(isOver and not isDown, isDown, seconds) end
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

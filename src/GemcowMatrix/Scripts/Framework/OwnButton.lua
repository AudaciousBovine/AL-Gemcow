--[[
    Own Button
    A button that's all ours, drawn to look like the ones on the main menu. It's put together from the engine's plain
    pieces, so nothing changes if the game changes its own buttons. Only the pictures, font and sound are the game's.

    - OwnButton.Make(owner, look) is one button. Look has its Words if it has any, an Icon if it has one (a picture's
      path, or one that's already loaded), OnClick, its Kind from Style.Button (Menu if it's left out), and Left to put
      it all at the left side. Then the words line up with each other, with or without an icon. The Window kind also
      needs a Width, which is the smallest it can be. Back is for a different one than its kind has. Kind can also be
      the sizes themselves. Angle turns the icon, and WrapAt is how wide a line of its words can be. Hover is what
      pointing at it says. IsHeld is for one that has to be held down for a moment, and fills up while it is.
    - button:Pick(isPicked) shows it as the picked one, for the kinds that can be, such as tabs.
    - button:Fit(least) makes one of the Window kind wider if its words need it, and gives back how wide it is. Only
      works once it's on the screen. Least is how wide it has to be anyway, such as to match another one.
    - button:FitTall(least) makes it taller if its words take more lines, or shorter again, and gives back how tall. It
      has to be on the screen too. Least is how tall it has to be anyway.
    - button:SetWords(words) changes them, and button:SetColour(colour) is for one that means something, such
      as red. Its icon gets it too. Leave it out to go back to normal.
    - button:Carry(piece, across, edges) puts something else on it, that drops along with its words when it's pressed.
    - button:CarryKeys(caps, width) puts keycaps at its left side (see Keycap.Line). The words stay in the middle,
      unless the keys would touch them. Then they're pushed right, just enough to sit beside the keys. Fit does that.
    - button:KeyFor(heard, canPress) is for keys that press it too. It goes in the list for OwnButton.Watch along with
      the button. Heard is from Presses.Any, and canPress() is whether they work right now.
    - button.StaysDown keeps it pressed while it's true, and button:Tap() shows it being pressed for a moment.
    - button.IsOver is whether the mouse is on it, from the last look. It's false for one that's greyed out, and
      button.IsPointed is for those too.
    - button.Piece is what goes on the screen. button:Enable(false) greys it out, and button:Enable(true) undoes that.
    - OwnButton.Watch(owner, buttons, player, attempt, onProblem) lights them up and notices clicks, for as long as the
      owner is on the screen. Start it once the owner is there. The engine can't tell a script that a plain button was
      clicked, so this looks once a frame, and stops by itself when the owner is gone. The list can be changed while
      it's going, all at once with OwnButton.Replace(buttons, others). If looking goes wrong
      it stops for good, and runs onProblem if there is one.
]]

local ButtonLook = require("Framework.ButtonLook")
local ByName = require("Framework.ByName")
local MouseOn = require("Framework.MouseOn")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnButton = {}
OwnButton.__index = OwnButton

local COLOURS = Style.Colour

local CLICK_SOUND, VOLUME = "/Game/AGCMC/Audio/SoundWave/UI/SW_UIButton_Click", 0.3
local SOUNDS = "/Script/Engine.Default__GameplayStatics"

local function Colour(colour) return { SpecifiedColor = colour, ColorUseRule = 0 } end

function OwnButton.Make(owner, look)
    local size = type(look.Kind) == "table" and look.Kind or Style.Button[look.Kind or "Menu"]
    local self = setmetatable({ OnClick = look.OnClick, Size = size, Width = look.Width or size.Width, IsOn = true,
        IsPicked = false, Light = 0, Grown = 0, Held = 0, LooksPushed = false, Carried = {}, Filled = 0,
        Mouse = MouseOn.New() }, OwnButton)
    ButtonLook.Draw(self, owner, look)
    return self
end

function OwnButton:Carry(piece, across, edges)
    Pieces.Layer(self.Face, piece, across, Pieces.MIDDLE, edges)
    self.Carried[#self.Carried + 1] = piece
end

function OwnButton:CarryKeys(caps, width)
    self:Carry(caps, Pieces.LEFT, { Left = Style.Space.Small })
    self.KeysEnd = width + Style.Space.Small * 2 -- where the words can start
end

function OwnButton:KeyFor(heard, canPress)
    return { OnClick = self.OnClick, Look = function()
        return heard:WasPressed() and self.IsOn and canPress()
    end }
end

function OwnButton:Fit(least)
    self.Line:ForceLayoutPrepass() -- so the engine works out its size now
    local words, edge = self.Line:GetDesiredSize().X, self.Size.Edge
    local needs = math.max((self.KeysEnd or edge) + words + edge, least or 0)
    if needs > self.Width then
        self.Width = math.ceil(needs / Style.STEP) * Style.STEP
        self.Piece:SetWidthOverride(self.Width)
    end
    if self.KeysEnd then
        local start = (self.Width - words) / 2
        self.Line:SetRenderTranslation({ X = math.max(0, self.KeysEnd - start), Y = 0 })
    end
    return self.Width
end

function OwnButton:FitTall(least)
    self.Line:ForceLayoutPrepass()
    local around = self.Size.Around or Style.Space.Small * 2
    local needs = math.max(self.Size.Height, least or 0, self.Line:GetDesiredSize().Y + around)
    local tall = math.ceil(needs / Style.STEP) * Style.STEP
    if tall ~= self.Tall then
        self.Tall = tall
        self.Piece:SetHeightOverride(tall)
    end
    return tall
end

function OwnButton:SetWords(words) self.Words:SetText(FText(words)) end

function OwnButton:SetColour(colour)
    if self.Words then self.Words:SetColorAndOpacity(Colour(colour or COLOURS.Text)) end
    if self.Icon then self.Icon:SetColorAndOpacity(colour or COLOURS.Icon) end
end

function OwnButton:Pick(isPicked)
    if not self.Picked or isPicked == self.IsPicked then return end
    self.IsPicked = isPicked
    self.Picked:Show(isPicked)
    if self.SideLines then ButtonLook.ShowSideLines(self, isPicked) end
end

function OwnButton:Enable(isOn)
    self.IsOn = isOn
    if self.Words then self.Words:SetColorAndOpacity(Colour(isOn and COLOURS.Text or COLOURS.Grey)) end
    if self.Icon then self.Icon:SetColorAndOpacity(isOn and COLOURS.Icon or COLOURS.Grey) end
    local frame = isOn and COLOURS.White or COLOURS.GreyFrame
    if self.Frame then self.Frame:SetColorAndOpacity(frame) end
    for _, piece in ipairs(self.Carried) do piece:SetRenderOpacity(isOn and 1.0 or Style.Faded) end
    if not self.Up then return end
    self.Down:SetColorAndOpacity(frame)
    self:Push(false, 0)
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

-- Drops all at once, and stays down for a moment, or a quick click would hardly show.
function OwnButton:Push(isDown, seconds)
    self.Held = isDown and Style.Hover.Press or math.max(0, self.Held - seconds)
    local isPushed = not self.IsOn or self.Held > 0 -- one that can't be used doesn't look like it can be pressed
    if isPushed == self.LooksPushed then return end
    self.LooksPushed = isPushed
    self.Up:SetVisibility(isPushed and Pieces.HIDDEN or Pieces.CLICK_THROUGH)
    self.Down:SetVisibility(isPushed and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
    self.Face:SetRenderTranslation({ X = 0, Y = isPushed and self.Size.Raised or 0 })
end

function OwnButton:Tap() self.Held = Style.Hover.Press end

-- Lights up at once and fades out, like the game's. Only touches the screen when something changed.
function OwnButton:Draw(isOver, isDown, seconds)
    isDown = isDown or self.StaysDown or false
    local light = isOver and 1 or math.max(0, self.Light - seconds / Style.Hover.Out)
    if light ~= self.Light then
        self.Light = light
        self.Glow:SetRenderOpacity(light)
    end
    if isDown ~= self.LooksDown then
        self.LooksDown = isDown
        self.Glow:SetColorAndOpacity(isDown and COLOURS.Pressed or COLOURS.Glow)
    end
    if self.Up then
        self:Push(isDown, seconds)
    elseif self.Size.Grow then
        self:Grow(isOver and not isDown, isDown, seconds)
    end
end

-- For one that has to be held. Gives back true once, when it's full.
function OwnButton:Fill(isHeld, seconds)
    local before, hold = self.Filled, Style.Hold
    if isHeld then
        self.Filled = math.min(1, before + seconds / hold.Long)
    else
        self.Filled = math.max(0, before - seconds / hold.Long * hold.Back)
    end
    if self.Filled ~= before then self.Filling:SetRenderScale({ X = self.Filled, Y = 1.0 }) end
    return self.Filled == 1 and before < 1
end

-- One look at the mouse. Gives back true if it was just clicked: held down here, then let go while still on it.
-- IsInside is for when the mouse is on something that's on top of it, so it still lights up.
function OwnButton:Look(seconds, isInside)
    local isPointed = self.Mouse:Look(self.Button)
    local isOver = self.IsOn and isPointed
    local isDown = (isOver or self.WasDown) and self.IsOn and self.Button:IsPressed() or false
    local isClicked = self.WasDown and not isDown and isOver
    self.WasDown, self.IsOver, self.IsPointed = isDown, isOver, isPointed
    self:Draw(isOver or isInside, isDown and isOver, seconds)
    if self.Filling then return self:Fill(isDown and isOver, seconds) end
    return isClicked
end

local function PlayClick(player)
    StaticFindObject(SOUNDS):PlaySound2D(player, Pieces.Load(CLICK_SOUND), VOLUME, 1.0, 0.0, nil, nil, true)
end

-- Others can have gaps at the end, for ones that aren't there.
function OwnButton.Replace(buttons, others)
    for i = 1, math.max(#others, #buttons) do buttons[i] = others[i] end
end

function OwnButton.Watch(owner, buttons, player, attempt, onProblem)
    local path, last = ByName.PathOf(owner), os.clock()
    local function Look()
        if not ByName.OnScreen(path) then return end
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

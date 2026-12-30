--[[
    Own Question
    A small window of ours that asks something, with a button to say yes and one to go back. Everything behind it is
    darkened, and can't be clicked.

    OwnQuestion.Ask(player, look, attempt) puts one up. Look has its Layer, its Words, OnYes and OnNo, and for its
    buttons YesWords, YesIcon and NoWords. Either button closes it first, then runs its function. NoIcon is for a
    different one than the arrow. YesKeys and NoKeys are for keys that press them, by their names in UE4SS, and show up
    in place of the icon. With IsHeld, the one for yes has to be held for a moment. Without YesWords there's
    only the one button, in the middle, for something to read.
    question:Close() closes it without running either.
]]

local Icons = require("Framework.Icons")
local Keycap = require("Framework.Keycap")
local OwnButton = require("Framework.OwnButton")
local OwnWindow = require("Framework.OwnWindow")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnQuestion = {}
OwnQuestion.__index = OwnQuestion

local EDGE, WIDTH = Style.Space.Large, 640
local NO_ICON, LEAST_WIDTH = "T_ReturnIcon", 180
local KEY_SCALE, KEY_GAP = 1.25, Style.Space.Small

-- A button's sizes, with room for its keys on both sides, so its words stay in the middle.
local function SizeFor(keysWidth)
    local size = {}
    for name, value in pairs(Style.Button.Window) do size[name] = value end
    size.Edge = math.ceil(keysWidth) + KEY_GAP * 2
    return size
end

function OwnQuestion.Ask(player, look, attempt)
    local self = setmetatable({ Window = OwnWindow.New(player, WIDTH, WIDTH, look.Layer) }, OwnQuestion)
    local worked, problem = pcall(function()
        local owner = self.Window:Holder()
        self.Window:Darken()
        local words = Pieces.Words(owner, look.Words, Style.Text.Large, Style.Colour.Text)
        words:SetJustification(1) -- in the middle
        words.WrapTextAt = WIDTH - EDGE * 4
        self.Window:Put(words, OwnWindow.MIDDLE, 0, EDGE)
        words:ForceLayoutPrepass() -- so the engine works out its size now
        local top = EDGE * 2 + math.ceil(words:GetDesiredSize().Y / Style.STEP) * Style.STEP
        local function Button(text, icon, keys, side, run, isHeld)
            local caps, capsWidth
            if keys then caps, capsWidth = Keycap.Line(owner, keys, KEY_SCALE) end
            local button = OwnButton.Make(owner, { Words = text, Icon = not keys and Icons.Path(icon) or nil,
                Kind = keys and SizeFor(capsWidth) or "Window",
                Width = LEAST_WIDTH, IsHeld = isHeld, OnClick = function()
                    self:Close()
                    run()
                end })
            if keys then button:Carry(caps, Pieces.LEFT, { Left = KEY_GAP }) end
            self.Window:Put(button.Piece, side, side == OwnWindow.MIDDLE and 0 or EDGE, top)
            return button, button:Fit()
        end
        local side, buttons, width = look.YesWords and OwnWindow.LEFT or OwnWindow.MIDDLE, {}, 0
        buttons[1], width = Button(look.NoWords, look.NoIcon or NO_ICON, look.NoKeys, side, look.OnNo)
        if look.YesWords then
            local yes, yesWidth = Button(look.YesWords, look.YesIcon, look.YesKeys, OwnWindow.RIGHT, look.OnYes,
                look.IsHeld)
            buttons[2], width = yes, math.max(width, yesWidth)
            for _, button in ipairs(buttons) do button:Fit(width) end -- the same, so it looks balanced
        end
        self.Window:Resize(math.max(WIDTH, width * #buttons + EDGE * 3), top + Style.Button.Window.Height + EDGE)
        OwnButton.Watch(owner, buttons, player, attempt, function() self:Close() end)
    end)
    if not worked then -- half of one would only be in the way
        self:Close()
        error(problem, 0)
    end
    return self
end

function OwnQuestion:Close() self.Window:Close() end

return OwnQuestion

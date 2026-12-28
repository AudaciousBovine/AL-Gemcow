--[[
    Own Question
    A small window of ours that asks something, with a button to say yes and one to go back. Everything behind it is
    darkened, and can't be clicked.

    OwnQuestion.Ask(player, look, attempt) puts one up. Look has its Layer, its Words, OnYes and OnNo, and for its
    buttons YesWords, YesIcon and NoWords. Either button closes it first, then runs its function. NoIcon is for a
    different one than the arrow. Without YesWords there's only the one button, in the middle, for something to read.
    question:Close() closes it without running either.
]]

local Icons = require("Framework.Icons")
local OwnButton = require("Framework.OwnButton")
local OwnWindow = require("Framework.OwnWindow")
local Pieces = require("Framework.Pieces")
local Style = require("Framework.Style")

local OwnQuestion = {}
OwnQuestion.__index = OwnQuestion

local EDGE, WIDTH = Style.Space.Large, 640
local SHADE = { R = 0.0, G = 0.0, B = 0.0, A = 0.5 } -- the game's is 0.2, but words behind ours show through that
local NO_ICON, LEAST_WIDTH = "T_ReturnIcon", 180

function OwnQuestion.Ask(player, look, attempt)
    local self = setmetatable({ Window = OwnWindow.New(player, WIDTH, WIDTH, look.Layer) }, OwnQuestion)
    local worked, problem = pcall(function()
        local owner = self.Window:Holder()
        self.Window.Screen:Cover(SHADE)
        local words = Pieces.Words(owner, look.Words, Style.Text.Large, Style.Colour.Text)
        words:SetJustification(1) -- in the middle
        words.WrapTextAt = WIDTH - EDGE * 4
        self.Window:Put(words, OwnWindow.MIDDLE, 0, EDGE)
        words:ForceLayoutPrepass() -- so the engine works out its size now
        local top = EDGE * 2 + math.ceil(words:GetDesiredSize().Y / Style.STEP) * Style.STEP
        local function Button(text, icon, side, run)
            local button = OwnButton.Make(owner, { Words = text, Icon = Icons.Path(icon), Kind = "Window",
                Width = LEAST_WIDTH, OnClick = function()
                    self:Close()
                    run()
                end })
            self.Window:Put(button.Piece, side, side == OwnWindow.MIDDLE and 0 or EDGE, top)
            return button, button:Fit()
        end
        local side, buttons, widths = look.YesWords and OwnWindow.LEFT or OwnWindow.MIDDLE, {}, 0
        buttons[1], widths = Button(look.NoWords, look.NoIcon or NO_ICON, side, look.OnNo)
        if look.YesWords then
            local yes, width = Button(look.YesWords, look.YesIcon, OwnWindow.RIGHT, look.OnYes)
            buttons[2], widths = yes, widths + width
        end
        self.Window:Resize(math.max(WIDTH, widths + EDGE * 3), top + Style.Button.Window.Height + EDGE)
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

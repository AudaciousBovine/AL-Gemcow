--[[
    Own Question
    A small window of ours that asks something, with a button to say yes and one to go back. Everything behind it is
    darkened, and can't be clicked.

    OwnQuestion.Ask(player, look, attempt) puts one up. Look has its Layer, its Words, OnYes and OnNo, and for its
    buttons YesWords, YesIcon and NoWords. Either button closes it first, then runs its function. NoIcon is for a
    different one than the arrow. With IsHeld, the one for yes has to be held for a moment, and has no key. Without
    YesWords there's only the one button, in the middle, for something to read.
    The buttons show the keys that press them in place of an icon (see QuestionKeys). Yes needs Quick Action held too,
    unless the look says IsSafe, for one that doesn't change anything.
    IsGames is for one that stands in for the game's. Then it only shows YesKeys and NoKeys, since those already press
    the game's own buttons.
    question:Close() closes it without running either.
]]

local Icons = require("Framework.Icons")
local Keycap = require("Framework.Keycap")
local OwnButton = require("Framework.OwnButton")
local OwnWindow = require("Framework.OwnWindow")
local Pieces = require("Framework.Pieces")
local Presses = require("Framework.Presses")
local QuestionKeys = require("Framework.QuestionKeys")
local Style = require("Framework.Style")

local OwnQuestion = {}
OwnQuestion.__index = OwnQuestion

local EDGE, WIDTH = Style.Space.Large, 640
local NO_ICON, LEAST_WIDTH = "T_ReturnIcon", 180
local KEY_SCALE = 1.25

local asked = {} -- the ones that are up, the newest last

-- Only the newest one hears keys, or one press could answer two.
local function IsNewest(question)
    while #asked > 0 and not asked[#asked].Window:Holder() do table.remove(asked) end -- its whole screen is gone
    return asked[#asked] == question
end

-- What each button hears, and shows.
local function KeysFor(look)
    if look.IsGames then return { Shown = look.YesKeys }, { Shown = look.NoKeys } end
    if not look.YesWords then return {}, Presses.Any(QuestionKeys.Yes(true)) end
    return look.IsHeld and {} or Presses.Any(QuestionKeys.Yes(look.IsSafe)), Presses.Any(QuestionKeys.No())
end

-- Goes along with the buttons for OwnButton.Watch, and counts as clicked when the button's key is pressed.
local function KeyFor(question, button, keys)
    return { OnClick = button.OnClick, Look = function()
        return keys:WasPressed() and IsNewest(question)
    end }
end

function OwnQuestion.Ask(player, look, attempt)
    local self = setmetatable({ Window = OwnWindow.New(player, WIDTH, WIDTH, look.Layer) }, OwnQuestion)
    local worked, problem = pcall(function()
        local owner = self.Window:Holder()
        local yesKeys, noKeys = KeysFor(look)
        self.Window:Darken()
        local words = Pieces.Words(owner, look.Words, Style.Text.Large, Style.Colour.Text)
        words:SetJustification(1) -- in the middle
        words.WrapTextAt = WIDTH - EDGE * 4
        self.Window:Put(words, OwnWindow.MIDDLE, 0, EDGE)
        words:ForceLayoutPrepass() -- so the engine works out its size now
        local top = EDGE * 2 + math.ceil(words:GetDesiredSize().Y / Style.STEP) * Style.STEP
        local watched = {}
        local function Button(text, icon, heard, side, run, isHeld)
            local keys = heard.Shown
            local button = OwnButton.Make(owner, { Words = text, Icon = not keys and Icons.Path(icon) or nil,
                Kind = "Window", Width = LEAST_WIDTH, IsHeld = isHeld, OnClick = function()
                    if self.IsClosed then return end -- a key and a click at once
                    self:Close()
                    run()
                end })
            if keys then button:CarryKeys(Keycap.Line(owner, keys, KEY_SCALE)) end
            self.Window:Put(button.Piece, side, side == OwnWindow.MIDDLE and 0 or EDGE, top)
            watched[#watched + 1] = button
            if heard.WasPressed then watched[#watched + 1] = KeyFor(self, button, heard) end
            return button, button:Fit()
        end
        local side, buttons, width = look.YesWords and OwnWindow.LEFT or OwnWindow.MIDDLE, {}, 0
        buttons[1], width = Button(look.NoWords, look.NoIcon or NO_ICON, noKeys, side, look.OnNo)
        if look.YesWords then
            local yes, yesWidth = Button(look.YesWords, look.YesIcon, yesKeys, OwnWindow.RIGHT, look.OnYes, look.IsHeld)
            buttons[2], width = yes, math.max(width, yesWidth)
            for _, button in ipairs(buttons) do button:Fit(width) end -- the same, so it looks balanced
        end
        self.Window:Resize(math.max(WIDTH, width * #buttons + EDGE * 3), top + Style.Button.Window.Height + EDGE)
        OwnButton.Watch(owner, watched, player, attempt, function() self:Close() end)
    end)
    if not worked then -- half of one would only be in the way
        self:Close()
        error(problem, 0)
    end
    asked[#asked + 1] = self
    return self
end

function OwnQuestion:Close()
    self.IsClosed = true
    for i = #asked, 1, -1 do
        if asked[i] == self then table.remove(asked, i) end
    end
    self.Window:Close()
end

return OwnQuestion

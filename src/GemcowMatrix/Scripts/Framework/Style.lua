--[[
    Style
    The sizes, spacing, colours and fades our own menus share, so they all match. Changing one here changes it
    everywhere. Use these instead of writing a number in a menu. Only something there's just one of, like the logo,
    keeps its own.

    These are the real sizes on the screen, the same as in Bezel. Keep them a multiple of the step.
]]

local Style = { STEP = 4 }

-- From is which of the game's text styles the font comes from.
Style.Text = {
    Small = { Size = 14, From = "M" }, -- only for a lot of words that wouldn't fit otherwise
    Medium = { Size = 16, From = "M" },
    Large = { Size = 20, From = "L" },
    Header = { Size = 28, From = "L" },
    Title = { Size = 32, From = "XXL" },
}

Style.Icon = { Small = 32, Medium = 40, Large = 48, Huge = 56 }

-- Small is between an icon and its words, Medium is around the edges, and Large is between groups of things.
Style.Space = { Small = 8, Medium = 12, Large = 24 }

local Text, Icon, Space = Style.Text, Style.Icon, Style.Space

local OFF = { R = 0.25, G = 0.23, B = 0.2, A = 1.0 } -- a grey that's lighter than for something that can't be used
local RESET = { Width = 40, Height = 40, Icon = Icon.Small, Back = "Frame", Raised = 4 }

-- Left is how far in the icon is when it's all at the left side. One with an Edge can grow to fit its words, and that's
-- the least space beside them. Its width is up to the window it's in. Grow is how much bigger the icon gets under the
-- mouse, and the words grow along with it. Back is what's behind it: Frame or None, or the main menu's soft one if it's
-- left out. Raised is how tall the edge under a frame is, and how far it drops when it's pressed. Those don't grow. One
-- with Picked can show that it's picked: a glow, and either Lines beside its words or the Diamond on top.
Style.Button = {
    Menu = { Width = 360, Height = 60, Icon = Icon.Large, Text = Text.Medium, Left = 20, Grow = 4,
        HasLine = true },
    Pause = { Width = 400, Height = 64, Icon = Icon.Large, Text = Text.Large, Left = 20, Grow = 4,
        HasLine = true },
    Corner = { Width = 240, Height = 40, Icon = Icon.Small, Text = Text.Medium, Left = 20, Grow = 4 },
    Window = { Height = 48, Icon = Icon.Small, Text = Text.Medium, Left = Space.Medium, Edge = Space.Medium,
        Back = "Frame", Raised = 4 },
    Tab = { Width = 420, Height = 72, Icon = Icon.Large, Text = Text.Large, Left = 20, Grow = 4,
        HasLine = true, Picked = "Lines" },
    Square = { Width = 72, Height = 72, Icon = Icon.Huge, Left = Space.Small, Back = "None", Grow = 4,
        Raised = 4, Picked = "Diamond" },
    -- A setting. Its name starts at Start, and wraps at WrapAt. Column is the space for what you change, which sits in
    -- the middle of it, and Reset is the button at the far right. Gap is between one and the next.
    Row = { Width = 1068, Height = 52, Gap = 4, Text = Text.Medium, Left = Space.Medium, Start = 20, WrapAt = 652,
        Column = 320, Right = Space.Medium, Back = "None", Reset = RESET },
    -- What you change on a setting, when it's a button, and the choices in its list. Most is how many of those show.
    -- Around is the least space above and below its words, together, before it gets taller.
    Control = { Width = 240, Height = 40, Text = Text.Medium, Left = Space.Medium, Back = "Frame", Picked = "Glow",
        Raised = 4, Around = Space.Small, Most = 8 },
    -- One save on a list: its icon, with its name above the date.
    Save = { Width = 360, Height = 64, Icon = Icon.Medium, Left = Space.Medium, Back = "Frame", Picked = "Glow",
        Raised = 4 },
}

-- A tarot card. The pictures are twice as tall as they're wide, so keep it that way. Six fit in a row like this. Lift
-- is how much bigger one gets under the mouse, and Dim is for the others then.
Style.Card = { Width = 224, Height = 448, Gap = 32, Lift = 1.25, Dim = 0.6, Back = "None" }

-- What shows a save, such as on the pause menu. It's as tall as eight of that menu's buttons. Edge is the space at the
-- sides, where its panel fades out, and Tarot is a smaller tarot card.
Style.SaveCard = { Width = 680, Height = 512, Edge = 48, Tarot = { Width = 200, Height = 400 } }

-- One playthrough on the Load Game screen, with an even smaller tarot card. Six fit, in two columns.
Style.PlaythroughCard = { Width = 880, Height = 236, Edge = 48, Tarot = { Width = 104, Height = 208 } }

-- In seconds, for cards that move. Beat is how long after the one before it each one is dealt.
Style.Slide = { Deal = 0.9, Beat = 0.2, Lift = 0.2, Away = 0.6 }

Style.TextBox = { Height = 68, Text = Text.Title, Edge = Space.Medium }
-- For on a row. Nudge puts what's typed exactly where the name was, measured on the screen.
Style.SmallTextBox = { Height = 28, Text = Text.Medium, Edge = Space.Medium, Nudge = { X = -2, Y = -3 } }

-- In seconds. Going away is a little quicker, since you've already moved on. Slow is for a whole screen opening, and
-- Beat is how long the game has to run smoothly before that starts. Swap is for something that changes into something
-- else in the same place. Any quicker looks like a flicker.
Style.Fade = { In = 0.2, Out = 0.15, Slow = 0.6, Beat = 0.3, Swap = 0.35 }

-- In seconds, for a button you have to hold, and how much quicker it empties again.
Style.Hold = { Long = 1.0, Back = 4 }

-- In seconds, for a button when the mouse goes on it, off it, or presses it.
Style.Hover = { In = 0.1, Out = 0.15, Press = 0.05 }

-- White, and how much shows through it. 1 is solid.
function Style.White(opacity) return { R = 1.0, G = 1.0, B = 1.0, A = opacity } end

-- How see-through a picture is when it's on something that can't be used. It comes out about as dark as the grey words.
Style.Faded = 0.33

Style.Colour = {
    Text = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 },
    Icon = { R = 1.0, G = 0.8306, B = 0.590163, A = 1.0 },
    Grey = { R = 0.089583, G = 0.080249, B = 0.067001, A = 1.0 }, -- anything that can't be used
    GreyFrame = { R = 0.21, G = 0.31, B = 0.45, A = 1.0 }, -- turns the bronze frame around a button the same grey
    Bronze = { R = 0.42, G = 0.26, B = 0.15, A = 1.0 }, -- to match the frame around a button
    Diamond = { R = 0.476522, G = 0.32643, B = 0.241365, A = 1.0 }, -- on top of a window
    Picked = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 }, -- the glow behind a picked one
    Scroll = { R = 1.0, G = 0.847, B = 0.533, A = 0.4 },
    Glow = { R = 1.0, G = 0.847, B = 0.533, A = 0.6 }, -- under the mouse, a lighter one
    Pressed = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 },
    Black = { R = 0.0, G = 0.0, B = 0.0, A = 1.0 }, -- behind a frame, so nothing shows through it
    White = Style.White(1.0),
    Clear = Style.White(0.0),
}

-- An on/off switch. Knob is the diamond's outline and Core is its middle. Slide is how many seconds it takes to move.
Style.Switch = { Width = 96, Height = 40, Knob = 32, Core = 16, Edge = 4, Slide = 0.15, Off = OFF,
    Back = "Frame" }

-- A strip with an arrow on top of each end, and a button on it that has the number. Track is how tall the strip is.
Style.Slider = {
    Width = 320, Track = 24,
    Knob = { Width = 72, Height = 40, Text = Text.Medium, Left = Space.Small, Back = "Frame",
        Raised = 4 },
    Arrow = { Width = 40, Height = 40, Icon = Icon.Small, Back = "Frame", Raised = 4 },
}

return Style

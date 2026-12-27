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
    Medium = { Size = 16, From = "M" },
    Large = { Size = 20, From = "L" },
    Title = { Size = 32, From = "XXL" },
}

Style.Icon = { Small = 32, Medium = 40, Large = 48, Huge = 56 }

-- Small is between an icon and its words, Medium is around the edges, and Large is between groups of things.
Style.Space = { Small = 8, Medium = 12, Large = 24 }

local Text, Icon, Space = Style.Text, Style.Icon, Style.Space

-- Left is how far in the icon is when it's all at the left side. One with an Edge can grow to fit its words, and that's
-- the least space beside them. Its width is up to the window it's in. Grow is how much bigger the icon gets under the
-- mouse, and the words grow along with it. Back is what's behind it: Frame or None, or the main menu's soft one if it's
-- left out. One with Picked can show that it's picked: a glow, and either Lines beside its words or the Diamond on top.
Style.Button = {
    Menu = { Width = 360, Height = 60, Icon = Icon.Large, Text = Text.Medium, Left = 20, Grow = 4,
        HasLine = true },
    Corner = { Width = 300, Height = 48, Icon = Icon.Medium, Text = Text.Medium, Left = 20, Grow = 4 },
    Window = { Height = 48, Icon = Icon.Small, Text = Text.Medium, Left = Space.Medium, Edge = Space.Medium,
        Back = "Frame" },
    Tab = { Width = 420, Height = 72, Icon = Icon.Large, Text = Text.Large, Left = 20, Grow = 4,
        HasLine = true, Picked = "Lines" },
    Square = { Width = 72, Height = 72, Icon = Icon.Huge, Left = Space.Small, Back = "None", Grow = 4,
        Picked = "Diamond" },
}

Style.TextBox = { Height = 68, Text = Text.Title, Edge = Space.Medium }

-- In seconds. Going away is a little quicker, since you've already moved on. Slow is for a whole screen opening,
-- and Beat is how long the game has to run smoothly before that starts.
Style.Fade = { In = 0.2, Out = 0.15, Slow = 0.6, Beat = 0.3 }

-- In seconds, for a button when the mouse goes on it, off it, or presses it.
Style.Hover = { In = 0.1, Out = 0.15, Press = 0.05 }

local function White(opacity) return { R = 1.0, G = 1.0, B = 1.0, A = opacity } end

Style.Colour = {
    Text = { R = 0.717647, G = 0.596078, B = 0.423529, A = 1.0 },
    Icon = { R = 1.0, G = 0.8306, B = 0.590163, A = 1.0 },
    Grey = { R = 0.089583, G = 0.080249, B = 0.067001, A = 1.0 }, -- anything that can't be used
    Diamond = { R = 0.476522, G = 0.32643, B = 0.241365, A = 1.0 }, -- on top of a window
    Picked = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 }, -- the glow behind a picked one
    Scroll = { R = 1.0, G = 0.847, B = 0.533, A = 0.4 },
    Glow = { R = 1.0, G = 0.847, B = 0.533, A = 0.6 }, -- under the mouse, a lighter one
    Pressed = { R = 1.0, G = 0.847, B = 0.533, A = 1.0 },
    White = White(1.0),
    Clear = White(0.0),
}

return Style

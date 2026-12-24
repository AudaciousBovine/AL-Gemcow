-- Gemcow Bezel settings
-- Change a setting and save this file. Turning things on or off is in the next time you press a key.
-- Changing a key needs a game restart.

return {
    -- Turns the whole mod on or off.
    Enabled = true,

    Keys = {
        Settings = "F6",   -- opens and closes the settings window
        ShowFrames = "F7", -- shows or hides the frame
    },

    Features = {

        -- The frame, and the window for changing how it looks.
        Frames = {
            Enabled = true,

            -- How far the arrows move each time. Hold one down to keep going.
            SizeStep = 10,
            PercentStep = 5, -- for Padding too
        },
    },
}

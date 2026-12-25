-- Gemcow Bezel settings
-- Change a setting and save this file. Turning things on or off is in the next time you press a key.
-- Changing a key needs a game restart.

return {
    -- Turns the whole mod on or off.
    Enabled = true,

    Keys = {
        Settings = "F6",   -- opens and closes the settings window
        ShowFrames = "F7", -- shows or hides the frames
        HideUI = "F8",     -- hides the game's own UI, or brings it back

        -- These two only work while the settings window is open, and not while you're typing.
        Undo = "Z",          -- takes back the last change
        DeleteLayer = "DEL", -- deletes the picked layer and everything inside it
    },

    Features = {

        -- The frames, and the window for changing how they look.
        Frames = {
            Enabled = true,

            -- How far the arrows move each time. Hold one down to keep going.
            SizeStep = 10,
            PercentStep = 5, -- for Padding too
            PositionStep = 1,

            UndoLimit = 20, -- how many changes Undo remembers
        },

        -- Hides everything but the frames, for clean screenshots.
        HideUI = {
            Enabled = true,
        },

        -- Pauses the game while the frames or the settings window are up, or the game's UI is hidden.
        -- Escape puts everything back.
        Freeze = {
            Enabled = true,
        },
    },
}

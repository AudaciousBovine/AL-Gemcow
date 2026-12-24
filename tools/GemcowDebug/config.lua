-- Gemcow Debug settings
-- Turning things on or off is in when a save loads or the next time you press the mark key.
-- Changing the key needs a game restart.

return {
    -- Turns the whole mod on or off.
    Enabled = true,

    -- Press this when something looks off.
    MarkKey = "F9",

    Features = {
        -- Writes where you are and what's open to the log when you press the key.
        Mark = { Enabled = true },

        -- Watches for the delivery hatch only letting you select the top commission.
        HatchLogger = { Enabled = true },
    },
}

-- Gemcow Debug settings
-- Turning things on or off is in when a save loads or the next time you press the mark key.
-- Changing the key needs a game restart.

return {
    -- Turns the whole mod on or off.
    Enabled = true,

    -- Press this when something looks off.
    MarkKey = "PAUSE", -- Pause/Break

    Features = {
        -- Writes where you are and what's open to the log when you press the key.
        Mark = { Enabled = true },

        -- Watches for the delivery hatch only letting you select the top commission.
        HatchLogger = { Enabled = true },

        -- Writes each key you press and how long you held it. Lines start with KEY.
        KeyLogger = { Enabled = true },

        -- Writes where you are and what you're doing when it changes. Lines start with STATE.
        StateLogger = { Enabled = true },

        -- Writes what the game announces about itself. Lines start with GAME.
        GameLogger = { Enabled = true },

        -- Writes each window that opens or closes, and if it didn't announce it. Lines start with MENU.
        MenuLogger = { Enabled = true },

        -- Writes each line you can pick in a conversation, and when they change. Lines start with TALK.
        TalkLogger = { Enabled = true },

        -- Writes each yes or no window: its words, its layer and what waits for its buttons. Lines start with QUESTION.
        QuestionLogger = { Enabled = true },

        -- Writes every patch note the game has and its sections, once you open them. Lines start with NOTES.
        PatchNoteLogger = { Enabled = true },

        -- Follows the button you're pointing at when you press the mark key. Lines start with HOVER.
        HoverLogger = { Enabled = true },

        -- Counts what's still blurry behind the main menu, for the first 20 seconds. Lines start with SCENE.
        SceneLogger = { Enabled = true },

        -- Writes which mouse pointers the game uses, once, when it starts. Lines start with CURSOR.
        CursorLogger = { Enabled = true },

        -- These do nothing. They're for trying number settings in the Mod Configuration Menu.
        TestNumbers = { Whole = 50, Decimal = 0.5, Below = -3, Outside = 250 },
    },
}

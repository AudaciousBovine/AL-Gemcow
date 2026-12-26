--[[
    GameKeys
    Reads keys from the game's own settings, and translates their names. UE4SS and the game call some keys different
    things, like SPACE and SpaceBar.

    - GameKeys.For(inputAction) is the key one of the game's input actions is set to, by its name in UE4SS. Nil if it
      can't be read right now, or if UE4SS can't hear that key.
    - GameKeys.NameOf(key) is what we call a key, from the game's name for it. It works for ones UE4SS can't hear too.
    - GameKeys.QuickAction() is the game's input action for Quick Action. Nil if it hasn't loaded yet.
    - GameKeys.Quick() is the one for Quick Action, as it was when GameKeys.ReadQuick last ran.
    - GameKeys.Modifier(key) is SHIFT, CONTROL or ALT if it's one of those, on either side of the keyboard.
    - GameKeys.IsDown(key) is whether the game sees it being held. It can't while something else has the keyboard.
    - GameKeys.UNBOUND is what a key is called when there isn't one. NO_KEY is what the game's own keys are set
      to then, by the game's name for it.
    - GameKeys.PressesButtons(key) is whether the game presses the button you last clicked when you press it.
]]

local Found = require("Framework.Found")
local IsReal = require("Framework.Pieces").IsReal
local State = require("Framework.State.State")

local GameKeys = {}

GameKeys.UNBOUND = "NONE"
-- The game only lets a key take the place of another of the same kind, so this has to be one from a keyboard. Hardly any
-- have it, and SortKeybinds makes sure it does nothing on the ones that do.
GameKeys.NO_KEY = "Section"

local QUICK_NAME = "ShiftQuick" -- what the game calls Quick Action
local QUICK_DEFAULT = "LEFT_SHIFT" -- the game's default, used until the real setting has been read

-- UE4SS's names for the ones that differ. Gemcow Settings has its own list in KeyRow, since it works without Matrix.
local NAMES = {
    SpaceBar = "SPACE", BackSpace = "BACKSPACE", Enter = "RETURN", CapsLock = "CAPS_LOCK",
    LeftShift = "LEFT_SHIFT", RightShift = "RIGHT_SHIFT",
    LeftControl = "LEFT_CONTROL", RightControl = "RIGHT_CONTROL",
    LeftAlt = "LEFT_ALT", RightAlt = "RIGHT_ALT",
    Insert = "INS", Delete = "DEL", PageUp = "PAGE_UP", PageDown = "PAGE_DOWN",
    Left = "LEFT_ARROW", Right = "RIGHT_ARROW", Up = "UP_ARROW", Down = "DOWN_ARROW",
    NumPadZero = "NUM_ZERO", NumPadOne = "NUM_ONE", NumPadTwo = "NUM_TWO", NumPadThree = "NUM_THREE",
    NumPadFour = "NUM_FOUR", NumPadFive = "NUM_FIVE", NumPadSix = "NUM_SIX", NumPadSeven = "NUM_SEVEN",
    NumPadEight = "NUM_EIGHT", NumPadNine = "NUM_NINE",
    MiddleMouseButton = "MIDDLE_MOUSE_BUTTON",
    ThumbMouseButton = "XBUTTON_ONE", ThumbMouseButton2 = "XBUTTON_TWO",
    Semicolon = "OEM_ONE", Slash = "OEM_TWO", Tilde = "OEM_THREE", LeftBracket = "OEM_FOUR", Backslash = "OEM_FIVE",
    RightBracket = "OEM_SIX", Apostrophe = "OEM_SEVEN", Equals = "OEM_PLUS", Hyphen = "OEM_MINUS",
    Comma = "OEM_COMMA", Period = "OEM_PERIOD",
}
NAMES[GameKeys.NO_KEY] = GameKeys.UNBOUND
local GAME_NAMES = {}
for game, ours in pairs(NAMES) do GAME_NAMES[ours] = game end

local MODIFIERS = {
    LEFT_SHIFT = "SHIFT", RIGHT_SHIFT = "SHIFT", LEFT_CONTROL = "CONTROL", RIGHT_CONTROL = "CONTROL",
    LEFT_ALT = "ALT", RIGHT_ALT = "ALT",
}

local input -- the game's list of keys, which stays the same until the game closes
local quick = QUICK_DEFAULT

function GameKeys.For(inputAction)
    if not IsReal(input) then input = FindFirstOf("EnhancedInputLocalPlayerSubsystem") end
    if not (IsReal(input) and IsReal(inputAction)) then return nil end
    for _, key in ipairs(input:QueryKeysMappedToAction(inputAction) or {}) do
        local isPlain, name = pcall(function() return key.KeyName:ToString() end)
        if not isPlain then name = key:get().KeyName:ToString() end
        name = NAMES[name] or name:upper()
        if Key[name] or MODIFIERS[name] or name == GameKeys.UNBOUND then return name end
    end
    return nil
end

-- Ones without a name of their own here are like the game's, such as LEFT_MOUSE_BUTTON for LeftMouseButton.
function GameKeys.NameOf(key) return NAMES[key] or (key:gsub("(%l)(%u)", "%1_%2"):upper()) end

-- By the name in its settings, since its own name isn't in English.
local function FindQuick()
    for _, inputAction in ipairs(FindAllOf("InputAction") or {}) do
        local settings = IsReal(inputAction) and inputAction.PlayerMappableKeySettings
        if settings and IsReal(settings) and settings.Name:ToString() == QUICK_NAME then return inputAction end
    end
    return nil
end

function GameKeys.QuickAction() return Found.Keep("Quick Action", FindQuick) end

function GameKeys.ReadQuick() quick = GameKeys.For(GameKeys.QuickAction()) or quick end

function GameKeys.Quick() return quick end

function GameKeys.Modifier(key) return MODIFIERS[key] end

function GameKeys.IsDown(key)
    local controller = State.Player()
    if not controller then return false end
    return controller:IsInputKeyDown({ KeyName = FName(GAME_NAMES[key] or key) })
end

function GameKeys.PressesButtons(key) return key == "SPACE" or key == "RETURN" end

return GameKeys

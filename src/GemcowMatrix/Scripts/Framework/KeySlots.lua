--[[
    Key Slots
    The two keys that one of the game's own actions can have. The game saves the second with its other keys, but its
    settings only show one, and not always the first. Names are the game's own for its actions, such as PocketWatch.

    - KeySlots.First(name) is the main key, by our name for it.
    - KeySlots.Second(name) is the second, and what it was to start with. Both are GameKeys.UNBOUND if there isn't
      one.
    - KeySlots.Save(name, key) sets the second. Key is the game's name for it.
    - KeySlots.Clear(name) takes the second off.
    - KeySlots.Settings() is where the game keeps all of its keys.
    - KeySlots.Reset(name) puts both back to what they were to start with.
]]

local GameKeys = require("Framework.GameKeys")
local IsReal = require("Framework.Pieces").IsReal

local KeySlots = {}

local FIRST, SECOND, LAST = 0, 1, 4 -- the engine's numbers for them, from 0
local NOTHING = "None"
local GAMEPAD = "^Gamepad"

function KeySlots.Settings()
    local input = GameKeys.Input()
    local settings = input and input:GetUserSettings()
    if not (settings and IsReal(settings)) then error("the game's key settings weren't found") end
    return settings
end

-- The same as the game's own MapNewKey uses, but that one is always for the first.
local function Args(name, slot, key)
    return { MappingName = FName(name), Slot = slot, NewKey = { KeyName = FName(key or NOTHING) },
        HardwareDeviceId = FName(NOTHING), ProfileIdString = "", bCreateMatchingSlotIfNeeded = true,
        bDeferOnSettingsChangedBroadcast = false }
end

-- What's in a slot, and what was to start with, by the game's names.
local function In(settings, name, slot)
    local mapping = {}
    settings:GetActiveKeyProfile():K2_FindKeyMapping(mapping, Args(name, slot))
    local found = mapping.OutKeyMapping or mapping
    if not found.CurrentKey then return NOTHING, NOTHING end
    return found.CurrentKey.KeyName:ToString(), found.DefaultKey.KeyName:ToString()
end

-- The first one after the main key that isn't for a gamepad.
local function Find(settings, name)
    for slot = SECOND, LAST do
        local key, default = In(settings, name, slot)
        if not default:find(GAMEPAD) then return slot, key, default end
    end
    error("there's no room for a second key")
end

local function NameOf(key) return key == NOTHING and GameKeys.UNBOUND or GameKeys.NameOf(key) end

local function Keep(settings)
    settings:ApplySettings()
    settings:SaveSettings()
end

function KeySlots.First(name) return NameOf((In(KeySlots.Settings(), name, FIRST))) end

function KeySlots.Second(name)
    local _, key, default = Find(KeySlots.Settings(), name)
    return NameOf(key), NameOf(default)
end

function KeySlots.Save(name, key)
    local settings = KeySlots.Settings()
    settings:MapPlayerKey(Args(name, (Find(settings, name)), key), {})
    Keep(settings)
end

local function PutBack(name, slots)
    local settings = KeySlots.Settings()
    for _, slot in ipairs(slots) do settings:UnMapPlayerKey(Args(name, slot), {}) end
    Keep(settings)
end

function KeySlots.Reset(name) PutBack(name, { FIRST, (Find(KeySlots.Settings(), name)) }) end

-- The game goes back to what it was to start with if there's no key at all, so then it gets one that does nothing.
function KeySlots.Clear(name)
    local slot, _, default = Find(KeySlots.Settings(), name)
    if default == NOTHING then PutBack(name, { slot }) else KeySlots.Save(name, GameKeys.NO_KEY) end
end

return KeySlots

--[[
    Key Row
    A box for picking a key, for settings of the "key" type. It's the one the game uses for its own keys. Click it,
    then press the new key. Right-click it to unbind it, which is saved as NONE.

    - KeyRow.Class(menu) is the class to make one from.
    - KeyRow.Connect(box, key, follow, onPick, onCant, isAny) sets one up. Key is what it's set to now, by its name in
      UE4SS, which is also how it's saved. onPick gets the new one, and gives back whether it was saved. onCant gets the
      game's name for a key that can't be used. That includes Shift, Ctrl and Alt, unless isAny is true.
    - KeyRow.Dress(box, controller, owner, draw) gives back what to put in the row: the box with a keycap over it. The
      keycap is Gemcow Matrix's. Without that mod it's only the box, which shows the key as plain text. Draw is only for
      a row that shows more than the key. It gets the key, and gives back what to show.
    - KeyRow.Show(box) shows the key it's set to. Do this once it's on the page.
    - KeyRow.Redraw(box) draws its keycap again, for a row that shows more than its key.
    - KeyRow.Forget() is for when the menu has closed, so nothing touches a page that's gone.
]]

local KeyRow = {}

-- What UE4SS calls the ones the game has another name for.
local NAMES = {
    SpaceBar = "SPACE", BackSpace = "BACKSPACE", Enter = "RETURN", CapsLock = "CAPS_LOCK",
    Insert = "INS", Delete = "DEL", PageUp = "PAGE_UP", PageDown = "PAGE_DOWN",
    Left = "LEFT_ARROW", Right = "RIGHT_ARROW", Up = "UP_ARROW", Down = "DOWN_ARROW",
    MiddleMouseButton = "MIDDLE_MOUSE_BUTTON",
    ThumbMouseButton = "XBUTTON_ONE", ThumbMouseButton2 = "XBUTTON_TWO",
    NumPadZero = "NUM_ZERO", NumPadOne = "NUM_ONE", NumPadTwo = "NUM_TWO", NumPadThree = "NUM_THREE",
    NumPadFour = "NUM_FOUR", NumPadFive = "NUM_FIVE", NumPadSix = "NUM_SIX", NumPadSeven = "NUM_SEVEN",
    NumPadEight = "NUM_EIGHT", NumPadNine = "NUM_NINE",
    Semicolon = "OEM_ONE", Slash = "OEM_TWO", Tilde = "OEM_THREE", LeftBracket = "OEM_FOUR", Backslash = "OEM_FIVE",
    RightBracket = "OEM_SIX", Apostrophe = "OEM_SEVEN", Equals = "OEM_PLUS", Hyphen = "OEM_MINUS",
    Comma = "OEM_COMMA", Period = "OEM_PERIOD",
}
local MODIFIERS = {
    LeftShift = "LEFT_SHIFT", RightShift = "RIGHT_SHIFT", LeftAlt = "LEFT_ALT", RightAlt = "RIGHT_ALT",
    LeftControl = "LEFT_CONTROL", RightControl = "RIGHT_CONTROL",
}
local GAME_NAMES = {}
for _, names in ipairs({ NAMES, MODIFIERS }) do
    for game, ours in pairs(names) do GAME_NAMES[ours] = game end
end

GAME_NAMES.NONE = "None"

local UNBOUND = "NONE"
local VISIBLE, HIDDEN, CLICK_THROUGH = 0, 1, 3
local CAP_SCALE = 1.5 -- how much bigger the keycaps are than on the game's small buttons
local SEE_THROUGH = 2 -- hidden, but keeps its room, so there's still something to click

-- Look in Gemcow Matrix too, after our own files. It's in the folder beside this one.
local MODS_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][^/\\]+[/\\][^/\\]+[/\\][^/\\]+$")
package.path = package.path .. ";" .. (MODS_FOLDER or "Mods") .. "/GemcowMatrix/Scripts/?.lua"
local hasCaps, Cap = pcall(require, "Framework.Cap")
local Pieces = hasCaps and require("Framework.Pieces")
if not hasCaps then print("[GemcowSettings] Keys are plain text, since Gemcow Matrix's keycaps weren't found.\n") end

local boxes = {} -- by full name, since a new box can get the address of one that's gone
local isShowing = false -- the box also says a key was picked when this sets it

local function IsReal(object) return object ~= nil and object:IsValid() end

local function GameNameOf(box) return box.InputKeySelector.SelectedKey.Key.KeyName:ToString() end

function KeyRow.Class(menu) return menu.WBP_SettingBar_QuickMove_0_Content:GetClass() end

-- Puts the right key on the keycap.
local function DrawCap(known)
    if not known.Holder or known.Drawn == known.Key then return end
    local cap = known.Draw and known.Draw(known.Key) or Cap.Make(known.Controller, known.Owner, known.Key, CAP_SCALE)
    if known.Cap then known.Cap:RemoveFromParent() end
    Pieces.Layer(known.Holder, cap, Pieces.MIDDLE, Pieces.MIDDLE)
    known.Cap, known.Drawn = cap, known.Key
end

-- The box's own text only shows while it's waiting for a key, since that's where the game says so.
local function ShowCap(box)
    local known = boxes[box:GetFullName()]
    if not (known and known.Cap) then return end
    local isWaiting = box.InputKeySelector:GetIsSelectingKey() == true
    known.Cap:SetVisibility(isWaiting and HIDDEN or CLICK_THROUGH)
    box.InputKeySelector:SetTextBlockVisibility(isWaiting and VISIBLE or SEE_THROUGH)
end

function KeyRow.Redraw(box)
    local known = boxes[box:GetFullName()]
    if not known then return end
    known.Drawn = nil
    DrawCap(known)
    ShowCap(box)
end

function KeyRow.Forget() boxes = {} end

function KeyRow.Dress(box, controller, owner, draw)
    if not hasCaps then return box end
    local known = boxes[box:GetFullName()]
    known.Controller, known.Owner, known.Draw = controller, owner, draw
    known.Holder = Pieces.Plain("Overlay", owner)
    Pieces.Layer(known.Holder, box, Pieces.FILL, Pieces.FILL)
    DrawCap(known)
    return known.Holder
end

function KeyRow.Show(box)
    local known = boxes[box:GetFullName()]
    if not known or isShowing then return end
    isShowing = true
    local worked, problem = pcall(function()
        local name = GAME_NAMES[known.Key] or known.Key
        box.InputKeySelector:SetSelectedKey({ Key = { KeyName = FName(name) } })
    end)
    isShowing = false
    if not worked then error(problem) end
    ShowCap(box)
end

local function OnPicked(box)
    local known = boxes[box:GetFullName()]
    if not known or isShowing then return end
    local gameName = GameNameOf(box)
    local modifier = MODIFIERS[gameName]
    local key = modifier or NAMES[gameName] or gameName:upper()
    if key == known.Key then return end
    if gameName == "None" then return KeyRow.Show(box) end
    if not (Key[key] or modifier and known.IsAny) then
        known.OnCant(gameName)
    elseif known.OnPick(key) then
        known.Key = key
        DrawCap(known)
        return ShowCap(box)
    end
    KeyRow.Show(box) -- back to how it was
end

-- The box only hears left clicks, so this looks for the one the mouse is on.
local function Unbind()
    for _, known in pairs(boxes) do
        local selector = IsReal(known.Box) and known.Box.InputKeySelector
        if selector and selector:IsHovered() and selector:GetIsSelectingKey() ~= true then
            if known.Key == UNBOUND or not known.OnPick(UNBOUND) then return end
            known.Key = UNBOUND
            DrawCap(known)
            return KeyRow.Show(known.Box)
        end
    end
end
RegisterKeyBind(Key.RIGHT_MOUSE_BUTTON, function()
    if next(boxes) == nil then return end
    ExecuteInGameThread(function()
        local worked, problem = pcall(Unbind)
        if not worked then print("[GemcowSettings] Unbinding a key didn't work: " .. tostring(problem) .. "\n") end
    end)
end)

-- The game only makes the part you can click as wide as the key's name, so this makes it as big as the whole box.
local function FillBox(box)
    local selector = box.InputKeySelector
    local fit = selector:GetParent()
    local whole = fit:GetParent()
    local room = StaticConstructObject(StaticFindObject("/Script/UMG.SizeBox"), box.WidgetTree)
    if not IsReal(room) then return end
    room:SetMinDesiredWidth(whole.WidthOverride)
    room:SetMinDesiredHeight(whole.HeightOverride)
    room:SetContent(selector)
    fit:SetContent(room)
end

function KeyRow.Connect(box, key, follow, onPick, onCant, isAny)
    for name, known in pairs(boxes) do
        if not IsReal(known.Box) then boxes[name] = nil end
    end
    boxes[box:GetFullName()] = { Box = box, Key = key:upper(), OnPick = onPick, OnCant = onCant, IsAny = isAny }
    FillBox(box)
    box.InputKeySelector:SetAllowModifierKeys(false)
    box.InputKeySelector:SetAllowGamepadKeys(false)
    local path = box:GetClass():GetFullName():match("^%S+%s+(.+)$")
    follow(path, "OnKeySelected", OnPicked)
    follow(path, "OnIsSelectingKeyChanged", ShowCap)
    follow(path, "Construct", KeyRow.Show) -- the game's own step clears it, since it isn't one of the game's keys
end

return KeyRow

--[[
    Keycap Sheet
    Fills the screen with every key Gemcow can draw, to check how they look. Each one is there twice: the size on the
    settings page, then the size on the game's buttons. They're drawn by Gemcow Matrix, so it needs that mod.

    Gemcow Settings runs this file each time its button is pressed (see mod.json). It reads this and Matrix's Cap.lua
    again every time, so changes to either show here without a restart.
]]

local PLAYER_IN_SAVE, ANY_PLAYER = "BP_GCMCPlayerController_C", "PlayerController" -- the main menu has a different one
local CLICK = "OnButtonClickedEvent"
local LAYER = 2000 -- above everything else
local SIZES = { 1.5, 1 } -- the first is the same as CAP_SCALE in Gemcow Settings' KeyRow.lua
local MARGIN, NAME_WIDTH = 50, 190
local BETWEEN_SIZES, BETWEEN_KEYS, BETWEEN_LINES = 8, 34, 20
local BACKGROUND = { R = 0.004, G = 0.004, B = 0.004, A = 0.96 }

local GROUPS = {
    { "Letters", "A B C D E F G H I J K L M N O P Q R S T U V W X Y Z" },
    { "Numbers", "ONE TWO THREE FOUR FIVE SIX SEVEN EIGHT NINE ZERO" },
    { "F keys", "F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12" },
    { "Shift, Ctrl, Alt", "LEFT_SHIFT LEFT_CONTROL LEFT_ALT" },
    { "Other keys", "SPACE RETURN BACKSPACE TAB CAPS_LOCK INS DEL HOME END PAGE_UP PAGE_DOWN PAUSE" },
    { "Arrows", "LEFT_ARROW RIGHT_ARROW UP_ARROW DOWN_ARROW" },
    { "Number pad", "NUM_ZERO NUM_ONE NUM_TWO NUM_THREE NUM_FOUR NUM_FIVE NUM_SIX NUM_SEVEN NUM_EIGHT NUM_NINE "
        .. "ADD SUBTRACT MULTIPLY DIVIDE DECIMAL" },
    { "Mouse", "LEFT_MOUSE_BUTTON RIGHT_MOUSE_BUTTON MIDDLE_MOUSE_BUTTON XBUTTON_ONE XBUTTON_TWO" },
}

-- Matrix's folder is beside this mod's.
local MODS_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][^/\\]+[/\\][^/\\]+[/\\][^/\\]+$")
local MATRIX_SCRIPTS = MODS_FOLDER .. "/GemcowMatrix/Scripts/"
if not package.path:find(MATRIX_SCRIPTS, 1, true) then
    package.path = package.path .. ";" .. MATRIX_SCRIPTS .. "?.lua"
end
local Dragging = require("Framework.Dragging")
local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local Cap = dofile(MATRIX_SCRIPTS .. "Framework/Cap.lua")

-- Kept between presses, so clicks are only followed once.
local KEPT = "GemcowDebug.KeycapSheet"
local kept = package.loaded[KEPT] or {}
package.loaded[KEPT] = kept

local sheet

local function IsReal(object) return object ~= nil and object:IsValid() end

local function Player()
    local controller = FindFirstOf(PLAYER_IN_SAVE)
    if not IsReal(controller) then controller = FindFirstOf(ANY_PLAYER) end
    if not IsReal(controller) then error("there's no player yet", 0) end
    return controller
end

-- One key at each size. Gives back how wide it is too.
local function MakePair(controller, key)
    local pair, width = Pieces.Plain("HorizontalBox", sheet), 0
    for i, scale in ipairs(SIZES) do
        local gap = i > 1 and BETWEEN_SIZES or 0
        local cap, capWidth = Cap.Make(controller, sheet, key, scale)
        Pieces.NextInLine(pair, cap, gap)
        width = width + gap + capWidth
    end
    return pair, width
end

-- The group's name, then its keys, on as many lines as they need.
local function AddGroup(column, controller, name, keys, room)
    local line, used
    local function NewLine(words)
        line, used = Pieces.Plain("HorizontalBox", sheet), 0
        Pieces.NextInLine(line, Pieces.InBox(sheet, Pieces.Text(controller, words, "S"), NAME_WIDTH), 0)
        column:AddChildToVerticalBox(line):SetPadding({ Left = 0, Top = 0, Right = 0, Bottom = BETWEEN_LINES })
    end
    NewLine(name)
    for key in keys:gmatch("%S+") do
        local pair, width = MakePair(controller, key)
        if used > 0 and used + width > room then NewLine("") end
        Pieces.NextInLine(line, pair, used > 0 and BETWEEN_KEYS or 0)
        used = used + width + BETWEEN_KEYS
    end
end

local function Log(text) print("[GemcowDebug] " .. text .. "\n") end

local function Attempt(what, fn)
    local worked, problem = pcall(fn)
    if not worked then Log(what .. " didn't work: " .. tostring(problem)) end
end

local function Close()
    if kept.Sheet and IsReal(kept.Sheet) then kept.Sheet:RemoveFromParent() end
    kept.Sheet, kept.Clicked = nil, nil
end

kept.OnClick = kept.OnClick or function(button)
    if kept.Clicked == button:GetAddress() then Close() end
end

local function Open()
    local controller = Player()
    local room = Dragging.ScreenSize(controller) - MARGIN * 2 - NAME_WIDTH
    sheet = Pieces.Make(Pieces.TEXT_CLASS, controller) -- only used as something to hold the rest
    local page, column = Pieces.Plain("Overlay", sheet), Pieces.Plain("VerticalBox", sheet)
    local everywhere, button = Pieces.Handle(controller, sheet)
    Pieces.Layer(page, Pieces.Block(sheet, BACKGROUND), Pieces.FILL, Pieces.FILL)
    Pieces.Layer(page, everywhere, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(page, column, Pieces.FILL, Pieces.MIDDLE, { Left = MARGIN, Right = MARGIN })
    column:SetVisibility(Pieces.CLICK_THROUGH)
    for _, group in ipairs(GROUPS) do AddGroup(column, controller, group[1], group[2], room) end
    sheet.WidgetTree.RootWidget = page
    sheet:SetVisibility(Pieces.ONLY_INSIDE)
    Follow(Pieces.BUTTON_CLASS, CLICK, kept.OnClick, Attempt) -- first, so there's always a way to close it
    sheet:AddToViewport(LAYER)
    kept.Sheet, kept.Clicked = sheet, button:GetAddress()
end

Close()
Open()
Log("Showing every keycap.")

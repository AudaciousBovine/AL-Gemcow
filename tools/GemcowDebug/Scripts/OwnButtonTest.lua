--[[
    Own Button Test
    Puts three of Matrix's own buttons at the top right of the screen, to check how they look, light up and click. It
    needs Gemcow Matrix. The first one counts its clicks, the second is greyed out, and the third closes them.

    Gemcow Settings runs this file each time its button is pressed (see mod.json). It reads this and Matrix's
    OwnButton.lua again every time, so changes to either show here without a restart.
]]

local PLAYER_IN_SAVE, ANY_PLAYER = "BP_GCMCPlayerController_C", "PlayerController" -- the main menu has a different one
local LAYER = 2000 -- above everything else
local MENU_SCALE = 0.77 -- the game draws the main menu's buttons this much smaller
local FROM_TOP, FROM_RIGHT, BETWEEN = 40, 40, 4
local COG = "/Game/AGCMC/UIMisc/Texture/T_Icon_Cog"
local LOOKS, BUTTONS_IN_MENU = 10000, 10 -- for timing it

-- Matrix's folder is beside this mod's.
local MODS_FOLDER = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][^/\\]+[/\\][^/\\]+[/\\][^/\\]+$")
local MATRIX_SCRIPTS = MODS_FOLDER .. "/GemcowMatrix/Scripts/"
if not package.path:find(MATRIX_SCRIPTS, 1, true) then
    package.path = package.path .. ";" .. MATRIX_SCRIPTS .. "?.lua"
end
local Pieces = require("Framework.Pieces")
local OwnButton = dofile(MATRIX_SCRIPTS .. "Framework/OwnButton.lua")

-- Kept between presses, so there's only ever one set.
local KEPT = "GemcowDebug.OwnButtonTest"
local kept = package.loaded[KEPT] or {}
package.loaded[KEPT] = kept

local function Log(text) print("[GemcowDebug] [OwnButton] " .. text .. "\n") end

local function Attempt(what, fn)
    local worked, problem = pcall(fn)
    if not worked then Log(what .. " didn't work: " .. tostring(problem)) end
    return worked
end

local function Player()
    local controller = FindFirstOf(PLAYER_IN_SAVE)
    if not Pieces.IsReal(controller) then controller = FindFirstOf(ANY_PLAYER) end
    if not Pieces.IsReal(controller) then error("there's no player yet", 0) end
    return controller
end

-- By name, since one from before a save loaded is gone, and something else can be at its address.
local function Close()
    local old = kept.Path and StaticFindObject(kept.Path)
    if old and Pieces.IsReal(old) then old:RemoveFromParent() end
    kept.Path = nil
end

local function Time(button)
    local start = os.clock()
    for _ = 1, LOOKS do button:Look(0) end
    local each = (os.clock() - start) / LOOKS * 1000
    Log(string.format("One look at a button takes %.4f ms, so %d take %.3f ms a frame.", each, BUTTONS_IN_MENU,
        each * BUTTONS_IN_MENU))
end

local function Open()
    local player, clicks = Player(), 0
    local holder = Pieces.Make(Pieces.TEXT_CLASS, player) -- only used as something to hold the rest
    local column, counter = Pieces.Plain("VerticalBox", holder), nil
    counter = OwnButton.Make(holder, { Words = "Click Me", Icon = COG, OnClick = function()
        clicks = clicks + 1
        counter.Words:SetText(FText("Clicked " .. clicks))
        Log("Click " .. clicks)
    end })
    local grey = OwnButton.Make(holder, { Words = "Greyed Out", Icon = COG, OnClick = function()
        Log("WRONG: the greyed out button was clicked.")
    end })
    grey:Enable(false)
    local close = OwnButton.Make(holder, { Words = "Close Test", OnClick = function()
        Close()
        Log("Closed after " .. clicks .. " clicks.")
    end })
    local buttons = { counter, grey, close }
    for _, button in ipairs(buttons) do
        column:AddChildToVerticalBox(button.Piece):SetPadding({ Left = 0, Top = 0, Right = 0, Bottom = BETWEEN })
    end
    local page = Pieces.Plain("Overlay", holder)
    Pieces.Layer(page, column, Pieces.RIGHT, Pieces.UP, { Top = FROM_TOP, Right = FROM_RIGHT })
    column:SetRenderTransformPivot({ X = 1.0, Y = 0.0 })
    column:SetRenderScale({ X = MENU_SCALE, Y = MENU_SCALE })
    page:SetVisibility(Pieces.ONLY_INSIDE)
    column:SetVisibility(Pieces.ONLY_INSIDE)
    holder.WidgetTree.RootWidget = page
    holder:SetVisibility(Pieces.ONLY_INSIDE)
    holder:AddToViewport(LAYER)
    kept.Path = holder:GetFullName():match("^%S+%s+(.+)$")
    ExecuteInGameThreadAfterFrames(5, function() Attempt("Timing it", function() Time(close) end) end)
    OwnButton.Watch(holder, buttons, player, Attempt)
end

Close()
if Attempt("Showing the buttons", Open) then Log("Showing the test buttons.") end

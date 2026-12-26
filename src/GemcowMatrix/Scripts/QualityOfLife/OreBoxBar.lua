--[[
    Ore Box Bar
    Our own version of the bar at the top of the ore box, for sorting, filtering and discarding.

    It has a button for each one that's on the game's bar right now, so the ones you haven't unlocked aren't there.
    Clicking ours presses the game's, which is still there but see-through. IsUnlocked decides what's shown, so it's the
    only thing to change if sorting or filtering ever comes from somewhere else than a shop upgrade.
]]

local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local Press = require("Framework.Press")
local TopBar = require("Framework.TopBar")

local OreBoxBar = {}

local IsReal = Pieces.IsReal
local BOX_CLASS = "/Game/AGCMC/OreAndGem/OreStorage/BP_OreStorage.BP_OreStorage_C"
local FUNNEL = "/Game/AGCMC/UIMisc/Texture/T_FilterFunnel"
local ROW, RANK = "Buttons", 1
local SIZE, GAP = TopBar.HEIGHT, 12
local COLLAPSED, NO_ROOM = 1, 2 -- the engine's numbers for the two ways something can be hidden
local HOLDERS = { SizeBox = true, HorizontalBox = true, VerticalBox = true, Overlay = true, Border = true }

local pressed = {} -- the game's button for each of ours, by address
local ours = {} -- and the other way around

local function ClassOf(widget) return widget:GetClass():GetFName():ToString() end

-- The game hides the ones you haven't bought the upgrade for.
local function IsUnlocked(widget)
    local visibility = widget:GetVisibility()
    return visibility ~= COLLAPSED and visibility ~= NO_ROOM
end

-- Every button that's on the game's bar, from left to right.
local function Collect(widget, found)
    if not IsReal(widget) or not IsUnlocked(widget) then return end
    local class = ClassOf(widget)
    if class == "WBP_GCMCButton_C" then
        found[#found + 1] = widget
    elseif HOLDERS[class] then
        for i = 0, widget:GetChildrenCount() - 1 do Collect(widget:GetChildAt(i), found) end
    end
end

-- The filter button has its funnel in a slot of its own, so it looks like a button with nothing on it.
local function IsFilter(button)
    return button.ShowNameSlot or (not button.EnableIcon and button.Text:ToString() == "")
end

local function Copy(button, controller)
    local copy = Pieces.Make(Pieces.BUTTON_CLASS, controller)
    copy.Text = FText(button.Text:ToString())
    copy.TextWithButton, copy.EnableIcon = button.TextWithButton, button.EnableIcon
    copy.OverrideTextStyle = button.OverrideTextStyle
    copy.EnableSound = false -- the game's button makes the sound, so it doesn't play twice
    if IsReal(button.TextStyle) then copy.TextStyle = button.TextStyle end
    if IsFilter(button) then
        copy.EnableIcon, copy.Texture = true, Pieces.Load(FUNNEL)
        copy.TextWithButton = false -- an empty line of text under the picture would squash it
    elseif IsReal(button.Texture) then
        copy.Texture = button.Texture
    end
    Pieces.AddTooltip(copy, button.TooltipTextGCMC:ToString())
    return copy
end

-- The same size as the game's, if the box it's in says so.
local function SizeOf(button)
    local box = button:GetParent()
    if not IsReal(box) or ClassOf(box) ~= "SizeBox" then return SIZE, SIZE end
    return box.bOverride_WidthOverride and box.WidthOverride or SIZE,
        box.bOverride_HeightOverride and box.HeightOverride or SIZE
end

local function Forget() pressed, ours = {}, {} end

local function Draw(context, screen)
    local buttons = {}
    local row = TopBar.GameRow(screen)
    for i = 0, row:GetChildrenCount() - 1 do Collect(row:GetChildAt(i), buttons) end
    if #buttons == 0 then return TopBar.Take(ROW) end
    Forget()
    TopBar.Put(screen, ROW, RANK, function(bar)
        local line, controller = Pieces.Plain("HorizontalBox", bar), bar:GetOwningPlayer()
        for i, button in ipairs(buttons) do
            local copy = Copy(button, controller)
            Pieces.NextInLine(line, Pieces.InBox(bar, copy, SizeOf(button)), i == 1 and 0 or GAP)
            pressed[copy:GetAddress()] = { Button = button, Name = button:GetFullName() }
            ours[button:GetAddress()] = { Button = copy, Name = copy:GetFullName() }
        end
        return line
    end)
    for _, button in ipairs(buttons) do
        if button.Selected then ours[button:GetAddress()].Button:SetSelected(true) end
    end
    context.Log(("Our ore box bar has %d buttons."):format(#buttons))
end

local function Real(known)
    return known and IsReal(known.Button) and known.Button:GetFullName() == known.Name and known.Button or nil
end

function OreBoxBar.Start(context)
    local Attempt = context.Attempt

    -- Once the game is done setting its own bar up, which is also when it adds the filter button.
    local isWaiting = false
    local function DrawSoon(box)
        if isWaiting or not context.Active() then return end
        isWaiting = true
        local name = box:GetFullName()
        ExecuteInGameThreadAfterFrames(1, function()
            isWaiting = false
            Attempt("Making our ore box bar", function()
                if not IsReal(box) or box:GetFullName() ~= name or not IsReal(box.WBP_Storage) then return end
                Draw(context, box.WBP_Storage)
            end)
        end)
    end
    local function OnClick(button)
        local known = pressed[button:GetAddress()]
        local theirs = known and Real(known)
        if theirs then Press(theirs) end
    end
    -- The filter button stays lit while it's being used.
    local function OnSelected(button, isSelected)
        local mine = Real(ours[button:GetAddress()])
        if mine then mine:SetSelected(isSelected:get()) end
    end

    local function Connect()
        Attempt("Following the ore box's bar", function()
            Follow(BOX_CLASS, "UpdateLevel_AutoArrange", DrawSoon, Attempt) -- when it opens, and after an upgrade
            Follow(Pieces.BUTTON_CLASS, "OnButtonClickedEvent", OnClick, Attempt)
            Follow(Pieces.BUTTON_CLASS, "SetSelected", OnSelected, Attempt)
        end)
    end
    require("Framework.State.State").OnArrive(Connect)
    ExecuteInGameThread(Connect)

    OreBoxBar.OnSettingsChanged = function()
        if context.Active() then return end
        Forget()
        TopBar.Take(ROW)
    end
end

return OreBoxBar

--[[
    Key Hints
    Shows our keycaps in the game's own hints, such as the list in the corner, with the keys that really do it. That
    includes the ones for our features, and what else to hold. A hint for something that's unbound is hidden.

    Nearly all of the game's hints are the same piece, and it knows which keys it's for. The game's pictures are only
    hidden, so turning this off puts them back. With a gamepad, the game's hints are left alone.
]]

local Actions = require("Framework.Actions")
local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local GameKeys = require("Framework.GameKeys")
local HeldTool = require("Framework.HeldTool")
local Keycap = require("Framework.Keycap")
local KeyGroups = require("Framework.KeyGroups")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local KeyHints = {}

local IsReal = Pieces.IsReal
local HINT_CLASS = "/Game/AGCMC/Input/WBP_InputHint_Unit.WBP_InputHint_Unit_C"
local SCALE, GAP, WIDE_GAP = 1.25, 4, 12 -- the wide one is before keys that need something else held
local WORDS_GAP = 8 -- between the words and the keys
local FRAMES_FOR_SLIDERS = 2 -- a tool's hints can come before its sliders

-- Hints for something that has keys of ours, by the hint's own name. Rows are ours, from KeyGroups. Second is for a
-- tool with two sliders. Also is after the game's own key. OnlyOne is for keys that do the same thing. Names is for
-- one that the game drew a picture for, even though its key can be changed.
local BACK, FORWARD = "ToolSlidersBack1Key", "ToolSlidersForward1Key"
local BACK_2, FORWARD_2 = "ToolSlidersBack2Key", "ToolSlidersForward2Key"
local HINTS = {
    InputHint_ToolAdjust = { Rows = { BACK, FORWARD }, Second = { BACK_2, FORWARD_2 } },
    InputHint_PrecisionChiselAdjust = { Rows = { BACK, FORWARD } },
    InputHint_ProbeRadius = { Rows = { BACK, FORWARD } },
    InputHint_DrillLevel = { Rows = { BACK, FORWARD } },
    InputHint_DrillMode = { Rows = { BACK_2, FORWARD_2 }, OnlyOne = true },
    InputHint_SeparationSawRotate = { Rows = { BACK } },
    InputHint_SeparationSawTurn = { Rows = { FORWARD } },
    ["InputHint_ToolAdjust1_切换方向"] = { Rows = { BACK } },
    InputHint_CycleConsumable = { Also = { "CycleBack" } },
    ["InputHint_仓储检视矿石"] = { Names = { "InspectOre" } }, -- inspecting an ore in the ore box
}

-- The game's input action for each name that a hint can have.
local INPUT = "/Game/AGCMC/Input/InputActions/"
local PATHS = {
    InventoryWindow = INPUT .. "IA_InventoryWindow", CloseTutorial = INPUT .. "IA_CloseTutorial",
    ShowMineralTypes = INPUT .. "IA_ShowMineralTypes", CompControlMove = INPUT .. "IA_CompControlMove",
    CompControlRotate = INPUT .. "IA_CompControlRotate", CompControlScale = INPUT .. "IA_CompControlScale",
    ToolAdjust1 = INPUT .. "IA_ToolAdjust1", ToolAdjust2 = INPUT .. "IA_ToolAdjust2",
}
for _, theirs in ipairs(KeyGroups.Game) do PATHS[theirs.Name] = theirs.Path end

-- The game's pictures of a mouse, by part of their names.
local MOUSE = {
    Mouse_Left = "LEFT_MOUSE_BUTTON", LeftMouse = "LEFT_MOUSE_BUTTON",
    Mouse_Right = "RIGHT_MOUSE_BUTTON", RightMouse = "RIGHT_MOUSE_BUTTON",
    Mouse_Middle = "MIDDLE_MOUSE_BUTTON", MiddleMouse = "MIDDLE_MOUSE_BUTTON",
}

-- By the hint's full name: the hint, the name of our Line of keys, and how it was shown if we hid it. Names are used
-- because once the game deletes something, its address can belong to something else.
local drawn = {}

local function IsStill(hint, name) return IsReal(hint) and hint:GetFullName() == name end

local function Values(list)
    local values = {}
    list:ForEach(function(_, element) values[#values + 1] = element:get() end)
    return values
end

-- Which keys to show ------------------------------------------------------------

local function GameKey(name)
    if name == "ShiftQuick" then return GameKeys.Quick() end
    local path = PATHS[name]
    return path and GameKeys.For(StaticFindObject(path .. "." .. path:match("[^/]+$")))
end

local function MouseKey(picture)
    local name = picture:GetFName():ToString()
    for part, key in pairs(MOUSE) do
        if name:find(part, 1, true) then return key end
    end
    return nil
end

-- Adds a key to the list. Ones after each other that need the same thing held go together.
local function AddKeys(groups, keys)
    local key, held = keys[#keys], #keys > 1 and keys[1] or nil
    if not key or key == GameKeys.UNBOUND or held == GameKeys.UNBOUND then return false end
    local last = groups[#groups]
    if last and last.Held == held then
        last.Keys[#last.Keys + 1] = key
    else
        groups[#groups + 1] = { Held = held, Keys = { key } }
    end
    return true
end

-- Gives back whether any of the rows is in use, even if none of them has a key.
local function AddRows(groups, rows, onlyOne)
    local isOurs = false
    for _, row in ipairs(rows) do
        local keys = Actions.KeysOfRow(row)
        if keys then
            isOurs = true
            if AddKeys(groups, keys) and onlyOne then break end
        end
    end
    return isOurs
end

-- The keys in groups, or nil if it's one we don't know enough about.
local function KeysFor(definition)
    local info, groups = HINTS[definition:GetFName():ToString()] or {}, {}
    if info.Rows and AddRows(groups, info.Rows, info.OnlyOne) then
        local tool = info.Second and HeldTool.Get()
        if tool and #HeldTool.Sliders(tool) > 1 then AddRows(groups, info.Second) end
        return groups
    end
    local keys = {}
    if info.Names then
        for _, name in ipairs(info.Names) do keys[#keys + 1] = GameKey(name) or false end
    else
        for _, name in ipairs(Values(definition.InputNames)) do keys[#keys + 1] = GameKey(name:ToString()) or false end
        for _, picture in ipairs(Values(definition.Textures)) do keys[#keys + 1] = MouseKey(picture) or false end
    end
    if #keys == 0 then return nil end
    for _, key in ipairs(keys) do
        if not key then return nil end
    end
    if definition.ChordInputs and #keys == 2 then
        AddKeys(groups, keys)
    else
        for _, key in ipairs(keys) do AddKeys(groups, { key }) end
    end
    if info.Also then AddRows(groups, info.Also) end
    return groups
end

-- Drawing -----------------------------------------------------------------------

local function LineOf(hint, groups)
    local line = Pieces.Plain("HorizontalBox", hint)
    for i, group in ipairs(groups) do
        for j, key in ipairs(group.Keys) do
            local keys = j == 1 and group.Held and { group.Held, key } or { key }
            local gap = j > 1 and GAP or i > 1 and WIDE_GAP or 0
            Pieces.NextInLine(line, (Keycap.Line(hint, keys, SCALE)), gap)
        end
    end
    line:SetVisibility(Pieces.CLICK_THROUGH)
    return line
end

-- The game's own pictures and words for the keys, and our line if it's still there.
local function PiecesIn(hint, lineName)
    local theirs, line, box = {}, nil, hint.HorizontalBox_Icons
    for i = 0, box:GetChildrenCount() - 1 do
        local piece = box:GetChildAt(i)
        if lineName and piece:GetFullName() == lineName then line = piece else theirs[#theirs + 1] = piece end
    end
    return theirs, line
end

local function IsForGamepad(hint, pieces)
    local isForGamepad, pictures = false, {}
    for _, piece in ipairs(pieces) do
        if ByName.ClassOf(piece) == "WBP_InputHint_Icon_C" and IsReal(piece.Texture2D) then
            pictures[piece.Texture2D:GetAddress()] = true
        end
    end
    if next(pictures) == nil then return false end
    hint.GamepadIcons:ForEach(function(_, picture)
        if IsReal(picture:get()) and pictures[picture:get():GetAddress()] then isForGamepad = true end
    end)
    return isForGamepad
end

local function Draw(hint, isActive)
    local name = hint:GetFullName()
    local known = drawn[name] or {}
    known.Hint, drawn[name] = hint, known
    local pieces, oldLine = PiecesIn(hint, known.LineName)
    if oldLine then oldLine:RemoveFromParent() end
    known.LineName = nil
    local definition = hint.DA
    local groups = isActive and IsReal(definition) and not IsForGamepad(hint, pieces) and KeysFor(definition) or nil
    if groups or known.HidTheirs then
        for _, piece in ipairs(pieces) do piece:SetVisibility(groups and Pieces.HIDDEN or Pieces.CLICK_THROUGH) end
    end
    known.HidTheirs = groups ~= nil
    if groups and #groups > 0 then
        local line = LineOf(hint, groups)
        Pieces.NextInLine(hint.HorizontalBox_Icons, line, WORDS_GAP)
        known.LineName = line:GetFullName()
    end
    if groups and #groups == 0 then
        if not known.WasShown then known.WasShown = hint:GetVisibility() end
        hint:SetVisibility(Pieces.HIDDEN)
    elseif known.WasShown then
        hint:SetVisibility(known.WasShown)
        known.WasShown = nil
    end
end

-- The hand drill shows the same hint as the other tools, which only fits one of the two things it does. The game has
-- one for each of them that it doesn't use, so those are shown instead. They come and go with the drill's own.
local DRILL_CLASS = "/Game/AGCMC/OreAndGem/Workbench/Tool/Chisel/BP_Tool_Chisel_HandDrill.BP_Tool_Chisel_HandDrill_C"
local THEIR_DRILL_HINT = "/Game/AGCMC/Input/InputHint_ToolAdjust"
local DRILL_HINTS = { "/Game/AGCMC/Input/InputHint_DrillLevel", "/Game/AGCMC/Input/InputHint_DrillMode" }

local function SwapDrillHints(drill)
    local controller = State.Player()
    if not controller or drill.IsPhantom or drill.IsCameraState then return end -- only a picture of one
    local isShown = drill.DrillHintsActive
    if isShown then controller:SetInputHint(false, Pieces.Load(THEIR_DRILL_HINT)) end
    for _, path in ipairs(DRILL_HINTS) do controller:SetInputHint(isShown, Pieces.Load(path)) end
end

function KeyHints.Start(context)
    local function DrawOne(hint)
        context.Attempt("Drawing a key hint", function() Draw(hint, context.Active() ~= nil) end)
    end

    local function DrawAll()
        for name, known in pairs(drawn) do
            if IsStill(known.Hint, name) then DrawOne(known.Hint) else drawn[name] = nil end
        end
    end

    local function OnFilled(hint)
        if not context.Active() then return end
        DrawOne(hint)
        local info = IsReal(hint.DA) and HINTS[hint.DA:GetFName():ToString()]
        if not (info and info.Second) then return end
        local name = hint:GetFullName()
        ExecuteInGameThreadAfterFrames(FRAMES_FOR_SLIDERS, function()
            if IsStill(hint, name) then DrawOne(hint) end
        end)
    end

    local function Connect()
        context.Attempt("Following the key hints", function()
            Pieces.Class(HINT_CLASS) -- so it's loaded, since it can't be followed until then
            for _, name in ipairs({ "Init", "DisplayResolvedHint" }) do
                Follow(HINT_CLASS, name, OnFilled, context.Attempt)
            end
            Pieces.Class(DRILL_CLASS)
            Follow(DRILL_CLASS, "SetDrillHints", function(drill)
                if context.Active() then SwapDrillHints(drill) end
            end, context.Attempt)
        end)
    end
    ExecuteInGameThread(Connect)
    State.OnArrive(Connect)

    -- Keys can only be changed in the menu.
    local wasInSystem = false
    State.Follow(function()
        local isInSystem = State.Is("System")
        if wasInSystem and not isInSystem then DrawAll() end
        wasInSystem = isInSystem
    end)
    KeyHints.OnSettingsChanged = DrawAll
end

return KeyHints

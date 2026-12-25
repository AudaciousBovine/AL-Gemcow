--[[
    Preset Picker
    A window with a small preview of each preset. Clicking one selects it, and the buttons at the bottom
    load or delete the selected one.
]]

local Frames = require("Frames")
local Localization = require("Framework.Localization")
local Pieces = require("Framework.Pieces")
local PopUp = require("Framework.PopUp")
local Presets = require("Presets")

local PresetPicker = {}

local PREVIEW_WIDTH, PREVIEW_HEIGHT, PREVIEW_GAP = 264, 38, 4 -- the same as in the list of layers
local SCROLL_BAR_ROOM, LIST_HEIGHT = 14, 344

local log
local popUp = PopUp.New("Presets.Title")
local selected = 1 -- counting from the top

function PresetPicker.Start(writeLog) log = writeLog end

function PresetPicker.IsOurs(address) return popUp:IsOurs(address) end

function PresetPicker.IsOpen() return popUp:IsOpen() end

function PresetPicker.OnPress(address, attempt) return popUp:OnPress(address, attempt) end

function PresetPicker.Close()
    popUp:Close()
    selected = 1
end

-- Name(piece) is what to call it. Load(pieces) runs with the chosen preset.
function PresetPicker.Open(controller, listen, name, load)
    local all, marks = Presets.All(log), {}
    selected = math.max(1, math.min(selected, #all))

    local function ShowSelected()
        for i, mark in ipairs(marks) do
            mark:SetVisibility(i == selected and Pieces.CLICK_THROUGH or Pieces.HIDDEN)
        end
    end
    local function LoadSelected()
        local preset = all[selected]
        if not preset then return end
        PresetPicker.Close()
        load(preset.Pieces)
    end
    -- The one below takes its place, so that one's selected next.
    local function DeleteSelected()
        local preset = all[selected]
        if not preset then return end
        Presets.Delete(preset.Name)
        PresetPicker.Open(controller, listen, name, load)
    end

    popUp:Open(controller, listen, function(column)
        local window = popUp.Window
        local list = Pieces.Plain("ScrollBox", window)
        for i, preset in ipairs(all) do
            local content, outside = Pieces.Plain("Overlay", window), preset.Pieces[1]
            Pieces.Layer(content, Frames.Preview(window, controller, outside, name(outside)),
                Pieces.FILL, Pieces.FILL, { Left = Pieces.POINTER_ROOM })
            marks[i] = Pieces.Pointer(window)
            Pieces.Layer(content, marks[i], Pieces.LEFT, Pieces.MIDDLE)
            local grip, button = Pieces.Handle(controller, window)
            Pieces.Layer(content, grip, Pieces.FILL, Pieces.FILL)
            popUp:OnClick(button, function()
                selected = i
                ShowSelected()
            end)
            list:AddChild(Pieces.InBox(window, content, PREVIEW_WIDTH, PREVIEW_HEIGHT)):SetPadding(
                { Left = 0, Top = 0, Right = 0, Bottom = PREVIEW_GAP })
        end
        if #all == 0 then
            list:AddChild(Pieces.Text(controller, Localization.Text("Presets.None"), "S", nil, 1, PREVIEW_WIDTH))
        end
        local slot = column:AddChildToVerticalBox(
            Pieces.InBox(window, list, PREVIEW_WIDTH + SCROLL_BAR_ROOM, LIST_HEIGHT))
        slot:SetPadding({ Left = PopUp.SIDE, Top = 4, Right = PopUp.SIDE, Bottom = 0 })
    end, {
        { Tag = "Tip.LoadSelected", Picture = "JewelryDesign_OpenFolder", Run = LoadSelected },
        { Tag = "Tip.DeleteSelected", Picture = "TrashCan", Colour = Pieces.RED, Run = DeleteSelected },
    })
    ShowSelected()
    popUp:Place()
end

return PresetPicker

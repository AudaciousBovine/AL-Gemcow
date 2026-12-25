--[[
    Keycaps
    Shows which key presses a button, on the button itself.

    Each key's action says which button it would press right now, so this doesn't know about any menu by name. It
    looks again when something opens or closes, and when a menu shows a different item.
]]

local Actions = require("Framework.Actions")
local Follow = require("Framework.Follow")
local Keycap = require("Framework.Keycap")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local Keycaps = {}

local IsReal = Pieces.IsReal
local ITEM_PAGE_CLASS = "/Game/AGCMC/CharacterAndItem/Pages/WBP_CharacterPage_Inventory.WBP_CharacterPage_Inventory_C"

local shown = {} -- by the button's address: the button, its key, if it could be pressed, and what was put on it

function Keycaps.Start(context)
    local function Attempt(what, fn)
        local worked, problem = pcall(fn)
        if not worked then context.Log(what .. " didn't work: " .. tostring(problem)) end
    end

    -- Every button that a key would press now, by its address.
    local function Wanted()
        local wanted = {}
        if not context.Active() or Actions.AreBlocked() then return wanted end
        for _, action in ipairs(Actions.Here()) do
            local button = action.Button and action.Button()
            if button and IsReal(button) then
                wanted[button:GetAddress()] = {
                    Button = button, Key = action.Key or action.Default, CanPress = button.Button:GetIsEnabled(),
                }
            end
        end
        return wanted
    end

    local function Update()
        local wanted = Wanted()
        for address, old in pairs(shown) do
            local new = wanted[address]
            local isSame = new and new.Key == old.Key and new.CanPress == old.CanPress and IsReal(old.Put.Line)
            if not isSame then
                shown[address] = nil
                if IsReal(old.Button) then Keycap.Take(old.Put) end
            end
        end
        for address, new in pairs(wanted) do
            if not shown[address] then
                new.Put = Keycap.Put(new.Button, new.Key)
                shown[address] = new
            end
        end
    end

    -- A menu adds its buttons one at a time, so wait for the rest and then look once.
    local isWaiting = false
    local function LookSoon()
        if isWaiting then return end
        isWaiting = true
        ExecuteInGameThreadAfterFrames(1, function()
            isWaiting = false
            Attempt("Showing the keys", Update)
        end)
    end

    local function Connect()
        for _, name in ipairs({ "AddItemFunctionButton_Public", "ItemLine_Click", "ShowItem3D" }) do
            Follow(ITEM_PAGE_CLASS, name, LookSoon, Attempt)
        end
        LookSoon()
    end

    State.Follow(LookSoon)
    State.OnArrive(function() Attempt("Following the item list", Connect) end)
    ExecuteInGameThread(function() Attempt("Following the item list", Connect) end)

    Keycaps.OnSettingsChanged = LookSoon
end

return Keycaps

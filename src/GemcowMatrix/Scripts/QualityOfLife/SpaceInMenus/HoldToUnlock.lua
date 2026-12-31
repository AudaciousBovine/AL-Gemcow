--[[
    HoldToUnlock
    Holds down the button you're pointing at, for an ability, a shop upgrade or a tool upgrade. Units is the class
    of what you point at in each menu, and the name of what counts how long it's been held.

    The window that pops up beside it says to hold the mouse, with a picture of one. ShowKeys puts the key after that.
    For each menu, Tells is what the game runs when that window opens, and Path is the class that's on, if it isn't the
    unit's own. Picture is the mouse's name.
]]

local Actions = require("Framework.Actions")
local ByName = require("Framework.ByName")
local Follow = require("Framework.Follow")
local Hold = require("Framework.Hold")
local Keycap = require("Framework.Keycap")
local MouseOn = require("Framework.MouseOn")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local HoldToUnlock = {}

local IsReal = Pieces.IsReal

HoldToUnlock.Units = {
    Abilities = { Class = "WBP_Talent_C", Progress = "LearnHoldProgress",
        Tells = "SetLearnDetail", Picture = "Image_LearnHint" },
    ["Shop Upgrades"] = { Class = "WBP_HouseUpgradeFieldUnit_C", Progress = "UpgradeHoldProgress",
        Path = "/Game/AGCMC/HouseUpgrade/WBP_HouseUpgradeFieldDetail.WBP_HouseUpgradeFieldDetail_C",
        Tells = "SetValid", Picture = "Image_147" },
    ["Upgrade Tools"] = { Class = "WBP_ToolUpgradeUnit_C", Progress = "UpgradeHoldProgress",
        Tells = "SetUpgradeDetail", Picture = "Image_147" },
}

function HoldToUnlock.Use(context, kind)
    for _, unit in ipairs(FindAllOf(kind.Class) or {}) do
        local button = IsReal(unit) and IsReal(unit.WBP_GCMCButton) and unit.WBP_GCMCButton.Button
        if button and IsReal(button) and MouseOn.Ask(button) then
            local isHolding = Hold.Button(button, Actions.LastKey(), function(seconds)
                context.Log(("Held for %.1f seconds; the game counted %s."):format(seconds,
                    IsReal(unit) and tostring(unit[kind.Progress]) or "nothing"))
            end)
            context.Log(isHolding and "Holding to unlock." or Hold.CANT_SEE_KEY)
            return
        end
    end
end

-- GetKeys gives back the keys to show.
function HoldToUnlock.ShowKeys(context, menu, kind, getKeys)
    -- With a Path, it's the window itself that tells. Otherwise the unit does, and says which window.
    local function OnOpened(teller, window)
        if not context.Active() then return end
        if kind.Path then window = teller else window = window:get() end
        local keys = getKeys()
        if IsReal(window) and #keys > 0 then Keycap.PutAfter(window, window[kind.Picture], keys) end
    end

    local unitPath -- found the first time the menu opens
    local function Connect()
        if not (kind.Path or unitPath) then
            local unit = FindFirstOf(kind.Class)
            if not IsReal(unit) then return end
            unitPath = ByName.PathOf(unit:GetClass())
        end
        Follow(kind.Path or unitPath, kind.Tells, OnOpened, context.Attempt)
    end

    local wasOpen = false
    State.Follow(function()
        local isOpen = State.Top() == menu
        if isOpen and not wasOpen then context.Attempt("Following " .. menu, Connect) end
        wasOpen = isOpen
    end)
end

return HoldToUnlock

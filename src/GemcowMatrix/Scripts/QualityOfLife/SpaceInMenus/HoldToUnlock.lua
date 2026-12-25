--[[
    HoldToUnlock
    Holds down the button you're pointing at, for an ability, a shop upgrade or a tool upgrade. Units is the class
    of what you point at in each menu, and the name of what counts how long it's been held.
]]

local Hold = require("Framework.Hold")
local Pieces = require("Framework.Pieces")

local HoldToUnlock = {}

local IsReal = Pieces.IsReal
local HOLD_KEY = "SpaceBar" -- the game's name for it

HoldToUnlock.Units = {
    Abilities = { Class = "WBP_Talent_C", Progress = "LearnHoldProgress" },
    ["Shop Upgrades"] = { Class = "WBP_HouseUpgradeFieldUnit_C", Progress = "UpgradeHoldProgress" },
    ["Upgrade Tools"] = { Class = "WBP_ToolUpgradeUnit_C", Progress = "UpgradeHoldProgress" },
}

function HoldToUnlock.Use(context, kind)
    for _, unit in ipairs(FindAllOf(kind.Class) or {}) do
        local button = IsReal(unit) and IsReal(unit.WBP_GCMCButton) and unit.WBP_GCMCButton.Button
        if button and IsReal(button) and button:IsHovered() then
            local isHolding = Hold.Button(button, HOLD_KEY, function(seconds)
                context.Log(("Held for %.1f seconds; the game counted %s."):format(seconds,
                    IsReal(unit) and tostring(unit[kind.Progress]) or "nothing"))
            end)
            context.Log(isHolding and "Holding to unlock." or Hold.CANT_SEE_KEY)
            return
        end
    end
end

return HoldToUnlock

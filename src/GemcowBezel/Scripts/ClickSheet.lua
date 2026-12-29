--[[
    Click Sheet
    An invisible sheet over the whole screen while Bezel is in use, so clicks that aren't on Bezel don't press what's
    behind it. Pausing the game doesn't do that for menus.

    - ClickSheet.Set(isOn, player) puts it up or takes it down. It's safe to call again.
    - ClickSheet.IsOurs(address) says if a window is this one, so Hide UI leaves it alone.
]]

local OwnScreen = require("Framework.OwnScreen")

local ClickSheet = {}

local LAYER = 10 -- right under Bezel's first piece, and above the main menu. The pause menu is on 10 too.
local INVISIBLE = { R = 0.0, G = 0.0, B = 0.0, A = 0.0 }

local sheet

function ClickSheet.Set(isOn, player)
    local isUp = sheet ~= nil and sheet:Holder() ~= nil
    if isOn and not isUp then
        sheet = OwnScreen.New(player, LAYER)
        sheet:Cover(INVISIBLE)
    elseif not isOn and sheet then
        sheet:Remove()
        sheet = nil
    end
end

function ClickSheet.IsOurs(address)
    local holder = sheet and sheet:Holder()
    return holder ~= nil and holder:GetAddress() == address
end

return ClickSheet

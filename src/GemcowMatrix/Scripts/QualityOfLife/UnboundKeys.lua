--[[
    Unbound Keys
    Keeps the game's keys unbound. The game goes back to a key's default if it has none, so unbinding one on our
    settings screen sets it to a key that hardly any keyboard has instead (see GameKeys.NO_KEY). This makes that key do
    nothing on the ones that do.

    It doesn't have an on/off setting, since a key can still be unbound from before.
]]

local GameKeys = require("Framework.GameKeys")
local SilenceKey = require("Framework.SilenceKey")
local State = require("Framework.State.State")

local UnboundKeys = {}

function UnboundKeys.Start(context)
    State.OnArrive(function()
        context.Attempt("Turning off the key for unbound ones", function() SilenceKey(GameKeys.NO_KEY) end)
    end)
end

return UnboundKeys

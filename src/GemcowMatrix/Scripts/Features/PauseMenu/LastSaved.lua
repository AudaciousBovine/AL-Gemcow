--[[
    Last Saved
    How long ago you last saved, counting every kind of save: your own, the automatic ones and the bed's. It notes the
    time whenever the game says a save worked, so it only knows about ones since you started playing.

    - LastSaved.Start(attempt) starts listening.
    - LastSaved.Words() is a line that says it, for a question.
]]

local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local LastSaved = {}

local SAVES = "/Game/AGCMC/SaveSystem/BP_SaveSubsystem.BP_SaveSubsystem_C"
local WORKED = "Succeeded_" -- the start of its name, since the rest can change with an update

local savedAt -- in seconds, or nothing if you haven't since you started playing

local function Forget() savedAt = nil end

function LastSaved.Start(attempt)
    -- A new save or another one starts over.
    State.Follow(function()
        if State.Place() == "Main Menu" then Forget() end
    end)
    Pieces.Class(SAVES) -- so it's loaded, since it can't be followed until then
    Follow(SAVES, "LoadGame", Forget, attempt)
    Follow(SAVES, WORKED, function(_, request)
        if request:get():HasStarted() then savedAt = os.time() end -- the game checks this too
    end, attempt)
end

function LastSaved.Words()
    if not savedAt then return Text("LastSaved.Never") end
    local minutes = (os.time() - savedAt) // 60
    if minutes < 1 then return Text("LastSaved.Now") end
    if minutes == 1 then return Text("LastSaved.Minute") end
    if minutes < 60 then return Text("LastSaved.Minutes", { count = minutes }) end
    local hours = minutes // 60
    return hours == 1 and Text("LastSaved.Hour") or Text("LastSaved.Hours", { count = hours })
end

return LastSaved

--[[
    Reservations
    Which gem or ore is kept for each commission, for the Commissions Bar.

    They follow the game's save. A new one is only for now until the game saves, and loading a save goes
    back to what was kept the last time it saved.
]]

local Reservations = {}

local now = {} -- by commission: the gem or ore that's kept for it
local atLastSave = {} -- the same, from the last time the game saved

local function Copy(list)
    local copy = {}
    for commission, item in pairs(list) do copy[commission] = item end
    return copy
end

-- The gem or ore that's kept for this commission, or nil.
function Reservations.Of(commission) return now[commission] end

-- Each one is only ever kept for one commission, so this moves it if it was kept for another.
function Reservations.Keep(commission, item)
    for other, kept in pairs(now) do
        if kept == item then now[other] = nil end
    end
    now[commission] = item
end

function Reservations.LetGo(commission) now[commission] = nil end

function Reservations.OnGameSaved() atLastSave = Copy(now) end

function Reservations.OnGameLoaded() now = Copy(atLastSave) end

function Reservations.Load(saved)
    atLastSave = saved.Reserved or {}
    now = Copy(atLastSave)
end

-- The lines for the save file.
function Reservations.Saved()
    local lines = {}
    for commission, item in pairs(atLastSave) do
        table.insert(lines, ("        [%q] = %q,\n"):format(commission, item))
    end
    table.sort(lines)
    return "    Reserved = { -- commission, then gem or ore\n" .. table.concat(lines) .. "    },\n"
end

return Reservations

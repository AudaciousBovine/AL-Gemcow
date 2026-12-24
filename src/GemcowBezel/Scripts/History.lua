--[[
    History
    Remembers how the pieces were before each change, for Undo.

    Note is called just before anything is pressed. If the pieces are different from last time, that was one
    change, so holding an arrow down or dragging a piece is undone in one go.
]]

local Look = require("Look")

local History = {}

local before = {} -- oldest first
local last -- how the pieces were when they were last looked at
local limit = 20

local function Trim()
    while #before > limit do table.remove(before, 1) end
end

function History.SetLimit(number)
    limit = math.max(0, number)
    Trim()
end

function History.Note()
    local now = Look.Take()
    if last and last.Key ~= now.Key then
        table.insert(before, last)
        Trim()
    end
    last = now
end

-- Puts the pieces back to before the last change. Gives back whether there was one. Show is what puts them
-- on the screen again.
function History.Undo(show)
    History.Note()
    local taken = table.remove(before)
    if not taken then return false end
    Look.PutBack(taken)
    show()
    last = Look.Take()
    return true
end

return History

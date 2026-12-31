--[[
    Keep Following
    Follows a list of the game's functions, and keeps following them. The game can load a window again along with a
    save, and what was connected to the old one is gone then.

    KeepFollowing(what, windows, attempt) connects now, and checks again each time you arrive somewhere. What is for the
    log. Windows has each window's class, with its functions and what each one runs:

        { [BOX_CLASS] = { SelectionBegin = OnOpened, SelectionCountChanged = OnCount } }

    A function's name can be anything Follow takes. The game loads a window when it's first needed, so this loads them.
    One that's missing is logged, and the rest still work.
]]

local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

-- The list is only made once, by whoever calls this. Follow goes by what it's given to run to tell if it's connected,
-- so a new function each time would connect again and again.
return function(what, windows, attempt)
    local function Connect()
        for class, functions in pairs(windows) do
            attempt("Following " .. what, function()
                Pieces.Class(class)
                for name, run in pairs(functions) do Follow(class, name, run, attempt) end
            end)
        end
    end
    State.OnArrive(Connect)
    ExecuteInGameThread(Connect)
end

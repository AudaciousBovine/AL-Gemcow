--[[
    Opening
    How our main menu shows up when the game starts. The black screen fades out onto the scene, then the title fades
    in, then the big buttons one at a time from the top, then the rest. Each part waits for the one before it. Back
    from a save, it all fades in together.

    Opening.Play(menu, log) is for once the black screen starts lifting. Menu is from MenuPieces, with everything
    hidden. Any key or click before it's done skips to the end. That press does nothing else, since nothing can be
    clicked until it's there. If something else fades the menu first, that takes over and the rest doesn't happen.
]]

local Curtain = require("Framework.Curtain")
local Style = require("Framework.Style")

local Opening = {}

local QUICK = Style.Fade.In
local EACH_BUTTON, BETWEEN_BUTTONS = 0.4, 0.06 -- seconds. Longer than the gap, so several are fading at once.
local LONGEST = 5 -- seconds, in case it never gets to the end
-- The engine's names. The first should be all of them, but clicks are asked for too, to be sure.
local PRESSES = { "AnyKey", "LeftMouseButton", "RightMouseButton", "MiddleMouseButton" }

-- The name of what was just pressed, or nil.
local function Pressed(player)
    for _, name in ipairs(PRESSES) do
        if player:WasInputKeyJustPressed({ KeyName = FName(name) }) then return name end
    end
    return nil
end

function Opening.Play(menu, log)
    local isDone, start = false, os.clock()

    local function ShowRest()
        if not isDone then menu:FadeRest(true, QUICK, function() isDone = true end) end
    end
    local function ShowBig()
        if not isDone then menu:CascadeBig(EACH_BUTTON, BETWEEN_BUTTONS, ShowRest) end
    end
    local function ShowLogo()
        if not isDone then menu:FadeLogo(true, QUICK, ShowBig) end
    end

    -- Once a frame until it's done. Gives back whether to keep looking.
    local function Look()
        local holder = menu:Holder()
        if isDone or not holder or menu.IsHiding or os.clock() - start > LONGEST then return false end
        local press = Pressed(holder:GetOwningPlayer())
        if not press then return true end
        isDone = true
        Curtain.TakeOff()
        menu:ShowAll()
        log(("Skipped the opening after %.2f seconds, with %s."):format(os.clock() - start, press))
        return false
    end
    local function Again()
        ExecuteInGameThreadAfterFrames(1, function()
            local worked, answer = pcall(Look)
            if not worked then return log("Listening for a skip didn't work: " .. tostring(answer)) end
            if answer then Again() end
        end)
    end

    if not Curtain.WhenGone(ShowLogo) then ShowLogo() end
    Again()
end

return Opening

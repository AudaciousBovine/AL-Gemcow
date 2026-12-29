--[[
    Opening
    How our main menu shows up when the game starts. The black screen fades out onto the scene, then the title fades
    in, then the big buttons one at a time from the top, then the rest. Each part waits for the one before it. Back
    from a save, it all fades in together.

    Opening.Play(menu) is for once the black screen starts lifting. Menu is from MenuPieces, with everything hidden. If
    something else fades the menu before it's done, that takes over and the rest of this doesn't happen.
]]

local Curtain = require("Framework.Curtain")
local Style = require("Framework.Style")

local Opening = {}

local QUICK = Style.Fade.In
local EACH_BUTTON, BETWEEN_BUTTONS = 0.4, 0.06 -- seconds. Longer than the gap, so several are fading at once.

function Opening.Play(menu)
    local function ShowRest() menu:FadeRest(true, QUICK) end
    local function ShowBig() menu:CascadeBig(EACH_BUTTON, BETWEEN_BUTTONS, ShowRest) end
    local function ShowLogo() menu:FadeLogo(true, QUICK, ShowBig) end
    if not Curtain.WhenGone(ShowLogo) then ShowLogo() end
end

return Opening

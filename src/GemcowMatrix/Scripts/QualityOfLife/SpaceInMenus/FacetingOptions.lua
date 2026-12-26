--[[
    Faceting Options
    On the screen for faceting a stone, the key presses Choose Cut, and with Quick Action it presses Start Faceting,
    since that uses up the stone. Get Up already goes back to the ore box from here, the same as Choose Another Raw
    Stone, so that button is called Change Stone and shows Get Up's key.

    - FacetingOptions.Use(context, isCareful) presses one. isCareful is whether Quick Action was held.
    - FacetingOptions.Button(isCareful) is the one it would press.
    - FacetingOptions.StoneButton() is Change Stone. Both also give back how much bigger the keys on it are.
    - FacetingOptions.Start(context) gives that its shorter name, before you see it.
]]

local Follow = require("Framework.Follow")
local Pieces = require("Framework.Pieces")
local PressOnce = require("QualityOfLife.SpaceInMenus.PressOnce")
local State = require("Framework.State.State")
local Text = require("Framework.Localization").Text

local FacetingOptions = {}

FacetingOptions.NAME = "Faceting Options" -- what it's called in Menus
local CLASS = "/Game/AGCMC/OreAndGem/FacetTable/WBP_Facet_SelectMethod.WBP_Facet_SelectMethod_C"
local CHOOSE_CUT = { What = "Choosing a cut.", Button = "Button_SelectFacetMethod" }
local START = { What = "Starting to facet.", Button = "Button_StartFacet" }
local STONE = "Button_SelectOtherOre"
local KEY_SCALE = 1.5 -- these buttons have big words

-- The table keeps its last screen until there's a new one, so it can be there without showing.
local function ButtonNamed(name)
    local controller = State.Player()
    local bench = controller and controller.Pawn
    local screen = bench and Pieces.IsReal(bench) and bench.WBP_Facet_SelectMethod
    if not (screen and Pieces.IsReal(screen) and screen:IsInViewport()) then return nil end
    return screen[name], KEY_SCALE
end

function FacetingOptions.Button(isCareful) return ButtonNamed((isCareful and START or CHOOSE_CUT).Button) end

function FacetingOptions.StoneButton() return ButtonNamed(STONE) end

function FacetingOptions.Use(context, isCareful)
    if PressOnce((FacetingOptions.Button(isCareful))) then
        context.Log((isCareful and START or CHOOSE_CUT).What)
    end
end

function FacetingOptions.Start(context)
    local function OnMade(screen)
        if not context.Active() then return end
        local button, name = screen[STONE], Text("Faceting.ChangeStone")
        button.Text = FText(name) -- so the game keeps it if it draws the button again
        Pieces.ChangeText(button.WBP_GCMCText_1, name)
    end
    local function Connect()
        context.Attempt("Following the faceting screen", function()
            Pieces.Class(CLASS) -- so it's loaded, since it can't be followed until then
            Follow(CLASS, "Construct", OnMade, context.Attempt)
        end)
    end
    State.OnArrive(Connect)
    ExecuteInGameThread(Connect)
end

return FacetingOptions

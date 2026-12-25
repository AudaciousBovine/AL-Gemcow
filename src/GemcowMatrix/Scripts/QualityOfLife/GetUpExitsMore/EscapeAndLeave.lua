--[[
    EscapeAndLeave
    What Escape and the leave button do on the two faceting steps.

    The game keeps a list of open screens, each with a function Escape runs. The two steps aren't on that list, so
    Escape opened the pause menu there. SignUp puts one on it, and Cancel takes it off.

    The game also hides the leave button while you're on the "can't get up" list, and refuses its click. On these
    steps it still has a job, so it's shown again and its click is followed.
]]

local Follow = require("Framework.Follow")
local IsReal = require("Framework.Pieces").IsReal
local State = require("Framework.State.State")

local EscapeAndLeave = {}

local ESC_LIBRARY = "/Script/GCMC.Default__EscInteractionLibrary"
local LEAVE_CLICK = "BndEvt__UI_WorkPawn_WBP_Button_" -- the rest of its name can change with updates

local signedUp -- the screen that's on the game's Escape list for us, or nil
local shown = {} -- the seats' screens whose leave button we showed, by address

function EscapeAndLeave.Cancel()
    local screen = signedUp
    signedUp = nil
    if screen and IsReal(screen) then
        StaticFindObject(ESC_LIBRARY):UnregisterEscWindow(State.Player(), screen)
    end
end

-- Escape will run that function on the owner while the screen is up.
function EscapeAndLeave.SignUp(screen, owner, functionName, log)
    if signedUp then return end
    local library, controller = StaticFindObject(ESC_LIBRARY), State.Player()
    library:RegisterEscWindow(controller, screen, { Object = owner, FunctionName = FName(functionName) })
    signedUp = screen
    local read, list = pcall(function() return library:DescribeEscStack(controller):ToString() end)
    log("Escape now runs " .. functionName .. ". Escape list: " .. (read and list or "?"))
end

-- What the leave button on a seat's screen runs, or nil.
function EscapeAndLeave.ClickName(seatScreen)
    local found
    seatScreen:GetClass():ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if name:sub(1, #LEAVE_CLICK) == LEAVE_CLICK then found = name end
    end)
    return found
end

-- Runs onClick when the button's clicked, and onChange(seatScreen, isShown) when the game shows or hides it.
function EscapeAndLeave.FollowButton(seatScreen, onClick, onChange, attempt)
    local class = seatScreen:GetClass():GetFullName():match("^%S+%s+(.+)$")
    Follow(class, LEAVE_CLICK, onClick, attempt)
    Follow(class, "ShowOrHide_Button", onChange, attempt)
end

function EscapeAndLeave.ShowButton(seatScreen)
    shown[seatScreen:GetAddress()] = seatScreen
    seatScreen:ShowOrHide_Button(true)
end

-- Showing a button while its seat is being left can stop the game removing it. So once you're somewhere else, remove
-- any that are still on the screen. Current is the screen of the seat you're in, or nil.
function EscapeAndLeave.RemoveOldButtons(current, log)
    local currentAddress = current and IsReal(current) and current:GetAddress()
    for address, seatScreen in pairs(shown) do
        if address ~= currentAddress then
            shown[address] = nil
            if IsReal(seatScreen) and seatScreen:IsInViewport() then
                seatScreen:RemoveFromParent()
                log("Removed the leave button from the seat you left.")
            end
        end
    end
end

return EscapeAndLeave

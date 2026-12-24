--[[
    Mark
    The "that was weird" key. Writes a numbered note of what's going on right now.
    Each reading runs by itself, so one that fails doesn't stop the rest.
]]

local Mark = {}

local CONTROLLER_CLASS = "BP_GCMCPlayerController_C"
local HIDDEN = { [1] = true, [2] = true } -- not shown, with or without taking up space

local log
local count = 0

local function IsReal(object) return object ~= nil and object:IsValid() end

local function ClassOf(object)
    return IsReal(object) and object:GetClass():GetFName():ToString() or "none"
end

local function Line(name, fn)
    local ok, result = pcall(fn)
    log("    " .. name .. ": " .. (ok and tostring(result) or "couldn't read it (" .. tostring(result) .. ")"))
end

-- Everything the game or a mod has put straight on the screen.
local function OpenScreens()
    local seen, list = {}, {}
    for _, widget in ipairs(FindAllOf("UserWidget") or {}) do
        local ok, isOpen = pcall(function() return IsReal(widget) and widget:IsInViewport() end)
        if ok and isOpen then
            local name = ClassOf(widget) .. (HIDDEN[widget:GetVisibility()] and " (hidden)" or "")
            if not seen[name] then list[#list + 1] = name end
            seen[name] = (seen[name] or 0) + 1
        end
    end
    for i, name in ipairs(list) do
        if seen[name] > 1 then list[i] = name .. " x" .. seen[name] end
    end
    table.sort(list)
    return #list > 0 and table.concat(list, ", ") or "none"
end

function Mark.Start(context) log = context.Log end

function Mark.Write()
    count = count + 1
    log(("MARK %d at %s"):format(count, os.date("%H:%M:%S")))

    local controller = FindFirstOf(CONTROLLER_CLASS)
    if IsReal(controller) then
        Line("where you are", function() return ClassOf(controller.Pawn) end)
        Line("in your hand", function()
            local pawn = controller.Pawn
            if ClassOf(pawn) ~= "BP_Workbench_C" then return "only checked at the workbench" end
            return ClassOf(pawn["Current Tool"])
        end)
        Line("shared window", function()
            local window = controller.WBP_CharacterWindow
            if not (IsReal(window) and window:IsInViewport()) then return "closed" end
            return ("state %s, page %s"):format(window.WindowState, window.CharacterWindowField)
        end)
    else
        log("    no save is loaded")
    end
    Line("on screen", OpenScreens)
end

return Mark

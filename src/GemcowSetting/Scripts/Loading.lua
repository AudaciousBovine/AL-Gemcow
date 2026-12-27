--[[
    Loading
    Turns whole mods on and off. UE4SS decides which mods to load when the game starts, so a change
    here takes effect after a restart. It loads a mod if either of these is true:
      - its folder has a file called enabled.txt. Turning it off renames that to disabled.txt.
      - mods.txt lists it with a 1. Turning it off makes that a 0. UE4SS's own mods work this way.
]]

local Config = require("Config")
local Localization = require("Localization")

local Loading = {}

-- Finds a mod's line in mods.txt. Returns where its number is, and whether it's a 1.
local function FindInList(text, folder)
    local at = 1
    while at <= #text do
        local stop = text:find("\n", at, true) or #text + 1
        local line = text:sub(at, stop - 1)
        local before, name, number = line:match("^(%s*([^;:]-)%s*:%s*)([01])%s*$")
        if name == folder then return at + #before, number == "1" end
        at = stop + 1
    end
    return nil
end

function Loading.IsOn(modsFolder, folder)
    local _, listed = FindInList(Config.ReadFile(modsFolder .. "/mods.txt") or "", folder)
    return listed == true or Config.ReadFile(modsFolder .. "/" .. folder .. "/enabled.txt") ~= nil
end

local function SetInList(modsFolder, folder, on)
    local file = modsFolder .. "/mods.txt"
    local text = Config.ReadFile(file)
    local at, isOn = FindInList(text or "", folder)
    if not at or isOn == on then return true, nil, at ~= nil end
    local saved, problem = Config.Save(file, text, text:sub(1, at - 1) .. (on and "1" or "0") .. text:sub(at + 1))
    return saved, problem, true
end

-- Returns true, or false and what went wrong.
function Loading.Set(modsFolder, folder, on)
    local saved, problem, listed = SetInList(modsFolder, folder, on)
    if not saved then return false, problem end

    local enabled = modsFolder .. "/" .. folder .. "/enabled.txt"
    local disabled = modsFolder .. "/" .. folder .. "/disabled.txt"
    if on then
        if listed or Config.ReadFile(enabled) then return true end
        if Config.ReadFile(disabled) then
            os.rename(disabled, enabled)
        else
            local file = io.open(enabled, "wb")
            if file then file:close() end
        end
    elseif Config.ReadFile(enabled) then
        os.remove(disabled) -- one left from before would block the rename
        os.rename(enabled, disabled)
    end

    if Loading.IsOn(modsFolder, folder) ~= on then return false, Localization.Text("Problem.Files") end
    return true
end

return Loading

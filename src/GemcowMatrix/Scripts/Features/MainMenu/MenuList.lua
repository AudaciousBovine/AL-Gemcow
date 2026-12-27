--[[
    Menu List
    The buttons other mods have on our main menu, and where they go. A mod lists its own in its mod.json:

        "menuButtons": [
            { "number": 25, "name": "My Mod", "icon": "Cog", "script": "Scripts/MyWindow.lua" }
        ]

    - The number is its place, counted from the bottom up. The game's are in MainMenu, ten apart: Quit to Desktop is
      0 and Continue is 60. Ones with the same number go by name.
    - The name is plain words, or a tag from that mod's own Localization folder. The icon is optional: one of the
      game's, by its name, or one of the mod's own, by its file, such as "Assets/Icons/MyIcon.png" (see Picture).
    - The script runs inside Matrix when it's clicked, not inside the mod it came from.
    - For a button the mod already puts on the game's menu, only give the number and "onGameMenu": a list of what that
      button can say, in plain words or tags. It keeps its own icon, and clicking it presses the one on the game's menu.
      Gemcow Settings does this, since its window belongs to it, and it has to work without Matrix too.

    Any other button that's been added to the game's menu shows up right below the one it's under there.

    - MenuList.Read(log) reads every mod's mod.json. Once is enough, since mods only load when the game starts.
    - MenuList.Buttons(menu, numbers) is the list. Menu is the game's, and numbers are for its own buttons, by its
      names. Each has a Number, Words, maybe an Icon, a Click, and OnGame if it's on the game's menu.
    - MenuList.OnGame(menu, name) is one of the game's own buttons, or nil if it isn't there anymore.
]]

local Icons = require("Framework.Icons")
local Json = require("Framework.Json")
local Localization = require("Framework.Localization")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")

local MenuList = {}

local BUTTON_CLASS = "WBP_MenuButton_C"
local ITS_CLICK = "WBP_GCMCButton_" -- in the name of what a game button runs when it's clicked
local JUST_UNDER = 0.5

-- This file is in <Mods>/<this mod>/Scripts/Features/MainMenu.
local MODS_FOLDER, OWN_FOLDER = debug.getinfo(1, "S").source:gsub("^@", "")
    :match("^(.*)[/\\]([^/\\]+)[/\\][Ss]cripts[/\\]")

local listed = {} -- buttons with a script
local places = {} -- for ones that are on the game's menu: the mod's folder, their number and what they can say

local function ReadFile(path)
    local file = io.open(path, "rb")
    local text = file and file:read("a")
    if file then file:close() end
    return text
end

-- Looks through the game's folders for the one called Mods that has this mod in it.
local function FindMods(folder)
    for name, inside in pairs(folder) do
        if type(inside) == "table" then
            if name == "Mods" and inside[OWN_FOLDER] then return inside end
            local found = FindMods(inside)
            if found then return found end
        end
    end
    return nil
end

-- UE4SS loads a mod if it has an enabled.txt, or if mods.txt lists it with a 1.
local function IsOn(folder, list)
    if ReadFile(MODS_FOLDER .. "/" .. folder .. "/enabled.txt") then return true end
    for line in list:gmatch("[^\r\n]+") do
        if line:match("^%s*([^;:]-)%s*:%s*1%s*$") == folder then return true end
    end
    return false
end

local function Text(value) return type(value) == "string" and value ~= "" and value or nil end

-- One of the mod's own is loaded once there's a menu to put it on. The game's is only a path.
local function FindIcon(home, icon, menu)
    if not icon then return nil end
    if icon:lower():find("%.png$") then return Picture.From(menu, home .. "/" .. icon) end
    return icon:find("^/") and icon or Icons.Path(icon)
end

-- Gives back false if it doesn't have what it needs.
local function Add(folder, info)
    if type(info) ~= "table" or type(info.number) ~= "number" then return false end
    local home = MODS_FOLDER .. "/" .. folder
    if type(info.onGameMenu) == "table" then
        places[#places + 1] = { Home = home, Number = info.number, Names = info.onGameMenu }
        return true
    end
    if not (Text(info.name) and Text(info.script)) then return false end
    listed[#listed + 1] = { Home = home, Number = info.number, Name = info.name, Script = info.script,
        Icon = Text(info.icon) }
    return true
end

function MenuList.Read(log)
    listed, places = {}, {}
    local list = ReadFile(MODS_FOLDER .. "/mods.txt") or ""
    for folder, inside in pairs(FindMods(IterateGameDirectories() or {}) or {}) do
        local text = type(inside) == "table" and ReadFile(MODS_FOLDER .. "/" .. folder .. "/mod.json")
        -- Most mods don't have any, so only look closer at the ones that do.
        if text and text:find('"menuButtons"', 1, true) and IsOn(folder, list) then
            local info, problem = Json.Read(text)
            local buttons = type(info) == "table" and info.menuButtons
            if type(buttons) ~= "table" then
                log(folder .. "'s menu buttons can't be read: " .. (problem or "they aren't a list"))
                buttons = {}
            end
            for i, button in ipairs(buttons) do
                if not Add(folder, button) then
                    log(folder .. "'s menu button " .. i .. " needs a number, and a name with a script, or onGameMenu.")
                end
            end
        end
    end
end

function MenuList.OnGame(menu, name)
    local worked, button = pcall(function() return menu[name] end)
    return worked and button and Pieces.IsReal(button) and button or nil
end

-- Clicks one on the game's menu, the same way the game does it. Path finds it again, in case it's gone by then.
local function Press(path)
    local button, click = StaticFindObject(path), nil
    if not Pieces.IsReal(button) then error("that button is gone", 0) end
    button:GetClass():ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if name:find("^BndEvt") and name:find(ITS_CLICK, 1, true) then click = name end
    end)
    if not click then error("the game's button has no click", 0) end
    button[click](button)
end

-- The number a mod asked for, by what its button says now. The words follow the language, so they're looked up here.
local function NumberFor(words)
    for _, place in ipairs(places) do
        for _, name in ipairs(place.Names) do
            if Localization.FromMod(place.Home, Text(name)) == words then return place.Number end
        end
    end
    return nil
end

local function AddFromGame(all, button, number)
    local picture = Pieces.IsReal(button.TextureIcon) and button.TextureIcon or nil
    local path, words = button:GetFullName():match("^%S+%s+(.+)$"), button.ButtonText:ToString()
    all[#all + 1] = { Number = NumberFor(words) or number, Icon = picture, Words = words, OnGame = true,
        Click = function() Press(path) end }
end

local function AddListed(all, menu)
    for _, info in ipairs(listed) do
        all[#all + 1] = { Number = info.Number, Words = Localization.FromMod(info.Home, info.Name),
            Icon = FindIcon(info.Home, info.Icon, menu),
            Click = function() dofile(info.Home .. "/" .. info.Script) end }
    end
end

function MenuList.Buttons(menu, numbers)
    local all, known, line = {}, {}, nil
    AddListed(all, menu)
    for name, number in pairs(numbers) do
        local button = MenuList.OnGame(menu, name)
        if button then
            known[button:GetAddress()] = number
            line = line or button:GetParent()
        end
    end
    if not (line and Pieces.IsReal(line)) then return all end
    local above = math.huge
    for i = 0, line:GetChildrenCount() - 1 do
        local button = line:GetChildAt(i)
        local number = known[button:GetAddress()]
        if number then
            above = number
        elseif button:GetClass():GetFName():ToString() == BUTTON_CLASS
            and button:GetVisibility() ~= Pieces.HIDDEN then
            AddFromGame(all, button, above - JUST_UNDER)
        end
    end
    return all
end

return MenuList

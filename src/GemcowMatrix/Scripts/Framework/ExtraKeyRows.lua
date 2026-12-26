--[[
    Extra Key Rows
    Rows for the game's Keybinds page, for keys that aren't the game's.

    ExtraKeyRows.Add({ Name = "CharacterMenu", Words = "Mod.CharacterMenu", Info = "Mod.CharacterMenuKey.Info",
        Setting = "Features.CharacterMenu.Key", Context = context })
    - Name is what KeyGroups calls it, and the Row of its action, which is how it knows what else to
      hold. Words and Info are tags for its name and description.
    - Setting is where its key is in config.lua. For a key that can't be changed, use Key instead.
    - IsAny = true is for one that can be Shift, Ctrl or Alt too.
    - Context is the feature's, so there's no row while it's off. Leave it out for a row that's always there.

    ExtraKeyRows.Make(menu, attempt) makes them all, by name, for a page that just opened. Put them in the list, then
    run ExtraKeyRows.Show(). ExtraKeyRows.Redraw() is for when another key has changed, since they can share.
    ExtraKeyRows.Forget() is for when the menu has closed, so nothing touches a page that's gone.
    ExtraKeyRows.WithHint(words) is a key's description, with how to unbind it after.
    ExtraKeyRows.OnSaved is for main.lua, and runs when a key has been saved.

    Picking a key and saving it are Gemcow Settings' own parts. Without that mod, the rows only show their keys.
]]

local Actions = require("Framework.Actions")
local Follow = require("Framework.Follow")
local Keycap = require("Framework.Keycap")
local Pieces = require("Framework.Pieces")
local Text = require("Framework.Localization").Text

local ExtraKeyRows = {}

local CAP_SCALE = 1.5 -- the same as in Gemcow Settings
local SEE_THROUGH = 2 -- hidden, but keeps its room

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local modFolder = source:match("^(.*)[/\\][Ss]cripts[/\\]") or "Mods/GemcowMatrix"
local configPath = modFolder .. "/config.lua"

local all = {}
local names = {} -- by a row's full name, what puts its words on it
local boxes = {} -- the key boxes on the page that's open

-- Looked for once, when the page first opens. KeyRow is nil if Gemcow Settings isn't there.
local hasLooked, KeyRow, Config = false, nil, nil
local function FindSettings()
    if hasLooked then return end
    hasLooked = true
    package.path = package.path .. ";" .. modFolder:gsub("[^/\\]+$", "") .. "GemcowSettings/Scripts/?.lua"
    local hasRow, row = pcall(require, "KeyRow")
    local hasConfig, config = pcall(require, "Config")
    if hasRow and hasConfig then KeyRow, Config = row, config end
end

local function Tell(menu, words)
    menu.Text_SettingExplain.Text = FText(words)
    menu.Text_SettingExplain:Refresh()
end

-- The game names a row by the key box in it, so ours would be blank each time it's drawn.
local function OnRowDrawn(row)
    local PutWords = names[row:GetFullName()]
    if PutWords then PutWords() end
end

-- The keycap, with one for what else to hold if it needs that. If too many things use the key, it says so instead.
local function Caps(menu, info, key)
    local keys, isTaken = Actions.KeysOfRow(info.Name)
    if isTaken then return Keycap.Words(menu, Text("Keybinds.Taken", { key = Keycap.NameOf(key) }), CAP_SCALE) end
    return (Keycap.Line(menu, keys or { key }, CAP_SCALE))
end

local function Redraw(except)
    for _, box in ipairs(boxes) do
        if box ~= except then KeyRow.Redraw(box) end
    end
end

-- A box for picking a key, with its keycap.
local function KeyBox(menu, controller, info, attempt)
    local box = Pieces.Make(KeyRow.Class(menu):GetFullName():match("^%S+%s+(.+)$"), controller)
    local key = Config.Read(configPath, info.Setting, "string")
    if not key then error("its key wasn't found in config.lua") end
    KeyRow.Connect(box, key, function(class, name, callback) Follow(class, name, callback, attempt) end,
        function(picked)
            local isSaved, problem = Config.Write(configPath, info.Setting, picked)
            if not isSaved then
                Tell(menu, problem)
                return false
            end
            ExtraKeyRows.OnSaved()
            Redraw(box)
            return true
        end,
        function(name) Tell(menu, Text("Keybinds.CantUse", { key = name })) end, info.IsAny)
    boxes[#boxes + 1] = box
    return KeyRow.Dress(box, controller, menu, function(picked) return Caps(menu, info, picked) end)
end

local function PathOf(piece) return piece:GetClass():GetFullName():match("^%S+%s+(.+)$") end

-- Only a keycap, for a key that can't be changed. It's over a key box you can't see, so it lines up with the others.
local function OnlyCap(menu, controller, info, key)
    local holder = Pieces.Plain("Overlay", menu)
    local room = Pieces.Make(PathOf(menu.WBP_SettingBar_QuickMove_0_Content), controller)
    room:SetVisibility(SEE_THROUGH)
    Pieces.Layer(holder, room, Pieces.FILL, Pieces.FILL)
    Pieces.Layer(holder, Caps(menu, info, key), Pieces.MIDDLE, Pieces.MIDDLE)
    return holder
end

function ExtraKeyRows.WithHint(words)
    return (words ~= "" and words .. " " or "") .. Text("Keybinds.Unbind")
end

local function MakeRow(menu, controller, info, attempt)
    local path = PathOf(menu.Gameplay_QuickMove_0)
    local row = Pieces.Make(path, controller)
    local settings = info.Context and info.Context.Active()
    local content
    if info.Setting and KeyRow then
        content = KeyBox(menu, controller, info, attempt)
    else
        content = OnlyCap(menu, controller, info, info.Key or settings[info.Setting:match("[^.]+$")])
    end
    row.CanResetToDefault = false
    row.NamedSlot:SetContent(content)
    local details = Text(info.Info)
    if info.Setting and KeyRow then details = ExtraKeyRows.WithHint(details) end
    names[row:GetFullName()] = function()
        row.Text, row.DetailText = FText(Text(info.Words)), FText(details)
        row.Text_Name.Text = FText(Text(info.Words))
        row.Text_Name:Refresh()
    end
    names[row:GetFullName()]()
    Follow(path, "Construct", OnRowDrawn, attempt)
    return row
end

function ExtraKeyRows.OnSaved() end -- until main.lua sets it

function ExtraKeyRows.Redraw() Redraw() end

function ExtraKeyRows.Forget()
    names, boxes = {}, {}
    if KeyRow then KeyRow.Forget() end
end

function ExtraKeyRows.Add(info) all[#all + 1] = info end

function ExtraKeyRows.Make(menu, attempt)
    FindSettings()
    names, boxes = {}, {}
    local controller, made = menu:GetOwningPlayer(), {}
    for _, info in ipairs(all) do
        if not info.Context or info.Context.Active() then
            attempt("Adding a row for " .. info.Name, function()
                made[info.Name] = MakeRow(menu, controller, info, attempt)
            end)
        end
    end
    return made
end

-- Each box shows its key once it's on the page.
function ExtraKeyRows.Show()
    for _, box in ipairs(boxes) do KeyRow.Show(box) end
end

return ExtraKeyRows

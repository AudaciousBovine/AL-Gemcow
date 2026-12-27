--[[
    Key Rows
    The Key Bindings tab: the game's keys and ours together, in the order from KeyGroups, with a subtab for each of its
    headings. The game's names and keys come from the rows on its own page, which stays open behind ours, and
    ExtraKeyRows has ours.

    KeyRows.Sections(list, helpers) is the subtabs, for SettingsScreen. List is the game's, and helpers has Attempt, and
    Tell(words) for the bar along the bottom.

    Picking a key of ours needs Gemcow Settings. Without that mod, those rows only show their keys.
]]

local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local GameKeys = require("Framework.GameKeys")
local Icons = require("Framework.Icons")
local KeyGroups = require("Framework.KeyGroups")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")
local Text = require("Framework.Localization").Text
local KEY_ICONS = require("Features.Settings.SettingsTabs").KEY_ICONS

local KeyRows = {}

local ROW = "WBP_SettingBar_C"
local FRAMES_TO_SAVE = 2 -- for the game to start using a new key

-- What the game's own box says its key is.
local function KeyIn(box) return GameKeys.NameOf(box.InputKeySelector.SelectedKey.Key.KeyName:ToString()) end

-- The same as its box does. The box is told too, so it's right the next time we read it.
local function Save(box, name)
    local key = { KeyName = FName(name) }
    box:GetOwningPlayer():MapNewKey(box.InputName, key)
    box.InputKeySelector:SetSelectedKey({ Key = key })
end

local function CantUse(helpers) return function(name) helpers.Tell(Text("Keybinds.CantUse", { key = name })) end end

-- One of the game's. Bar is its row on the game's page, and box is what's in it.
local function MakeTheirs(page, name, theirs, group)
    local box, change, row = theirs.Box, KeyGroups.Names[name] or {}, nil
    local words = change.Tag and Text(change.Tag) or theirs.Bar.Text:ToString()
    if group and group.NoPrefix then words = KeyGroups.WithoutPrefix(words) or words end
    row = SettingRow.Keybind(page.Owner, { Name = words, Value = KeyIn(box), Default = KeyGroups.Defaults[name],
        Explain = ExtraKeyRows.WithHint(change.Info and Text(change.Info) or theirs.Bar.DetailText:ToString()),
        IsAll = true, OnChange = function(key, picked)
            local worked = page.Attempt("Changing a key", function()
                if picked then return Save(box, picked) end
                if key == GameKeys.UNBOUND then return Save(box, GameKeys.NO_KEY) end
                box:Reset()
            end)
            ExecuteInGameThreadAfterFrames(FRAMES_TO_SAVE, function()
                page.Attempt("Reading the changed key", function()
                    if not page:IsOpen() then return end
                    Actions.ReadGameKeys()
                    page:Redraw() -- one of ours may share it
                end)
            end)
            return worked
        end })
    return row
end

-- One of ours. It's drawn with what else to hold, if it shares its key.
local function MakeOurs(page, info)
    local look = { Name = Text(info.Words), Explain = Text(info.Info), Value = ExtraKeyRows.KeyOf(info) }
    local function Draw(key) return ExtraKeyRows.Caps(page.Owner, info, key) end
    if not ExtraKeyRows.CanChange(info) then
        look.Piece = Draw(look.Value)
        return SettingRow.Note(page.Owner, look)
    end
    look.Explain, look.Default = ExtraKeyRows.WithHint(look.Explain), ExtraKeyRows.DefaultOf(info)
    look.IsAny, look.Draw, look.OnCant = info.IsAny, Draw, CantUse(page)
    function look.OnChange(key)
        local isSaved, problem = ExtraKeyRows.Save(info, key)
        if not isSaved then
            page.Tell(problem)
            return false
        end
        page:Redraw()
    end
    local row = SettingRow.Keybind(page.Owner, look)
    page.Ours[#page.Ours + 1] = row
    return row
end

-- The game's rows, by its names for the keys, and in its order. Not the ones it hides, or that ours took over from.
local function ReadTheirs(list)
    local theirs, order = {}, {}
    for i = 0, list:GetChildrenCount() - 1 do
        local bar = list:GetChildAt(i)
        local isRow = bar:GetClass():GetFName():ToString() == ROW and bar:GetVisibility() ~= Pieces.HIDDEN
        local box = isRow and bar.NamedSlot:GetChildAt(0)
        if box and Pieces.IsReal(box) then
            local name = box.InputName:ToString()
            theirs[name] = { Bar = bar, Box = box }
            order[#order + 1] = name
        end
    end
    return theirs, order
end

function KeyRows.Sections(list, helpers)
    local page = { Attempt = helpers.Attempt, Tell = helpers.Tell, Ours = {} }
    function page:Open(owner)
        self.Owner, self.Path = owner, owner:GetFullName():match("^%S+%s+(.+)$")
    end
    function page:IsOpen()
        local now = StaticFindObject(self.Path)
        return Pieces.IsReal(now) and now:IsInViewport()
    end
    function page:Redraw()
        for _, row in ipairs(self.Ours) do row:Redraw() end
    end
    local theirs, order = ReadTheirs(list)
    local ours, isUsed, sections = {}, {}, {}
    for _, info in ipairs(ExtraKeyRows.All()) do ours[info.Name] = info end
    for old, new in pairs(KeyGroups.Replaced) do
        if ours[new] then theirs[old] = nil end
    end

    local function AddGroup(tag, names, group)
        local here = {}
        for _, name in ipairs(names) do
            if (ours[name] or theirs[name]) and not isUsed[name] then
                here[#here + 1], isUsed[name] = name, true
            end
        end
        if #here == 0 then return end
        sections[#sections + 1] = { Name = Text(tag), Icon = Icons.Path(KEY_ICONS[tag]), Fill = function(add, owner)
            page:Open(owner)
            for _, name in ipairs(here) do
                page.Attempt("Adding a key, " .. name, function()
                    add(ours[name] and MakeOurs(page, ours[name]) or MakeTheirs(page, name, theirs[name], group))
                end)
            end
        end }
    end
    for _, group in ipairs(KeyGroups.Groups) do AddGroup(group[1], { table.unpack(group, 2) }, group) end
    AddGroup("Keybinds.Other", order) -- any that an update adds
    return sections
end

return KeyRows

--[[
    Key Rows
    The Key Bindings tab: the game's keys and ours together, in the order from KeyGroups, with a subtab for each of its
    headings. The game's names come from the rows on its own page, which stays open behind ours, and their keys from
    KeySlots. ExtraKeyRows has ours. Each can have two.

    KeyRows.Sections(list, helpers) is the subtabs, for SettingsScreen. List is the game's, and helpers has Attempt, and
    Tell(words) for the bar along the bottom.

    Picking a key of ours needs Gemcow Setting. Without that mod, those rows only show their keys.
]]

local ActionKeys = require("Framework.ActionKeys")
local Actions = require("Framework.Actions")
local ExtraKeyRows = require("Framework.ExtraKeyRows")
local GameKeys = require("Framework.GameKeys")
local Icons = require("Framework.Icons")
local Keycap = require("Framework.Keycap")
local KeyGroups = require("Framework.KeyGroups")
local KeySlots = require("Framework.KeySlots")
local OwnKeyPair = require("Framework.OwnKeyPair")
local Pieces = require("Framework.Pieces")
local SettingRow = require("Framework.SettingRow")
local Text = require("Framework.Localization").Text
local KEY_ICONS = require("Features.Settings.SettingsTabs").KEY_ICONS

local KeyRows = {}

local ROW = "WBP_SettingBar_C"
local FRAMES_TO_SAVE = 2 -- for the game to start using a new key

-- Always Escape, so there's nothing to change. It's only on the page so you can see what else it's used for.
ExtraKeyRows.Add({
    Name = "ClosePause", Words = "Keybinds.ClosePause", Info = "Keybinds.ClosePause.Info", Key = "ESCAPE",
})

-- What the game's own box says its key is. It can be the second one, so this is only for when KeySlots can't tell.
local function KeyIn(box) return GameKeys.NameOf(box.InputKeySelector.SelectedKey.Key.KeyName:ToString()) end

local function FirstOf(page, name, box)
    local first
    page.Attempt("Reading the first key for " .. name, function() first = KeySlots.First(name) end)
    return first or KeyIn(box)
end

-- The same as the game's own box does.
local function Save(box, name) box:GetOwningPlayer():MapNewKey(box.InputName, { KeyName = FName(name) }) end

local function CantUse(helpers) return function(name) helpers.Tell(Text("Keybinds.CantUse", { key = name })) end end

-- The game's second key, and what it was to start with. Not one that ours took over.
local function SecondOf(page, name)
    local second, default = GameKeys.UNBOUND, GameKeys.UNBOUND
    page.Attempt("Reading the second key for " .. name, function() second, default = KeySlots.Second(name) end)
    if second == default and page.IsOurs[KeyGroups.Freed[name]] then return GameKeys.UNBOUND, GameKeys.UNBOUND end
    return second, default
end

-- Place is which of the two was picked, or nothing if both are being reset.
local function SaveTheirs(box, name, key, picked, place)
    if place == 1 then return Save(box, key == GameKeys.UNBOUND and GameKeys.NO_KEY or picked) end
    if not place then return KeySlots.Reset(name) end
    if key == GameKeys.UNBOUND then KeySlots.Clear(name) else KeySlots.Save(name, picked) end
end

local function TellSame(page, key) page.Tell(Text("Keybinds.SameKey", { key = Keycap.NameOf(key) })) end

-- One of the game's. Bar is its row on the game's page, and box is what's in it.
local function MakeTheirs(page, name, theirs, group)
    local box, change = theirs.Box, KeyGroups.Names[name] or {}
    local words = change.Tag and Text(change.Tag) or theirs.Bar.Text:ToString()
    if group and group.NoPrefix then words = KeyGroups.WithoutPrefix(words) or words end
    local second, secondDefault = SecondOf(page, name)
    local default = KeyGroups.Defaults[name]
    return SettingRow.KeyPair(page.Owner, { Name = words, Value = OwnKeyPair.Both(FirstOf(page, name, box), second),
        Default = default and OwnKeyPair.Both(default, secondDefault), IsAll = true,
        Explain = ExtraKeyRows.WithHint(change.Info and Text(change.Info) or theirs.Bar.DetailText:ToString()),
        OnChange = function(keys, picked, place)
            local first, other = OwnKeyPair.Split(keys)
            if place and first == other and first ~= GameKeys.UNBOUND then
                TellSame(page, first)
                return false
            end
            local worked = page.Attempt("Changing a key", function()
                SaveTheirs(box, name, place == 2 and other or first, picked, place)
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
end

-- One of ours. Each key is drawn with what else to hold, if it's shared.
local function MakeOurs(page, info)
    local look = { Name = Text(info.Words), Explain = Text(info.Info), Value = ExtraKeyRows.KeyOf(info),
        Width = SettingRow.PAIR.Width, WrapAt = SettingRow.PAIR.WrapAt }
    local function Draw(key) return ExtraKeyRows.Caps(page.Owner, info, key) end
    if not ExtraKeyRows.CanChange(info) then
        look.Piece = Draw(look.Value)
        return SettingRow.Note(page.Owner, look)
    end
    look.Value = OwnKeyPair.Both(look.Value, ExtraKeyRows.SecondOf(info))
    look.Default = OwnKeyPair.Both(ExtraKeyRows.DefaultOf(info), GameKeys.UNBOUND)
    look.Explain = ExtraKeyRows.WithHint(look.Explain)
    look.IsAny, look.Draw, look.OnCant = info.IsAny, Draw, CantUse(page)
    function look.OnChange(keys, _, place)
        local first, second = OwnKeyPair.Split(keys)
        if place and ActionKeys.IsSame(first, second) then
            TellSame(page, place == 1 and first or second)
            return false
        end
        local isSaved, problem = ExtraKeyRows.Save(info, first, second)
        if not isSaved then
            page.Tell(problem)
            return false
        end
        page:Redraw()
    end
    local row = SettingRow.KeyPair(page.Owner, look)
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
    local page = { Attempt = helpers.Attempt, Tell = helpers.Tell, Ours = {}, IsOurs = {} }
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
    for _, info in ipairs(ExtraKeyRows.All()) do ours[info.Name], page.IsOurs[info.Name] = info, true end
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

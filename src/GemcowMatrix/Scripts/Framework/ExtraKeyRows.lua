--[[
    Extra Key Rows
    The keys on our Keybinds page that aren't the game's. KeyRows makes the rows.

    ExtraKeyRows.Add({ Name = "CharacterMenu", Words = "Mod.CharacterMenu", Info = "Mod.CharacterMenuKey.Info",
        Setting = "Features.CharacterMenu.Key", Context = context })
    - Name is what KeyGroups calls it, and the Row of its action, which is how it knows what else to
      hold. Words and Info are tags for its name and description.
    - Setting is where its key is in config.lua. For a key that can't be changed, use Key instead.
    - IsAny = true is for one that can be Shift, Ctrl or Alt too.
    - Context is the feature's, so there's no row while it's off. Leave it out for a row that's always there.

    ExtraKeyRows.All() is the ones to show now, as they were given to Add.
    ExtraKeyRows.CanChange(info) is whether its key can be changed. That needs Gemcow Setting.
    ExtraKeyRows.KeyOf(info) and DefaultOf(info) are its key now and at first. SecondOf(info) is its second key, which
    starts out unbound.
    ExtraKeyRows.Save(info, key, second) saves them, or only the first, and gives back whether it worked and what went
    wrong.
    ExtraKeyRows.Caps(owner, info, key) draws one.
    ExtraKeyRows.WithHint(words) is a key's description, with how to unbind it after.
]]

local Actions = require("Framework.Actions")
local GameKeys = require("Framework.GameKeys")
local Keycap = require("Framework.Keycap")
local OurSettings = require("Framework.OurSettings")
local Text = require("Framework.Localization").Text

local ExtraKeyRows = {}

local CAP_SCALE = 1.5 -- the same as in Gemcow Setting

local all = {}

-- The keycap, with one for what else to hold if it needs that. If too many things use the key, it says so instead.
function ExtraKeyRows.Caps(owner, info, key)
    local keys, isTaken = Actions.KeysOfRow(info.Name, key)
    if isTaken then return Keycap.Words(owner, Text("Keybinds.Taken", { key = Keycap.NameOf(key) }), CAP_SCALE) end
    return (Keycap.Line(owner, keys or { key }, CAP_SCALE))
end

function ExtraKeyRows.CanChange(info) return info.Setting ~= nil and OurSettings.IsReady() end

function ExtraKeyRows.KeyOf(info)
    if info.Key then return info.Key end
    if OurSettings.IsReady() then return OurSettings.Read(info.Setting) end
    return info.Context.Active()[info.Setting:match("[^.]+$")] or error("its key wasn't found in config.lua", 0)
end

function ExtraKeyRows.DefaultOf(info) return OurSettings.About(info.Setting).default end

-- Where the second key is in config.lua, from mod.json.
local function SecondSetting(info) return OurSettings.About(info.Setting).second end

-- An older config.lua doesn't have any.
function ExtraKeyRows.SecondOf(info)
    local worked, key = pcall(OurSettings.Read, SecondSetting(info))
    return worked and key or GameKeys.UNBOUND
end

-- Only what's different, since each one is saved by itself.
function ExtraKeyRows.Save(info, key, second)
    if second and second ~= ExtraKeyRows.SecondOf(info) then
        local isSaved, problem = OurSettings.Save(SecondSetting(info), second)
        if not isSaved then return false, problem end
    end
    if key == ExtraKeyRows.KeyOf(info) then return true end
    return OurSettings.Save(info.Setting, key)
end

function ExtraKeyRows.WithHint(words)
    return (words ~= "" and words .. " " or "") .. Text("Keybinds.Unbind")
end

function ExtraKeyRows.Add(info) all[#all + 1] = info end

function ExtraKeyRows.All()
    local now = {}
    for _, info in ipairs(all) do
        if not info.Context or info.Context.Active() then now[#now + 1] = info end
    end
    return now
end

return ExtraKeyRows

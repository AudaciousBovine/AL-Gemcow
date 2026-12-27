--[[
    Keys Page
    The last subtab of every mod with key settings, in Gemcow's look. Its keys are greyed out while their feature is
    off, and so is the whole subtab if they all are.

    A key belongs to the on/off setting beside it in the config: "Crouch.Key" goes with "Crouch.Enabled". One without
    that is always on.

    - KeysPage.New(mod) is one. page.Settings is what goes on it, for whoever sorts the mod's settings to fill.
    - page:Fill(makeRow) gives back what fills it (see SettingsScreen). makeRow(setting, owner) makes a row.
    - page:IsOn() is whether any of its keys can be used.
    - page:Refresh() greys out the right ones again, after a setting has changed.
]]

local Localization = require("Localization")
local SettingRow = require("Framework.SettingRow")
local Tools = require("Tools")

local KeysPage = {}
KeysPage.__index = KeysPage

function KeysPage.New(mod) return setmetatable({ Mod = mod, Settings = {}, Rows = {} }, KeysPage) end

-- The on/off setting a key goes with, or nil.
local function FeatureOf(mod, key)
    local group = key.Path and key.Path:match("^(.*%.)[^.]+$")
    if not group then return nil end
    for _, setting in ipairs(mod.Settings) do
        if setting.Path == group .. "Enabled" then return setting end
    end
    return nil
end

function KeysPage:IsOn()
    for _, setting in ipairs(self.Settings) do
        local feature = not setting.Header and FeatureOf(self.Mod, setting)
        if not setting.Header and (not feature or feature.Value ~= false) then return true end
    end
    return false
end

function KeysPage:Refresh()
    for setting, made in pairs(self.Rows) do
        local feature = FeatureOf(self.Mod, setting)
        local isOn = not feature or feature.Value ~= false
        made.Row:Enable(isOn)
        made.Row.Explain = isOn and made.Explain or Localization.Text("Keys.FeatureOff", { feature = feature.Name })
    end
end

function KeysPage:Fill(makeRow)
    return function(add, owner)
        for i, setting in ipairs(self.Settings) do
            Tools.Attempt("Adding " .. (setting.Header or setting.Name), function()
                if setting.Header then return add(SettingRow.Heading(owner, setting.Header, i > 1)) end
                local row = makeRow(setting, owner)
                add(row)
                if not setting.Problem then self.Rows[setting] = { Row = row, Explain = row.Explain } end
            end)
        end
        self:Refresh()
    end
end

return KeysPage

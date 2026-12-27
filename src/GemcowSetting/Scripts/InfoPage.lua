--[[
    Info Page
    The first subtab of every mod in Gemcow's look: Load Mod, then what the mod is. Anything the mod doesn't say is left
    out.

    InfoPage.Fill(mod, addLoad) gives back what fills it (see SettingsScreen). AddLoad(add, owner) adds the Load Mod
    row, for a mod that has one.
]]

local Localization = require("Localization")
local SettingRow = require("Framework.SettingRow")

local InfoPage = {}

local Say = Localization.Text

function InfoPage.Fill(mod, addLoad)
    return function(add, owner)
        if addLoad then addLoad(add, owner) end
        -- The page's title is already its name, unless its tab is called something else.
        local heading = mod.TabName and mod.Name or mod.Subtitle
        if heading then add(SettingRow.Heading(owner, heading, addLoad ~= nil)) end
        if mod.Version then add(SettingRow.Text(owner, Say("Info.Version", { version = mod.Version }))) end
        if mod.Author then add(SettingRow.Text(owner, Say("Info.Author", { author = mod.Author }))) end
        if mod.Description then add(SettingRow.Text(owner, mod.Description)) end
        if mod.Problem then
            add(SettingRow.Note(owner, { Name = Say("Menu.CantRead"), Explain = mod.Problem }))
        elseif not (mod.IsManager or mod.HasSettings) then
            add(SettingRow.Note(owner, { Name = Say("Menu.NoSettings"), Explain = Say("Menu.NoSettings.Info") }))
        end
    end
end

return InfoPage

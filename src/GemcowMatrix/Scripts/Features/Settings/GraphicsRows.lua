--[[
    Graphics Rows
    What's different about the graphics settings. The preset isn't a setting of its own. It only picks all the others,
    and says Custom when they don't match.

    - GraphicsRows.AddPreset is for its row on the game's page (see Specials in GameRows).
    - GraphicsRows.Tell(window) is for after something's been saved. The game's page behind ours keeps what the graphics
      were when it opened, and the words about DirectX, so it has to look at them again.
]]

local GameRows = require("Features.Settings.GameRows")
local SettingRow = require("Framework.SettingRow")

local GraphicsRows = {}

local CUSTOM = "-1"
local QUALITY = "^sg%." -- how the names start of the ones a preset picks

function GraphicsRows.AddPreset(rows, bar, add, owner, group)
    local picks = {}
    for _, item in ipairs(group.Items) do
        if item.Name:find(QUALITY) then picks[#picks + 1] = item end
    end
    local function Now()
        local first = rows:Now(picks[1])
        for _, item in ipairs(picks) do
            if rows:Now(item) ~= first then return CUSTOM end
        end
        return first
    end
    local row = SettingRow.Choice(owner, { Name = bar.Text:ToString(), Explain = bar.DetailText:ToString(),
        Value = Now(), Options = GameRows.Options(bar.NamedSlot:GetChildAt(0)), OnChange = function(value)
            if value == CUSTOM then return false end -- there's nothing to pick
            for _, item in ipairs(picks) do rows:Pick(item, value) end
            rows:Refresh()
        end })
    add(row)
    rows:Watch(row, Now)
end

function GraphicsRows.Tell(window)
    if not window then return end
    window:CaptureQualityBaseline()
    window:RefreshGraphicsAPIStatus()
end

return GraphicsRows

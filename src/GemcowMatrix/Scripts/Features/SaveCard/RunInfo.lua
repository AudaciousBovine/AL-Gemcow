--[[
    Run Info
    How the save you're playing is going, read from the game. Only works while a save is loaded.

    - RunInfo.Name() is what the save is called, without what the game adds to an automatic one.
    - RunInfo.Rows(owner, log) is your funds, license and codex, as rows for DifficultyPanels.Rows. One that can't be
      read is left out, and the log says why. Owner is any window, to load our own icon for.
]]

local Icons = require("Framework.Icons")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local SaveNames = require("Features.SaveSystem.SaveNames")
local Text = require("Framework.Localization").Text

local RunInfo = {}

local TEXTS = "/Script/Engine.Default__KismetTextLibrary"
local FUNDS = "Currency_MillennialNote"
local MOST_DIGITS = 324 -- the engine's own number for no limit
-- What the game calls each license in its list of words, from the lowest level.
local LICENSE_WORDS = "/Game/AGCMC/UIMisc/StringTable_ReputationLicense.StringTable_ReputationLicense"
local LICENSES = { "Copper", "Silver", "Gold", "Crystal", "Emerald", "Sapphire", "Ruby", "Diamond", "Master" }
local LOCKED = "Locked_3_87CE7C1C4A1957ABBB9790810513A485"
local NOT_FOUND = "^Tutorial_" -- on the codex too, but not something you find
local ENDINGS = { "DAILYSAVE", "AUTOSAVE", "CHECKPOINT" }

local function Get(class)
    local object = FindFirstOf(class)
    if not Pieces.IsReal(object) then error(class .. " wasn't found", 0) end
    return object
end

-- With commas, or whatever your language uses.
local function Number(number)
    return StaticFindObject(TEXTS):Conv_IntToText(number, false, true, 1, MOST_DIGITS):ToString()
end

local function Funds()
    local amount = 0
    Get("BP_CharacterSubsystem_C").Currencys:ForEach(function(currency, value)
        if currency:get():GetFName():ToString() == FUNDS then amount = value:get() end
    end)
    return Number(amount)
end

local function License()
    local level = Get("BP_CharacterSubsystem_C").SumReputationLevel
    local key = LICENSES[level]
    if not key then error("there's no license for level " .. tostring(level), 0) end
    return StaticFindObject(TEXTS):TextFromStringTable(FName(LICENSE_WORDS), key):ToString()
end

local function Codex()
    local count = 0
    Get("BP_CodexSubsystem_C").CodexItemStates:ForEach(function(name, state)
        if not state:get()[LOCKED] and not name:get():ToString():find(NOT_FOUND) then count = count + 1 end
    end)
    return Text("SaveCard.Found", { count = Number(count) })
end

-- Ours is one of our own icons, and Icon is instead of it if it can't be loaded. ValueIcon goes beside the value.
local ROWS = {
    { Tag = "SaveCard.Funds", Icon = "Cash_BagMoney", ValueIcon = "Coin1", Read = Funds },
    { Tag = "SaveCard.License", Icon = "License", Read = License },
    { Tag = "SaveCard.Codex", Ours = "Icons/UI_Icon_BookGem3", Icon = "IllustrationHandbook", Read = Codex },
}

function RunInfo.Name()
    local name = Get("EMSObject").CurrentSaveGameName:ToString()
    for _, ending in ipairs(ENDINGS) do
        local short = name:match("^(.-)[%s_%-]*" .. ending .. "[%s_%-]*%d*$")
        if short and short ~= "" then return SaveNames.ToShown(short) end
    end
    return SaveNames.ToShown(name)
end

function RunInfo.Rows(owner, log)
    local rows = {}
    for _, row in ipairs(ROWS) do
        local worked, value = pcall(row.Read)
        if worked then
            rows[#rows + 1] = { Label = Text(row.Tag), Value = value,
                Icon = row.Ours and Picture.Load(owner, row.Ours) or Icons.Path(row.Icon),
                ValueIcon = row.ValueIcon and Icons.Path(row.ValueIcon) }
        else
            log(Text(row.Tag) .. " couldn't be read: " .. tostring(value))
        end
    end
    return rows
end

return RunInfo

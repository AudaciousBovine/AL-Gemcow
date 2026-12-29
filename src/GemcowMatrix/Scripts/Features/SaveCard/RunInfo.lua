--[[
    Run Info
    How the save you're playing is going, read from the game. That only works while a save is loaded, but the rows can
    also be for one that we wrote down (see SaveNotes).

    - RunInfo.Playthrough() is which playthrough it is, by the name of its files (see PlaythroughNames).
    - RunInfo.Rows(owner, log, note) is your funds, license and codex, as rows for IconRow. One that can't be read is
      left out, and the log says why. Owner is any window, to load our own icon for. Note is for a save that isn't the
      one you're playing. RunInfo.Named(owner, log, note) is the same ones by name: Funds, License and Codex.
    - RunInfo.Funds(from) is how much you have of each kind of money, by its Key in RunInfo.MONEY. RunInfo.Codex(from)
      is how many you've found. From is whatever part of the game has them. The game's save object has both.
    - RunInfo.Now() is the day, counted from 1, and the time in minutes.
    - RunInfo.IsTimeLost() is whether you've lost track of time, from being near Anachronite. The game hides its clock.
]]

local Icons = require("Framework.Icons")
local LicenseLook = require("Features.SaveCard.LicenseLook")
local Picture = require("Framework.Picture")
local Pieces = require("Framework.Pieces")
local SaveNames = require("Features.SaveSystem.SaveNames")

local RunInfo = {}

-- Every kind of money on the cards, in order. Key is what it's called in a note, and Game is the game's name for it.
RunInfo.MONEY = {
    { Key = "Funds", Game = "Currency_MillennialNote", Icon = "Coin1" },
}

local ORDER = { "Funds", "License", "Codex" }
local TEXTS = "/Script/Engine.Default__KismetTextLibrary"
local MOST_DIGITS = 324 -- the engine's own number for no limit
local FUNDS_ICON, LICENSE_ICON, CODEX_ICON = "Cash_BagMoney", "License", "IllustrationHandbook"
local OUR_CODEX_ICON = "Icons/UI_Icon_BookGem3" -- instead of that one, if it can be loaded
local LOCKED = "Locked_3_87CE7C1C4A1957ABBB9790810513A485"
local MINUTES = 1440 -- in a day
local TIME_LOST = 0.001 -- how strong it has to be for the game to hide its clock
local NOT_FOUND = "^Tutorial_" -- on the codex too, but not something you find

local function Get(class)
    local object = FindFirstOf(class)
    if not Pieces.IsReal(object) then error(class .. " wasn't found", 0) end
    return object
end

-- With commas, or whatever your language uses.
local function Number(number)
    return StaticFindObject(TEXTS):Conv_IntToText(number, false, true, 1, MOST_DIGITS):ToString()
end

function RunInfo.Funds(from)
    local has, amounts = {}, {}
    from.Currencys:ForEach(function(currency, value) has[currency:get():GetFName():ToString()] = value:get() end)
    for _, money in ipairs(RunInfo.MONEY) do amounts[money.Key] = has[money.Game] or 0 end
    return amounts
end

function RunInfo.Codex(from)
    local count = 0
    from.CodexItemStates:ForEach(function(name, state)
        if not state:get()[LOCKED] and not name:get():ToString():find(NOT_FOUND) then count = count + 1 end
    end)
    return count
end

function RunInfo.Now()
    local clock = Get("BP_TimeSubsystem_C")
    local day = math.floor(clock:GetCurrentTotalDays()) + 1 -- the game counts from 0
    return day, math.floor(clock.CurrentTime) % MINUTES
end

function RunInfo.IsTimeLost()
    local screen = FindFirstOf("UI_Resident_C")
    return Pieces.IsReal(screen) and screen.HourbanePlayerIntensity > TIME_LOST
end

function RunInfo.Playthrough()
    return (SaveNames.Split(Get("EMSObject").CurrentSaveGameName:ToString()))
end

function RunInfo.Named(owner, log, note)
    local named = {}
    local function Add(name, make)
        local worked, row = pcall(make)
        if worked then named[name] = row else log("The " .. name:lower() .. " couldn't be read: " .. tostring(row)) end
    end
    Add("Funds", function()
        local amounts, values = note or RunInfo.Funds(Get("BP_CharacterSubsystem_C")), {}
        for i, money in ipairs(RunInfo.MONEY) do
            values[i] = { Icon = Icons.Path(money.Icon), Value = Number(amounts[money.Key] or 0) }
        end
        return { Icon = Icons.Path(FUNDS_ICON), More = values }
    end)
    Add("License", function()
        local level = note and note.License or Get("BP_CharacterSubsystem_C").SumReputationLevel
        return { Icon = Icons.Path(LICENSE_ICON), Value = LicenseLook.Name(level),
            Colour = LicenseLook.Colour(level) }
    end)
    Add("Codex", function()
        local count = note and note.Codex or RunInfo.Codex(Get("BP_CodexSubsystem_C"))
        return { Icon = Picture.Load(owner, OUR_CODEX_ICON) or Icons.Path(CODEX_ICON), Value = Number(count) }
    end)
    return named
end

function RunInfo.Rows(owner, log, note)
    local named, rows = RunInfo.Named(owner, log, note), {}
    for _, name in ipairs(ORDER) do rows[#rows + 1] = named[name] end
    return rows
end

return RunInfo

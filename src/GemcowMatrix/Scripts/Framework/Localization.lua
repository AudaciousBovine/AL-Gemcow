--[[
    Localization
    Every word a mod shows has a tag, like "Commissions.Reserve". The words themselves are in the
    mod's Localization folder, in one file for each language, named after the game's code for it:

        en  zh  zh-Hant  es  de  fr  ja  ko  ru  pt-BR

    To translate a mod, copy en.json, name the copy after the language (fr.json for French), and
    change the words on the right. Leave the tags on the left as they are. Words in { } are filled
    in by the mod, and can be moved to wherever they fit.

    A tag that's missing from a language uses the English words. One that's missing from English
    too shows the tag itself, so it's easy to spot.
]]

local Json = require("Framework.Json")

local Localization = {}

local FALLBACK = "en"
local LANGUAGES = "/Script/Engine.Default__KismetInternationalizationLibrary"
local ASK_AGAIN = 1 -- in seconds, so a screen full of words only asks for the language once

local source = debug.getinfo(1, "S").source:gsub("^@", "")
local matrixFolder = source:match("^(.*)[/\\][Ss]cripts[/\\]")
local modFolder = matrixFolder -- whose words these are

local files = {} -- what's been read so far, by path; false if there's no file
local language, askedAt

local function Language()
    if language and os.clock() - askedAt < ASK_AGAIN then return language end
    local worked, answer = pcall(function()
        local name = StaticFindObject(LANGUAGES):GetCurrentLanguage()
        return type(name) == "string" and name or name:ToString()
    end)
    language, askedAt = worked and answer ~= "" and answer or FALLBACK, os.clock()
    return language
end

-- For when the language has just changed.
function Localization.AskAgain() language = nil end

local function Words(folder, code)
    local path = folder .. "/Localization/" .. code .. ".json"
    if files[path] == nil then
        files[path] = false
        local file = io.open(path, "rb")
        if file then
            local words, problem = Json.Read(file:read("a"))
            file:close()
            if type(words) == "table" then
                files[path] = words
            else
                print(("[Localization] %s can't be used. It has a mistake on %s.\n"):format(path, problem or "line 1"))
            end
        end
    end
    return files[path]
end

-- "zh-Hant" looks in zh-Hant, then zh, then English.
local function Find(folder, tag)
    local code = Language()
    while code do
        local words = Words(folder, code)
        if words and type(words[tag]) == "string" then return words[tag] end
        code = code:match("^(.+)%-[^-]+$")
    end
    local english = Words(folder, FALLBACK)
    return english and type(english[tag]) == "string" and english[tag] or nil
end

-- For another mod that uses this file: where its own words are. Matrix's are used for any it doesn't have.
function Localization.UseFolder(folder) modFolder = folder end

-- The words for one of the mod's own tags. Values fill in the { } parts: { held = 1 } for {held}.
function Localization.Text(tag, values)
    local words = Find(modFolder, tag) or modFolder ~= matrixFolder and Find(matrixFolder, tag) or tag
    return (words:gsub("{(%w+)}", function(name)
        return values and values[name] ~= nil and tostring(values[name]) or nil
    end))
end

-- For text from another mod's files, which can be one of that mod's tags or plain words.
function Localization.FromMod(folder, text)
    return text and (Find(folder, text) or text)
end

return Localization

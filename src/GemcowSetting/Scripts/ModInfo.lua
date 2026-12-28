--[[
    Mod Info
    Reads a mod's mod.json, and adds what it says to the mod (see ModList).

    - ModInfo.Read(mod, text) fills in its name, author and settings. Text is what's in the mod.json.
    - ModInfo.AddToggle(mod, name, description, path, file) adds an on/off setting. File is its config, if it isn't in
      the usual place.
    - ModInfo.AddHeader(mod, name, icon) adds a heading.
]]

local Config = require("Config")
local Json = require("Json")
local Localization = require("Localization")

local ModInfo = {}

local Say = Localization.Text

local FORMAT = 1 -- the newest mod.json format this understands

local function Text(value)
    return type(value) == "string" and value ~= "" and value or nil
end

-- A setting's value comes from the mod's own config.lua, and goes back there when it's changed.
function ModInfo.AddToggle(mod, name, description, path, file)
    file = file or mod.Path .. "/config.lua"
    local value, problem = Config.Read(file, path)
    table.insert(mod.Settings, {
        Name = name, Description = description, Path = path, Value = value, Problem = problem,
        Save = function(on) return Config.Write(file, path, on) end,
    })
end

-- The same, but for picking one of a few choices. The config holds the choice's value as text.
local function AddChoice(mod, name, description, path, choices)
    local file = mod.Path .. "/config.lua"
    local value, problem = Config.Read(file, path, "string")
    local isKnown = false
    for _, choice in ipairs(choices) do isKnown = isKnown or choice.Value == value end
    if value and not isKnown then problem = Say("Problem.NotAChoice", { setting = path, value = value }) end
    table.insert(mod.Settings, {
        Name = name, Description = description, Value = value, Choices = choices, Problem = problem,
        Save = function(picked) return Config.Write(file, path, picked) end,
    })
end

-- The same, but for a number. Range has its Least, Most, Step, and maybe a Unit to go after it.
local function AddNumber(mod, name, description, path, range)
    local file = mod.Path .. "/config.lua"
    local value, problem = Config.Read(file, path, "number")
    table.insert(mod.Settings, {
        Name = name, Description = description, Value = value, Problem = problem, IsNumber = true,
        Least = range.Least, Most = range.Most, Step = range.Step, Unit = range.Unit,
        Save = function(number) return Config.Write(file, path, number) end,
    })
end

-- The same, but for a key. The config holds its name in UE4SS as text. isAny is for one that can be Shift, Ctrl or Alt.
-- Second is where its second key is, if it can have one. That's only changed in Gemcow's look.
local function AddKey(mod, name, description, path, isAny, second)
    local file = mod.Path .. "/config.lua"
    local function Read(from)
        local value, problem = Config.Read(file, from, "string")
        return { Name = name, Value = value, Problem = problem,
            Save = function(key) return Config.Write(file, from, key) end }
    end
    local key, other = Read(path), second and Read(second)
    key.Description, key.Path, key.IsKey, key.IsAnyKey = description, path, true, isAny
    key.Second = other and not other.Problem and other or nil
    table.insert(mod.Settings, key)
end

-- A button that runs one of the mod's own files. It runs inside this mod, and is read again for each press.
local function AddButton(mod, name, description, words, script)
    table.insert(mod.Settings, {
        Name = name, Description = description, ButtonText = words,
        Press = function() dofile(mod.Path .. "/" .. script) end,
    })
end

-- A heading. Everything after it goes under it, until the next one. With an icon, it's a subtab in Gemcow's look.
function ModInfo.AddHeader(mod, name, icon)
    table.insert(mod.Settings, { Header = name, Icon = icon })
end

-- What Reset puts a setting back to, if the mod.json says. It has to be something the setting can be.
local function KeepDefault(setting, default)
    if setting.IsKey and Text(default) then setting.Default = default:upper() end
    if setting.IsNumber then
        local fits = type(default) == "number" and default >= setting.Least and default <= setting.Most
        if fits then setting.Default = default end
    elseif not setting.IsKey and not setting.Choices and type(default) == "boolean" then
        setting.Default = default
    end
    for _, choice in ipairs(setting.Choices or {}) do
        if choice.Value == default then setting.Default = default end
    end
end

-- What a number can be set to, or nil if the mod.json doesn't make sense.
local function RangeOf(setting)
    local least, most, step = setting.lowest, setting.highest, setting.step or 1
    local isRight = type(least) == "number" and type(most) == "number" and type(step) == "number"
    return isRight and least < most and step > 0 and { Least = least, Most = most, Step = step } or nil
end

-- Fills in what the mod.json says. Leaves a message in mod.Problem if it can't be used.
function ModInfo.Read(mod, text)
    local info, problem = Json.Read(text)
    if problem then
        mod.Problem = Say("Problem.Mistake", { problem = problem })
        return
    end
    if type(info) ~= "table" then
        mod.Problem = Say("Problem.Bracket")
        return
    end
    if type(info.format) == "number" and info.format > FORMAT then
        mod.Problem = Say("Problem.Newer")
        return
    end

    -- A mod can write its words here, or use tags from its own Localization folder.
    local function Words(value)
        return Localization.FromMod(mod.Path, Text(value))
    end
    mod.Name = Words(info.name) or mod.Name
    mod.Icon, mod.Description = Text(info.icon), Words(info.description)
    mod.Subtitle, mod.Author, mod.Version = Words(info.subtitle), Text(info.author), Text(info.version)

    for i, setting in ipairs(type(info.settings) == "table" and info.settings or {}) do
        local isTable = type(setting) == "table"
        local path, count = isTable and Text(setting.setting), #mod.Settings
        if isTable and setting.type == "header" then
            local name = Words(setting.name)
            if name then ModInfo.AddHeader(mod, name, Text(setting.icon)) end
            if not name then mod.Skipped = "Header " .. i .. " doesn't have a name." end
        elseif isTable and setting.type == "button" then
            local script, name = Text(setting.script), Words(setting.name)
            if script and name then
                AddButton(mod, name, Words(setting.description) or "", Words(setting.button) or name, script)
            else
                mod.Skipped = "Button " .. i .. " needs a name and a script."
            end
        elseif not path then
            mod.Skipped = "Setting " .. i .. " doesn't say which setting it is."
        elseif setting.type == "toggle" then
            ModInfo.AddToggle(mod, Words(setting.name) or path, Words(setting.description) or "", path)
        elseif setting.type == "key" then
            AddKey(mod, Words(setting.name) or path, Words(setting.description) or "", path, setting.modifiers == true,
                Text(setting.second))
        elseif setting.type == "choice" then
            local choices = {}
            for _, choice in ipairs(type(setting.choices) == "table" and setting.choices or {}) do
                local value = type(choice) == "table" and Text(choice.value)
                if value then table.insert(choices, { Value = value, Name = Words(choice.name) or value }) end
            end
            if #choices > 0 then
                AddChoice(mod, Words(setting.name) or path, Words(setting.description) or "", path, choices)
            else
                mod.Skipped = path .. " doesn't have any choices."
            end
        elseif setting.type == "number" then
            local range = RangeOf(setting)
            if range then
                range.Unit = Words(setting.unit)
                AddNumber(mod, Words(setting.name) or path, Words(setting.description) or "", path, range)
            else
                mod.Skipped = path .. " needs a lowest, a highest above that, and a step above 0 if it has one."
            end
        else
            mod.Skipped = path .. " is a kind of setting this version doesn't know."
        end
        if path and #mod.Settings > count then KeepDefault(mod.Settings[#mod.Settings], setting.default) end
    end
end

return ModInfo

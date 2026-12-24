--[[
    Config
    Finds a setting in a mod's config.lua, and changes only that one word. It can be an on/off
    setting, or a piece of text for settings with a few choices.
    Everything else in the file, comments included, stays exactly as it was.

    A setting is named by where it is: "Features.GetUpExitsMore.Enabled" is the Enabled inside
    GetUpExitsMore, inside Features.

    Copies it keeps next to the file, so nothing is ever lost:
      config.original.lua       the file before the manager changed it for the first time
      config.backup.lua         the file as the manager last left it
      config.backup.<date>.lua  an older config.backup.lua, kept when the config was changed by
                                something else in between, such as a mod update
]]

local Localization = require("Localization")

local Config = {}

local Text = Localization.Text

local function ReadFile(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local text = file:read("a")
    file:close()
    return text
end

-- Checks the file afterwards, so a full disk or a locked file can't go unnoticed.
local function WriteFile(path, text)
    local file = io.open(path, "wb")
    if not file then return false end
    local wrote = file:write(text)
    local closed = file:close()
    return wrote and closed and ReadFile(path) == text
end

-- Splits Lua code into pieces, skipping comments. Each piece is its text, where it starts, and its kind.
local function Pieces(text)
    local pieces, at = {}, 1
    local function Add(stop, kind, value)
        table.insert(pieces, { Text = value or text:sub(at, stop), Start = at, Stop = stop, Kind = kind })
        at = stop + 1
    end
    while true do
        at = text:find("%S", at)
        if not at then return pieces end
        local char = text:sub(at, at)
        local comment = text:sub(at, at + 1) == "--"
        local equals = text:match("^%[(=*)%[", comment and at + 2 or at)
        if equals then -- a long comment or a long piece of text
            local _, stop = text:find("]" .. equals .. "]", at, true)
            if not stop then return nil end
            if comment then at = stop + 1 else Add(stop, "text") end
        elseif comment then
            at = text:find("\n", at, true) or #text + 1
        elseif char == '"' or char == "'" then
            local stop = at + 1
            while text:sub(stop, stop) ~= char do
                if stop > #text then return nil end
                stop = stop + (text:sub(stop, stop) == "\\" and 2 or 1)
            end
            Add(stop, "text", text:sub(at + 1, stop - 1))
        else
            local _, stop = text:find("^[%a_][%w_]*", at)
            if stop then Add(stop, "word") else Add(at, "symbol") end
        end
    end
end

-- Returns every on/off and text setting: where it is, its value, and where that word starts and stops.
function Config.Settings(text)
    local pieces = Pieces(text)
    if not pieces then return {} end
    local found, inside, names = {}, 0, {}
    for i, piece in ipairs(pieces) do
        local before, name = pieces[i - 1], nil
        if before and before.Text == "=" and before.Kind == "symbol" then
            name = pieces[i - 2]
            if name and name.Text == "]" and name.Kind == "symbol" then name = pieces[i - 3] end -- ["Name"] = ...
            name = name and name.Kind ~= "symbol" and name.Text or nil
        end
        if piece.Kind == "symbol" and piece.Text == "{" then
            inside = inside + 1
            names[inside] = name or "?"
        elseif piece.Kind == "symbol" and piece.Text == "}" then
            inside = inside - 1
            if inside < 0 then return {} end
        elseif name and inside > 0 and (piece.Kind == "word" and (piece.Text == "true" or piece.Text == "false")
            or piece.Kind == "text" and text:sub(piece.Start, piece.Start) ~= "[") then
            local after = pieces[i + 1]
            if after and (after.Text == "," or after.Text == ";" or after.Text == "}") then -- not part of a sum
                local path = {}
                for depth = 2, inside do table.insert(path, names[depth]) end -- the outermost brackets have no name
                table.insert(path, name)
                local value = piece.Text
                if piece.Kind == "word" then value = value == "true" end
                table.insert(found, { Path = table.concat(path, "."), Value = value,
                                      Start = piece.Start, Stop = piece.Stop })
            end
        end
    end
    return found
end

-- The kind is what Lua calls it: "boolean" for on/off, "string" for text.
local function Find(text, path, kind)
    local match
    for _, setting in ipairs(Config.Settings(text)) do
        if setting.Path == path and type(setting.Value) == kind then
            if match then return nil, Text("Problem.Twice", { setting = path }) end
            match = setting
        end
    end
    if not match then
        return nil, Text(kind == "string" and "Problem.MissingChoice" or "Problem.Missing", { setting = path })
    end
    return match
end

function Config.Read(file, path, kind)
    local text = ReadFile(file)
    if not text then return nil, Text("Problem.CantOpen") end
    local setting, problem = Find(text, path, kind or "boolean")
    if not setting then return nil, problem end
    return setting.Value
end

-- "config.lua" with "backup" gives "config.backup.lua".
local function CopyName(file, kind)
    local base, ending = file:match("^(.*)(%.%w+)$")
    return base .. "." .. kind .. ending
end

local function KeepCopies(file, text)
    local original, backup = CopyName(file, "original"), CopyName(file, "backup")
    if not ReadFile(original) and not WriteFile(original, text) then return false end
    local last = ReadFile(backup)
    if last and last ~= text then
        return WriteFile(CopyName(file, "backup." .. os.date("%Y-%m-%d-%H%M%S")), last)
    end
    return true
end

-- Saves a changed file, keeping copies. Returns true, or false and what went wrong.
function Config.Save(file, text, changed)
    if not KeepCopies(file, text) then return false, Text("Problem.NoBackup") end
    if not WriteFile(file, changed) then
        WriteFile(file, text)
        return false, Text("Problem.NotSaved")
    end
    WriteFile(CopyName(file, "backup"), changed)
    return true
end

-- Returns true, or false and what went wrong. The file isn't touched unless everything checks out.
function Config.Write(file, path, value)
    local text = ReadFile(file)
    if not text then return false, Text("Problem.CantOpen") end
    local setting, problem = Find(text, path, type(value))
    if not setting then return false, problem end
    if setting.Value == value then return true end

    local word = type(value) == "string" and ("%q"):format(value) or tostring(value)
    local changed = text:sub(1, setting.Start - 1) .. word .. text:sub(setting.Stop + 1)
    local check = Find(changed, path, type(value))
    if not check or check.Value ~= value or (load(text) and not load(changed)) then
        return false, Text("Problem.NotSafe")
    end
    return Config.Save(file, text, changed)
end

Config.ReadFile = ReadFile

return Config

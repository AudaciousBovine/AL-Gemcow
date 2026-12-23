--[[
    Json
    Reads a JSON file into Lua tables. Gives back nil and a plain message if there's a mistake in it.
]]

local Json = {}

local ESCAPES = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
local WORDS = { ["true"] = true, ["false"] = false }
local MAX_DEPTH = 50

function Json.Read(text)
    local at = 1
    if text:sub(1, 3) == "\239\187\191" then at = 4 end -- some editors put a hidden mark at the start

    local function Fail(message)
        local _, breaks = text:sub(1, at - 1):gsub("\n", "")
        error({ Json = "line " .. (breaks + 1) .. ": " .. message }, 0)
    end

    local function Next()
        at = text:find("[^ \t\r\n]", at) or #text + 1
        return text:sub(at, at)
    end

    local function String()
        local parts = {}
        at = at + 1
        while true do
            local stop = text:find('["\\\r\n]', at)
            local char = stop and text:sub(stop, stop)
            if not stop or char == "\n" or char == "\r" then Fail('a piece of text is missing its closing "') end
            table.insert(parts, text:sub(at, stop - 1))
            at = stop + 1
            if char == '"' then return table.concat(parts) end

            local escape = text:sub(at, at)
            if escape == "u" then
                local code = tonumber(text:match("^%x%x%x%x", at + 1) or "", 16)
                if not code then Fail("a \\u needs four letters or numbers after it") end
                at = at + 5
                if code >= 0xD800 and code <= 0xDBFF then -- half of a longer character, such as an emoji
                    local second = tonumber(text:match("^\\u(%x%x%x%x)", at) or "", 16)
                    if second and second >= 0xDC00 and second <= 0xDFFF then
                        code = 0x10000 + (code - 0xD800) * 0x400 + (second - 0xDC00)
                        at = at + 6
                    end
                end
                table.insert(parts, utf8.char(code))
            elseif ESCAPES[escape] then
                table.insert(parts, ESCAPES[escape])
                at = at + 1
            else
                Fail("there's a \\ that shouldn't be there")
            end
        end
    end

    local Value

    -- Reads the things between two brackets, separated by commas.
    local function Items(close, readItem)
        at = at + 1
        if Next() == close then at = at + 1 return end
        while true do
            readItem()
            local char = Next()
            if char == close then at = at + 1 return end
            if char ~= "," then Fail("expected a comma or a " .. close) end
            at = at + 1
            if Next() == close then Fail("there's an extra comma before the " .. close) end
        end
    end

    function Value(depth)
        if depth > MAX_DEPTH then Fail("too many brackets inside each other") end
        local char = Next()
        if char == "" then Fail("the file ends too early") end
        if char == '"' then return String() end
        if char == "{" then
            local object = {}
            Items("}", function()
                if Next() ~= '"' then Fail('expected a name in "quotes"') end
                local key = String()
                if Next() ~= ":" then Fail('expected a : after "' .. key .. '"') end
                at = at + 1
                object[key] = Value(depth + 1)
            end)
            return object
        end
        if char == "[" then
            local list = {}
            Items("]", function() table.insert(list, Value(depth + 1)) end)
            return list
        end

        local number = text:match("^-?%d+%.?%d*[eE]?[+-]?%d*", at)
        if number and tonumber(number) then
            at = at + #number
            return tonumber(number)
        end
        local word = text:match("^%a+", at)
        if word == "null" then at = at + 4 return nil end
        if word and WORDS[word] ~= nil then at = at + #word return WORDS[word] end
        Fail("didn't expect " .. (word or char) .. " here")
    end

    local ok, result = pcall(function()
        local value = Value(1)
        if Next() ~= "" then Fail("there's something extra after the end") end
        return value
    end)
    if ok then return result end
    return nil, type(result) == "table" and result.Json or tostring(result)
end

return Json

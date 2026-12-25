--[[
    Words
    Reads what's typed in a piece's text. An icon's name in square brackets, such as [Crown], is that icon,
    and \n starts a new line.
]]

local Icons = require("Framework.Icons")

local Words = {}

local function WithNewLines(text) return (text:gsub("\\n", "\n")) end

-- Whether there's an icon anywhere in it.
function Words.HasIcons(text)
    for name in text:gmatch("%[([^%[%]]+)%]") do if Icons.Find(name) then return true end end
    return false
end

-- The text as the game should show it. Only for text without icons.
Words.Shown = WithNewLines

-- Without the icons, on one line.
function Words.Plain(text)
    text = WithNewLines(text):gsub("%[([^%[%]]+)%]", function(name) return Icons.Find(name) and " " or nil end)
    return (text:gsub("%s+", " "):match("^%s*(.-)%s*$"))
end

-- Splits text into lines, and each line into parts that are either Text or an Icon. SpaceAfter is whether
-- there was a space before the next one. With eachWord, every word is its own part, so lines can wrap.
function Words.Split(text, eachWord)
    local lines = {}
    for line in (WithNewLines(text) .. "\n"):gmatch("(.-)\n") do
        local parts = {}
        local function AddText(piece)
            if piece:find("^%s") and #parts > 0 then parts[#parts].SpaceAfter = true end
            for word in piece:gmatch(eachWord and "%S+" or "%S.*") do
                parts[#parts + 1] = { Text = word:match("^(.-)%s*$"), SpaceAfter = eachWord or word:find("%s$") ~= nil }
            end
            if eachWord and #parts > 0 and not piece:find("%s$") and piece:find("%S") then
                parts[#parts].SpaceAfter = false
            end
        end
        local from = 1
        while true do
            local first, last, name = line:find("%[([^%[%]]+)%]", from)
            local search = from
            while first and not Icons.Find(name) do -- just words in brackets
                search = last + 1
                first, last, name = line:find("%[([^%[%]]+)%]", search)
            end
            AddText(line:sub(from, (first or #line + 1) - 1))
            if not first then break end
            parts[#parts + 1] = { Icon = Icons.Find(name), SpaceAfter = false }
            from = last + 1
        end
        lines[#lines + 1] = parts
    end
    return lines
end

return Words

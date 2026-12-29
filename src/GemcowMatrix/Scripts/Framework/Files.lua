--[[
    Files
    Reads and writes files, by their whole path. SaveFiles is for the ones with the game's saves.

    - Files.Read(path) is all of a file, or nil if it isn't there.
    - Files.ReadTable(path) is the table in one of our own files, or nil if it isn't there or has a mistake.
    - Files.Write(path, ...) replaces a file with those words, one after another. Its folder has to be there already.
]]

local Files = {}

function Files.Read(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local all = file:read("a")
    file:close()
    return all
end

function Files.ReadTable(path)
    local text = Files.Read(path)
    local made = text and load(text, path, "t", {})
    if not made then return nil end
    local worked, result = pcall(made)
    return worked and type(result) == "table" and result or nil
end

function Files.Write(path, ...)
    local file, problem = io.open(path, "wb")
    if not file then error(problem, 0) end
    local worked, trouble = file:write(...)
    file:close()
    if not worked then error(trouble, 0) end
end

return Files

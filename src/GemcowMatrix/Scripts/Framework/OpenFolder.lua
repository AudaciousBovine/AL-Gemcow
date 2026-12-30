--[[
    Open Folder
    OpenFolder(path) opens a folder on your computer in File Explorer. Path is the whole path to it, such as from
    SaveFiles.Where.
]]

local SYSTEM = "/Script/Engine.Default__KismetSystemLibrary"

-- Windows opens a file:/// link to a folder in File Explorer.
return function(path)
    local link = path:gsub("[%% #]", function(letter) return ("%%%02X"):format(letter:byte()) end)
    StaticFindObject(SYSTEM):LaunchURL("file:///" .. link)
end

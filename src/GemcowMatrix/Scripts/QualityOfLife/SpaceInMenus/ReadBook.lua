--[[
    ReadBook
    In Items, on the Documents tab, opens the book or note you're pointing at, or the one you've picked. It does
    nothing on the other tabs, since their buttons can use something up.
]]

local ItemMenus = require("QualityOfLife.SpaceInMenus.ItemMenus")
local Pieces = require("Framework.Pieces")
local State = require("Framework.State.State")

local documents -- the game's number for the Documents tab, found by its button the first time

local function DocumentsNumber(page)
    if documents then return documents end
    local button = page.Button_Document:GetAddress()
    page.ItemTypeToButtons:ForEach(function(number, each)
        if each:get():GetAddress() == button then documents = number:get() end
    end)
    if not documents then error("the Documents tab wasn't found") end
    return documents
end

local ReadBook = {}

local ACTION = { What = "Opening the book" }

local function IsOnDocuments()
    local window = State.Player().WBP_CharacterWindow
    local page = Pieces.IsReal(window) and window.Page_Inventory
    return page and Pieces.IsReal(page) and page.CurrentItemType == DocumentsNumber(page)
end

function ReadBook.Button() return IsOnDocuments() and ItemMenus.Button(ACTION) or nil end

function ReadBook.Use(context)
    if IsOnDocuments() then ItemMenus.Use(context, ACTION) end
end

return ReadBook

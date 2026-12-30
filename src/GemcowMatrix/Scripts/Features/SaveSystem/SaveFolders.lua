--[[
    Save Folders
    The buttons on Load Game that open the folders your saves are in: the game's own, ours, and the backups. Pointing at
    one says what's in it.

    - SaveFolders.New(owner, attempt) is all of them beside each other. folders.Piece is what goes on the screen.
    - folders:Fit() makes them wide enough for their words, once they're on the screen.
    - folders:Show(isShown) fades them out and brings them back. folders:Set(isShown) does it right away.
    - folders.Buttons are for OwnButton.Watch.
]]

local FadeShow = require("Framework.FadeShow")
local Icons = require("Framework.Icons")
local OpenFolder = require("Framework.OpenFolder")
local OwnButton = require("Framework.OwnButton")
local OwnTooltip = require("Framework.OwnTooltip")
local Pieces = require("Framework.Pieces")
local SaveFiles = require("Features.SaveSystem.SaveFiles")
local Style = require("Framework.Style")
local Text = require("Framework.Localization").Text

local SaveFolders = {}
SaveFolders.__index = SaveFolders

-- Where each one is, from the game's own saves folder.
local FOLDERS = {
    { Tag = "Saves.Folder.Vanilla", Path = "" },
    { Tag = "Saves.Folder.Gemcow", Path = "../GemcowSaves" },
    { Tag = "Saves.Folder.Backups", Path = "../GemcowBackups" },
}
local ICON, LEAST_WIDTH = "JewelryDesign_OpenFolder", 220

function SaveFolders.New(owner, attempt)
    local self = setmetatable({ Piece = Pieces.Plain("HorizontalBox", owner), Buttons = {} }, SaveFolders)
    for i, folder in ipairs(FOLDERS) do
        local button = OwnButton.Make(owner, { Words = Text(folder.Tag), Icon = Icons.Path(ICON), Kind = "Window",
            Width = LEAST_WIDTH, OnClick = function()
                attempt("Opening a saves folder", function() OpenFolder(SaveFiles.Where(folder.Path)) end)
            end })
        OwnTooltip.Add(owner, button.Button, Text(folder.Tag .. ".Info"))
        Pieces.NextInLine(self.Piece, button.Piece, i > 1 and Style.Space.Large or 0)
        self.Buttons[i] = button
    end
    self.Shown = FadeShow.New(self.Piece, Pieces.ONLY_INSIDE, true)
    return self
end

function SaveFolders:Fit()
    for _, button in ipairs(self.Buttons) do button:Fit() end
end

function SaveFolders:Show(isShown) self.Shown:Show(isShown) end

function SaveFolders:Set(isShown) self.Shown:Set(isShown) end

return SaveFolders

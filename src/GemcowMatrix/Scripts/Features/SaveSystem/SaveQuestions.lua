--[[
    Save Questions
    What Load Game asks before it does something you can't take back. Each one gives back its OwnQuestion.

    - SaveQuestions.Load(look, attempt) is for loading while you're playing.
    - SaveQuestions.Delete(look, attempt, name) is for deleting the save with that name.
    - SaveQuestions.DeletePlaythrough(look, attempt, about) is for a whole one. About has its Name, and the Count of its
      saves. Its button has to be held.
    Look has the Player, the Layer, OnYes and OnNo.
]]

local LastSaved = require("Features.PauseMenu.LastSaved")
local OwnQuestion = require("Framework.OwnQuestion")
local Text = require("Framework.Localization").Text

local SaveQuestions = {}

local LOAD_ICON, DELETE_ICON = "BookCover", "TrashCan"

local function Ask(look, attempt, words, yes, icon, isHeld)
    return OwnQuestion.Ask(look.Player, { Layer = look.Layer, Words = words, YesWords = yes, YesIcon = icon,
        NoWords = Text("NewGame.Cancel"), OnYes = look.OnYes, OnNo = look.OnNo, IsHeld = isHeld }, attempt)
end

function SaveQuestions.Load(look, attempt)
    return Ask(look, attempt, Text("Saves.Ask") .. "\n\n" .. LastSaved.Words(), Text("Saves.Load"), LOAD_ICON)
end

function SaveQuestions.Delete(look, attempt, name)
    return Ask(look, attempt, Text("Saves.AskDelete", { name = name }), Text("Saves.Delete"), DELETE_ICON)
end

function SaveQuestions.DeletePlaythrough(look, attempt, about)
    local tag = about.Count == 1 and "Saves.AskDeleteOne" or "Saves.AskDeleteAll"
    return Ask(look, attempt, Text(tag, { name = about.Name, count = about.Count }), Text("Saves.HoldToDelete"),
        DELETE_ICON, true)
end

return SaveQuestions

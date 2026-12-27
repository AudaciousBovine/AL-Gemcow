--[[
    Old Page
    The Mod Configuration Menu with the game's look, for playing without Gemcow Matrix. It's the game's own Settings
    page with our tabs and rows showing instead of the game's. The game's are hidden, not removed, so its code still
    finds everything it expects. OldRows makes the rows.

    - OldPage.Show(menu, controller) shows ours on a Settings page that's open.
    - OldPage.OnClick(button) is for a click on any of the game's menu buttons, in case it's one of the tabs.
]]

local Changing = require("Changing")
local Localization = require("Localization")
local ModList = require("ModList")
local OldRows = require("OldRows")
local Tools = require("Tools")

local OldPage = {}

local Say = Localization.Text
local Log, Attempt, IsReal = Tools.Log, Tools.Attempt, Tools.IsReal
local MakeAnother, Load = Tools.MakeAnother, Tools.Load
local pages = OldRows.Pages

local TEXT_STYLES = "/Game/AGCMC/UIMisc/TextStyles/"
local TITLE_STYLE, SUBTITLE_STYLE = TEXT_STYLES .. "TS_Text_XL", TEXT_STYLES .. "TS_Text_M"
local TEXT_INDENT = 30 -- lines up with the game's headings

local HIDDEN = 1 -- hidden, and takes up no room
local CLICK_THROUGH = 3 -- visible, but clicks go to whatever is behind it

-- Names too long for their tab scroll sideways, in the same box the game uses for jewellery names in lists.
local function LetNameScroll(tab)
    local name = tab.WBP_GCMCText
    local line = name:GetParent()
    local box = StaticConstructObject(StaticFindObject("/Script/GCMC.MarqueeScrollBox"), tab.WidgetTree)
    if not IsReal(box) then error("the game didn't make a scrolling name box") end
    box.ScrollSpeed, box.StartWaitTime, box.EndWaitTime = 25.0, 1.2, 1.2 -- the same as the game's lists
    box.bEnableEdgeFade = false
    box:SetVisibility(CLICK_THROUGH)
    line:AddChild(box)
    box.Slot:SetSize({ Value = 1.0, SizeRule = 1 })
    box.Slot:SetVerticalAlignment(2) -- centred
    line.Slot:SetPadding({ Left = 12.0, Top = 0.0, Right = 12.0, Bottom = 0.0 })
    box:SetContent(name)
end

-- The mod's name at the top of its page, with its subtitle smaller underneath.
local function AddTitle(ours, entry, controller)
    local mod = entry.Mod
    local function AddLine(words, style, above, opacity)
        local line = MakeAnother(ours.Menu.Text_SettingExplain:GetClass(), controller)
        line.TextStyle = Load(style) or line.TextStyle
        line.Text = FText(words)
        line:SetRenderOpacity(opacity)
        line:SetVisibility(HIDDEN)
        ours.Menu.VerticalBox_Others:AddChild(line)
        line.Slot:SetPadding({ Left = TEXT_INDENT, Top = above, Right = 0, Bottom = 0 })
        table.insert(entry.Rows, line)
    end
    AddLine(mod.Name, TITLE_STYLE, 10, 1.0)
    if mod.Subtitle then AddLine(mod.Subtitle, SUBTITLE_STYLE, 2, 0.7) end
end

local function AddMod(ours, controller, mod)
    local menu = ours.Menu
    local entry = { Mod = mod, Rows = {} }

    entry.Tab = MakeAnother(menu.Button_Setting_GamePlay:GetClass(), controller)
    entry.Tab.ButtonText = FText(mod.TabName or mod.Name)
    entry.Tab:SetVisibility(HIDDEN)
    Attempt("Letting a long name scroll", function() LetNameScroll(entry.Tab) end)
    ours.TabList:AddChild(entry.Tab)

    Attempt("Adding a title", function() AddTitle(ours, entry, controller) end)
    OldRows.Add(ours, entry, controller)
    table.insert(ours.Entries, entry)
end

-- The game's tab list can't scroll, because it only ever has eight. Ours goes under it, in a box that can.
local function MakeTabList(menu)
    local list = StaticConstructObject(StaticFindObject("/Script/UMG.ScrollBox"), menu.WidgetTree)
    if not IsReal(list) then error("the engine didn't make a scrolling box") end
    list:SetVisibility(HIDDEN)
    menu.Button_Setting_GamePlay:GetParent():GetParent():AddChild(list)
    list.Slot:SetSize({ Value = 1.0, SizeRule = 1 }) -- fill the height it's given, so the rest scrolls
    return list
end

-- "Requires Restart", above the right end of the panel. Shows on every tab until nothing needs one.
local function MakeNotice(menu, controller)
    local notice = MakeAnother(menu.Text_SettingExplain:GetClass(), controller)
    notice.TextStyle = menu.Button_Setting_GamePlay.WBP_GCMCText.TextStyle
    notice.Text = FText(Say("Menu.RequiresRestart"))
    notice:SetVisibility(HIDDEN)
    notice:SetColorAsWarning(true)
    menu.CanvasPanel_Settings:AddChild(notice)
    local corner = { X = 0.85, Y = 0.1 } -- the panel's top right corner
    notice.Slot:SetAnchors({ Minimum = corner, Maximum = corner })
    notice.Slot:SetAlignment({ X = 1.0, Y = 1.0 })
    notice.Slot:SetPosition({ X = 0.0, Y = -46.0 }) -- level with Return
    notice.Slot:SetAutoSize(true)
    return notice
end

-- Adds our tabs and rows to a Settings page. They start hidden.
local function AddOurs(menu, controller)
    local tabs = menu.Button_Setting_GamePlay:GetParent()
    local ours = { Menu = menu, Entries = {}, Controls = {}, Presses = {}, RowAddresses = {}, KeyNames = {},
        Games = {}, Showing = false }
    for _, list in ipairs({ tabs, menu.VerticalBox_Others }) do
        for i = 0, list:GetChildrenCount() - 1 do table.insert(ours.Games, { Piece = list:GetChildAt(i) }) end
    end
    table.insert(ours.Games, { Piece = menu.Button_Apply })
    ours.TabList = MakeTabList(menu)
    Attempt("Making the restart notice", function() ours.Notice = MakeNotice(menu, controller) end)

    ours.Mods = ModList.Read()
    for _, mod in ipairs(ours.Mods) do
        AddMod(ours, controller, mod)
    end
    if #ours.Entries == 0 then error("no mods were found, not even this one") end
    ours.Picked = ours.Entries[1]

    -- The game un-highlights the tabs on this list when another is picked, so ours need to be on it.
    local buttons = {}
    menu.SettingsFieldButtons:ForEach(function(_, button) table.insert(buttons, button:get()) end)
    for _, entry in ipairs(ours.Entries) do table.insert(buttons, entry.Tab) end
    menu.SettingsFieldButtons = buttons

    pages[menu:GetAddress()] = ours
    Log("Listed " .. #ours.Entries .. " mods.")
    return ours
end

local function Pick(ours, entry)
    ours.Picked = entry
    OldRows.Refresh(ours)
    ours.Menu:SelectSettingField(entry.Tab, ours.Menu.VerticalBox_Others)
    OldRows.SetInfo(ours.Menu, Changing.About(entry.Mod))
end

local function ShowOurs(ours)
    if not ours.Showing then
        for _, game in ipairs(ours.Games) do
            game.Was = game.Piece:GetVisibility() -- so it goes back exactly how it was
            game.Piece:SetVisibility(HIDDEN)
        end
        ours.GamesInfo = ours.Menu.Text_SettingExplain.Text:ToString()
        ours.Showing = true
    end
    Pick(ours, ours.Picked)
end

local function ShowGames(ours)
    if not ours.Showing then return end
    ours.Showing = false
    OldRows.Refresh(ours)
    for _, game in ipairs(ours.Games) do game.Piece:SetVisibility(game.Was) end
    ours.Menu:SelectSettingField(ours.Menu.Button_Setting_GamePlay, ours.Menu.VerticalBox_Gameplay)
    OldRows.SetInfo(ours.Menu, ours.GamesInfo)
end

function OldPage.Show(menu, controller)
    local ours = pages[menu:GetAddress()]
    local tab = ours and ours.Entries[1].Tab
    if not (IsReal(tab) and IsReal(tab:GetParent())) then ours = AddOurs(menu, controller) end
    ShowOurs(ours)
end

function OldPage.OnClick(button)
    local address = button:GetAddress()
    for menuAddress, ours in pairs(pages) do
        if not IsReal(ours.Menu) then
            pages[menuAddress] = nil
        elseif ours.Menu.Button_Setting:GetAddress() == address then
            return ShowGames(ours) -- the game's own Settings button, so give it its page back
        else
            for _, entry in ipairs(ours.Entries) do
                if IsReal(entry.Tab) and entry.Tab:GetAddress() == address then return Pick(ours, entry) end
            end
        end
    end
end

return OldPage

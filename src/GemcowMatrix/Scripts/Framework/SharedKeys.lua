--[[
    Shared Keys
    Works out what else to hold when more than one thing uses the same key in the same place. The first one gets the
    key by itself, the second needs Quick Action held too, and the third needs Ctrl. After that there's no room left.
    What comes first goes by the order on the Keybinds page, and the game's own keys come before ours.

    SharedKeys.Share(uses, quick) goes through a list of uses, in order, and gives each its Level: "Plain", "Quick",
    "Control", or nil if there's no room. Each use has:
    - Key, and Places, a list of where it works.
    - Hands, if it only works while they're "Empty" or holding a "Tool". One of each can have the same key.
    - IsCareful for one that uses something up, so it's never only the key.
    - IsGames for one that the game does itself, so it always comes first.
    - TakesAll for one that works whatever's held, if nothing else is on that key.
    - Path, for one of the game's keys: its input action. Any other use that shares its key gets that path in its
      Blocks, since the game would do its own thing as well.
]]

local GameKeys = require("Framework.GameKeys")

local SharedKeys = {}

local PLAIN, CAREFUL = { "Plain", "Quick", "Control" }, { "Quick", "Control" }

-- The rest are menus.
local PLACES = {
    World = true, Reception = true, ["Delivery Hatch"] = true, Workbench = true, ["Faceting Table"] = true,
    Toolbench = true, ["Jewelry Station"] = true, ["Ore Crusher"] = true, ["Ore Box"] = true, Bed = true, Stele = true,
    ["Display Cabinet"] = true, Dialogue = true,
}

-- The game already uses these with Ctrl held, to undo and redo.
local CTRL_IS_TAKEN = { ["Jewelry Station"] = { Z = true, Y = true } }

local function Overlap(one, other)
    if one.Hands and other.Hands and one.Hands ~= other.Hands then return false end
    for _, place in ipairs(one.Places) do
        for _, theirs in ipairs(other.Places) do
            if place == theirs or place == "Any Menu" and not PLACES[theirs] or theirs == "Any Menu"
                and not PLACES[place] then return true end
        end
    end
    return false
end

-- Whether that can be held along with the key at all.
local function CanHold(level, use, quick)
    local itself = GameKeys.Modifier(use.Key)
    if level == "Quick" then
        return quick ~= GameKeys.UNBOUND and quick ~= use.Key and (not itself or itself ~= GameKeys.Modifier(quick))
    elseif level == "Control" then
        if itself == "CONTROL" or GameKeys.Modifier(quick) == "CONTROL" then return false end
        for _, place in ipairs(use.Places) do
            if CTRL_IS_TAKEN[place] and CTRL_IS_TAKEN[place][use.Key] then return false end
        end
    end
    return true
end

function SharedKeys.Share(uses, quick)
    local byKey = {}
    for _, use in ipairs(uses) do
        local sharing, taken = {}, {}
        for _, other in ipairs(byKey[use.Key] or {}) do
            if Overlap(use, other) then
                sharing[#sharing + 1] = other
                if other.Level then taken[other.Level] = true end
            end
        end
        use.Level, use.Blocks = nil, {}
        local takesAll = use.TakesAll and #sharing == 0
        if use.Key == GameKeys.UNBOUND then
            sharing = {}
        elseif use.IsGames then
            use.Level = "Plain"
        else
            for _, level in ipairs(use.IsCareful and CAREFUL or PLAIN) do
                if not taken[level] and not taken.All and CanHold(level, use, quick) then
                    use.Level = level
                    break
                end
            end
        end
        if takesAll and use.Level then use.Level = "All" end
        for _, other in ipairs(sharing) do
            if other.Path then use.Blocks[#use.Blocks + 1] = other.Path end
        end
        byKey[use.Key] = byKey[use.Key] or {}
        table.insert(byKey[use.Key], use)
    end
end

return SharedKeys

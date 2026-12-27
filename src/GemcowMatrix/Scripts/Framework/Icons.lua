--[[
    Icons
    The game's icons, by group. Most are plain white, so they can be any colour.
    Each name is the end of a texture's name, after T_Icon_ and the group's own part.
    Icons that come with mods work here too (see ModIcons.lua).
]]

local ModIcons = require("Framework.ModIcons")

local Icons = {}

local TEXTURES = "/Game/AGCMC/UIMisc/Texture/"

Icons.GROUPS = {
    { Name = "General", Start = "", Icons = {
        "Ability", "AddCancel", "AlchemyCopper", "AlchemyGold", "AlchemyIron", "AlchemyLead", "AlchemyMercury",
        "AlchemySilver", "AlchemyTin", "AnimalMatter", "Arrow_Divergence_AngleAdjust", "Arrow_Penetrate",
        "AuctionGavel", "Awareness", "Awkward", "Backpack", "BookCover", "CalendarToday", "Camera",
        "CancelSelectAll", "CandlestickPhone", "Cash_BagMoney", "CenterAlign", "CentralSymmetry",
        "Chain_Suppress", "Chest", "Chisel", "ClayBrick", "Click_Manual", "ClosedEye_20261024", "CoffeeCup",
        "Cog", "Coin1", "CompareSize", "Compass", "Consumables", "CopyComponent_20260905", "Corundum",
        "CrossFinger_Skip", "CrownCoin", "Crystal", "Cube", "CutDiamond", "Diagram", "DiamondRing",
        "Direction_Down", "Direction_Left", "Direction_Right", "Direction_Up", "Drill", "DropEarrings",
        "EggEye", "Exit", "FastForward", "FightAnomalyPower_Dagger", "Film", "FleshMass_Corruption", "Flower",
        "GenerateSetting_20260906", "GiftOfKnowledge", "Gold", "GraduateCap", "GreatLibraryMarker",
        "GroundSprout", "Hand", "HeatHaze_Efficiency", "HideUI", "HorizontalMirror", "HorizontalSymmetry",
        "House", "IllustrationHandbook", "Jade", "Jewelry", "Key", "LateNight", "License", "LifeDeath",
        "LightSoftness", "Log", "MakeRoom_20261019", "Mask", "Microscope", "MoneyStack", "Mycelium", "Necklace",
        "Night", "NoSymmetry", "NobleCrystal", "NoteBook", "Off", "OpenTutorialWindow", "Ore",
        "OrganicFragment", "PadLock", "PadLockOpen", "Palette", "Pencil", "Pencil1", "PeriodFramed_Day",
        "PeriodFramed_Evening", "PeriodFramed_LateNight", "Person", "Pickaxe", "PositionMarker", "QuadSymmetry",
        "Quest", "QuestionMarkSphere", "QuestionMarkSphere2", "QuillAndInk", "Range", "Relic", "Report",
        "Reputation", "RequestRegistered_128", "RequestUnregistered_128", "Reset", "RibbonMedal", "Ring",
        "RingWidth", "Rock", "RotationSnap", "SandTime", "Save", "Scroll", "SelectAll", "Shield_Durability",
        "Signal", "Silex", "SingleEarring", "SnapToGrid", "Spade", "Speedometer", "Star", "Sun", "SunkenEye",
        "Symmetry", "Talk", "Ticket", "TiredEye", "TrashCan", "Truce_GiveUp", "TutorialHistory", "UnSold",
        "UnlinkSymmetry_20260905", "Upgrade2", "Vasternity", "Waste", "World", "Digit_0", "Digit_1", "Digit_2",
        "Digit_3", "Digit_4", "Digit_5", "Digit_6", "Digit_7", "Digit_8", "Digit_9",
    } },
    { Name = "Jewellery", Start = "JewelryDesign_", Icons = {
        "Abacus", "AbyssalEye", "AlchemyFlask", "AntlerGem", "Anvil", "Apple", "Arrow", "AstralParasite",
        "AsymmetricShard", "AtomGlyph", "BarnacleSkull", "BatGem", "BattleAxe", "BearPaw", "BeetleGem", "Bell",
        "BoneHandGem", "BrokenHaloEye", "BrokenMoon", "Buoy", "ButterflyGem", "Calipers", "Candle",
        "CastleTower", "CatGem", "ChainedGem", "ChaliceGem", "Chisel", "ClawGem", "CocoonEye", "CompassGem",
        "ConstellationGem", "CoralGem", "CosmicGate", "CrescentGem", "CrownGem", "CuriosityGlyph",
        "CursedChalice", "CursedPearl", "DeepMask", "DemonKey", "Dice", "DomeTemple", "DragonGem",
        "DragonflyGem", "DrownedAnchor", "EmptyThrone", "FacetEye", "FangedEye", "FlameGem", "ForbiddenTome",
        "Frog", "FrostBloom", "GearGem", "Harp", "Horseshoe", "HourglassGem", "InvertedCrown", "KeyGem",
        "KnightHelm", "KrakenGem", "LeviathanFang", "Lighthouse", "LightningGem", "LotusGem", "Lyre",
        "ManyEyes", "MapScroll", "Microscope", "MountainGem", "MutantFlower", "Obelisk", "OpenFolder",
        "OrbitingEyes", "OwlGem", "Pagoda", "PhoenixGem", "PlagueMaskGem", "Pomegranate", "QuillPen", "RamHead",
        "RavenSkull", "Refresh", "RibHeart", "RibbonGem", "RitualDagger", "RoseWindow", "Scepter",
        "ScorpionGem", "ScreamingMask", "SealedEye", "SerpentGem", "ShatteredConstellation", "ShellPearl",
        "SkullGem", "Snail", "Spear", "SpiderIdol", "SpinedHeart", "SpiralGalaxy", "StarDevourer", "StormGem",
        "SunburstGem", "SunkenIdol", "Telescope", "TentacleCrown", "TheatreMask", "Thermometer", "ThornRose",
        "TideGem", "TombGate", "Trumpet", "TwinSwans", "TwistedTeeth", "VineKnot", "VoidMaw", "VoidStar",
        "VoidSun", "WebGem", "WhaleTail", "WheatEar", "Windmill", "WingedGem", "WitchKnot",
    } },
    { Name = "Talents", Start = "Talent_", Icons = {
        "BidderAttitude", "BuyerForecast", "Deadline", "Flow", "FlowAutocut", "FlowCuts", "FlowGain",
        "FlowOnstart", "GuestQueueInsight", "Identify", "Loan", "MarketForecast", "MaxRequest",
        "MonocleHighlight", "OreGoods", "Phone", "PreciseStrike", "ProcessTime", "工具珍视_羽毛", "挽回", "有口皆碑",
        "灵巧手腕_OK", "物尽其用_Recycle", "童叟无欺_GainMoney", "老练卖家", "连击", "饰品共鸣",
    } },
}

local known = {}
for _, group in ipairs(Icons.GROUPS) do
    for i, icon in ipairs(group.Icons) do
        group.Icons[i] = group.Start .. icon
        known[group.Icons[i]] = true
    end
end

-- One from a mod counts even while that mod isn't installed, so a saved look keeps it.
function Icons.IsKnown(name) return known[name] == true or ModIcons.IsOne(name) end

-- A name that starts with T_ is a whole texture name, for the few that are named differently. One that starts with a
-- slash is a whole path already.
function Icons.Path(name)
    if name:find("^/") then return name end
    return TEXTURES .. (name:find("^T_") and "" or "T_Icon_") .. name
end

-- What Pieces takes to show an icon: the game's by its path, or a mod's own picture. Nil if that couldn't be loaded.
function Icons.Picture(owner, name)
    if known[name] or not ModIcons.IsOne(name) then return Icons.Path(name) end
    return ModIcons.Picture(owner, name)
end

-- Finds an icon by its name, with or without its group's part. Gives back its full name, or nil.
function Icons.Find(name)
    if known[name] then return name end
    for _, group in ipairs(Icons.GROUPS) do
        if known[group.Start .. name] then return group.Start .. name end
    end
    return ModIcons.Find(name)
end

-- The shortest name that still finds this icon.
function Icons.ShortName(icon)
    if ModIcons.IsOne(icon) then
        local short = ModIcons.ShortName(icon)
        return Icons.Find(short) == icon and short or icon
    end
    for _, group in ipairs(Icons.GROUPS) do
        local short = group.Start ~= "" and icon:sub(1, #group.Start) == group.Start and icon:sub(#group.Start + 1)
        if short and Icons.Find(short) == icon then return short end
    end
    return icon
end

return Icons

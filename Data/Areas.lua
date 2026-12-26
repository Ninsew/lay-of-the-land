-- Lay of the Land: area -> biomes table (detection strategy D).
--
-- Source: Wowhead "Biomes Overview Guide" for WoW: Forever, patch 1.60.1,
-- updated 2026-12-03. Wowhead datamined a biome flag from the game's database
-- files and checked what they could in game. We treat it as correct
-- (DECISIONS.md D-005); fix rows from player reports (/lotl report).
--
-- Row kinds:
--   zone     outdoor zone, keyed by uiMapID (map).
--   subzone  part of a zone with its own biomes (Gadgetzan, Booty Bay...).
--            Listed as Wowhead has them; Detect.lua adds the zone's biomes
--            (parentMap). Keyed by area ID where known (works in every
--            locale), otherwise by English subzone name.
--   instance dungeon, raid or battleground, keyed by instanceID
--            (8th return of GetInstanceInfo). Dungeons never inherit the
--            biomes of the zone they sit in.
--   area     other named place (Forever additions); matched by area ID
--            (localized name) or English name against the instance,
--            subzone or zone name.
--
-- Fields: name (English), biomes, and optionally map, area, instance,
-- parentMap (subzone only matches inside this uiMapID), parentName.
local _, ns = ...

local F, M, W, D, S = "forest", "marsh", "wasteland", "desert", "snow"
local MT, H, U, C = "mountain", "haunted", "underground", "city"

local rows = {}

local function Zone(map, name, ...)
    rows[#rows + 1] = { kind = "zone", map = map, name = name, biomes = { ... } }
end

local function Subzone(name, parentMap, area, ...)
    rows[#rows + 1] = { kind = "subzone", name = name, parentMap = parentMap, area = area, biomes = { ... } }
end

local function Instance(instance, name, ...)
    rows[#rows + 1] = { kind = "instance", instance = instance, name = name, biomes = { ... } }
end

local function Area(name, ...)
    rows[#rows + 1] = { kind = "area", name = name, biomes = { ... } }
end

---------------------------------------------------------------------------
-- Eastern Kingdoms
---------------------------------------------------------------------------
Zone(1416, "Alterac Mountains",     S, MT)
Zone(1417, "Arathi Highlands",      F, MT)
Zone(1418, "Badlands",              W, D, MT)
Zone(1419, "Blasted Lands",         W, D)
Zone(1428, "Burning Steppes",       W, MT)
Zone(1430, "Deadwind Pass",         W, MT, H)
Zone(1426, "Dun Morogh",            F, S, MT)
Zone(1431, "Duskwood",              F, H)
Zone(1423, "Eastern Plaguelands",   F, W, H)
Zone(1429, "Elwynn Forest",         F)
Zone(1424, "Hillsbrad Foothills",   F, MT)
Zone(1425, "The Hinterlands",       F, MT)
Zone(1455, "Ironforge",             U, C)
Zone(1432, "Loch Modan",            F, MT)
Zone(1433, "Redridge Mountains",    F, MT)
Zone(nil,  "Riverglades",           F, M)
Zone(1427, "Searing Gorge",         W, MT)
Zone(1421, "Silverpine Forest",     F, W, H)
Zone(1453, "Stormwind City",        F, C)
Zone(1434, "Stranglethorn Vale",    F, MT)
Zone(1435, "Swamp of Sorrows",      F, M, H)
Zone(1420, "Tirisfal Glades",       F, W, H)
Zone(1458, "Undercity",             W, H, U, C)
Zone(1422, "Western Plaguelands",   F, W, H)
Zone(1436, "Westfall",              F, W)
Zone(1437, "Wetlands",              F, M)

Subzone("Booty Bay",          1434, 35,  F, C)
Subzone("Blackrock Mountain", nil,  nil, MT, C) -- between Searing Gorge and Burning Steppes
Subzone("Ruins of Lordaeron", 1420, nil, W, H, C)

---------------------------------------------------------------------------
-- Kalimdor
---------------------------------------------------------------------------
Zone(1440, "Ashenvale",             F)
Zone(1447, "Azshara",               F, MT)
Zone(1413, "The Barrens",           W, D, MT)
Zone(1439, "Darkshore",             F, M)
Zone(1457, "Darnassus",             F, C)
Zone(1443, "Desolace",              W, D)
Zone(1411, "Durotar",               W, D)
Zone(1445, "Dustwallow Marsh",      F, M)
Zone(1448, "Felwood",               F, W, H)
Zone(1444, "Feralas",               F, M)
Zone(1450, "Moonglade",             F)
Zone(nil,  "Mount Hyjal",           F, MT)
Zone(1412, "Mulgore",               F, MT)
Zone(1454, "Orgrimmar",             W, D, C)
Zone(nil,  "Shen'dralas",           F, W, H)
Zone(1451, "Silithus",              W, D)
Zone(1442, "Stonetalon Mountains",  F, MT)
Zone(1446, "Tanaris",               W, D)
Zone(1438, "Teldrassil",            F)
Zone(1441, "Thousand Needles",      D, MT)
Zone(1456, "Thunder Bluff",         MT, C)
Zone(1449, "Un'Goro Crater",        F, M)
Zone(1452, "Winterspring",          F, S, MT)

Subzone("Everlook",           1452, 2255, C)
Subzone("Gadgetzan",          1446, 976,  C)
Subzone("Thalanaar",          1444, 489,  F)
Subzone("Gates of Ahn'Qiraj", 1451, nil,  D, C)

---------------------------------------------------------------------------
-- Dungeons and raids
---------------------------------------------------------------------------
Instance(48,  "Blackfathom Deeps",         C)
Instance(230, "Blackrock Depths",          U, C)
Instance(229, "Blackrock Spire",           U, C)
Instance(469, "Blackwing Lair",            U, C)
Instance(36,  "The Deadmines",             U, C)
Instance(429, "Dire Maul",                 F, H, C)
Instance(90,  "Gnomeregan",                U, C)
Instance(349, "Maraudon",                  M, H, U)
Instance(409, "Molten Core",               U)
Instance(533, "Naxxramas",                 H, C)
Instance(249, "Onyxia's Lair",             U)
Instance(389, "Ragefire Chasm",            U)
Instance(129, "Razorfen Downs",            W, H, C)
Instance(47,  "Razorfen Kraul",            W, C)
Instance(509, "Ruins of Ahn'Qiraj",        D, C)
Instance(189, "Scarlet Monastery",         H, C)
Instance(289, "Scholomance",               H, C)
Instance(33,  "Shadowfang Keep",           F, H, C)
Instance(34,  "The Stockade",              U, C)
Instance(329, "Stratholme",                W, H, C)
Instance(531, "Temple of Ahn'Qiraj",       D, C)
Instance(109, "The Temple of Atal'Hakkar", M, H, C)
Instance(70,  "Uldaman",                   D, U, C)
Instance(43,  "Wailing Caverns",           M, U)
Instance(209, "Zul'Farrak",                W, D, H, C)
Instance(309, "Zul'Gurub",                 F, H, C)

-- Battlegrounds
Instance(30,  "Alterac Valley",            F, S, MT)
Instance(529, "Arathi Basin",              F, MT)
Instance(489, "Warsong Gulch",             F, C)

---------------------------------------------------------------------------
-- Places new in WoW: Forever (IDs are filled in below)
---------------------------------------------------------------------------
Area("Ahn'Qiraj",                 D, C)
Area("Alcaz Prison",              U, C)
Area("Blackmaw Hold",             F, MT, U, C)
Area("City of Dalaran",           C)
Area("Dalaran",                   C)
Area("Darkspear Islands",         F)
Area("The Drowned City",          M, H, C)
Area("Excavation Site: Wetlands", F, M)
Area("The Hall of Thanes",        H, U, C)
Area("Krol'dok Stronghold",       F, MT, C)
Area("The Shaper's Terrace",      F, M)
Area("Valanaar",                  F, C)
Area("The Undergrove",            F) -- not in Wowhead's list; proven by buffs (CONFIRMED.md)
Area("Hyjal Summit",              F) -- not in Wowhead's list; proven by buffs (D-018)
Area("Pinnacle of the Dream",     F) -- not in Wowhead's list; proven by buffs (D-018)
Area("The Rootspire",             F) -- not in Wowhead's list; proven by buffs (D-018)
Area("Zephras Isle",              F, MT)

---------------------------------------------------------------------------
-- IDs for the places above, from /lotl ids on the owner's client
-- (WoW: Forever 1.60.1, 2026-12-18; see DECISIONS.md D-006).
-- map = uiMapID, area = area ID (gives the localized name in every locale).
-- Where a name has several area IDs, the Forever one (16xxx) is used.
---------------------------------------------------------------------------
local IDS = {
    ["Riverglades"]               = { map = 2548, area = 16591 },
    ["Mount Hyjal"]               = { map = 2482, area = 16004 },
    ["Shen'dralas"]               = { map = 2652, area = 16651 },
    ["Zephras Isle"]              = { map = 2521, area = 16593, alsoMap = 2665 },
    ["Darkspear Islands"]         = { map = 2524, area = 16606 },
    ["Ahn'Qiraj"]                 = { area = 3428 },
    ["Alcaz Prison"]              = { area = 16620 },
    ["Blackmaw Hold"]             = { area = 16554 },
    ["City of Dalaran"]           = { area = 16544 },
    ["Dalaran"]                   = { area = 16558 },
    ["The Drowned City"]          = { area = 16550 },
    ["Excavation Site: Wetlands"] = { area = 16732 },
    ["The Hall of Thanes"]        = { area = 16919 },
    ["Krol'dok Stronghold"]       = { area = 16842 },
    ["The Shaper's Terrace"]      = { area = 16667 },
    ["Valanaar"]                  = { area = 16638 },
}

local extra = {}
for _, row in ipairs(rows) do
    local ids = IDS[row.name]
    if ids then
        row.map = row.map or ids.map
        row.area = row.area or ids.area
        if ids.alsoMap then
            extra[#extra + 1] = { kind = row.kind, name = row.name, map = ids.alsoMap, biomes = row.biomes }
        end
    end
end
for _, row in ipairs(extra) do rows[#rows + 1] = row end

ns.Areas = {
    source = "Wowhead Biomes Overview Guide, WoW: Forever patch 1.60.1 (2026-12-03)",
    rows = rows,
}

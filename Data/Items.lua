-- Lay of the Land: biome items, and the buffs that show their bonus is on.
-- Source: Wowhead's WoW: Forever database (1.60.1), read 2026-12-18.
-- The item tooltip always wins over this table; it is only a fallback for
-- items the tooltip scanner has not learned yet.
--
-- Each row: item IDs, name, biomes, effect, buff. The buff is the spell ID of
-- the aura the player has while the bonus is on ("In a Snowy area, ..."). An
-- item whose effect is "doubled" somewhere has a second spell for that part,
-- and the buff's name is often not the item's. No buff ID: a use effect or a
-- proc, which shows nothing until it happens. Two buff IDs: the database has two
-- with the same text, and we do not know which of them the item uses.
--
-- ns.SeedItems.byID:  itemID -> row
-- ns.BiomeBuffs:      spellID -> { biomes, items = { [itemID] = true } }
-- ns.ItemBuffs:       itemID -> { spellID, ... }
local _, ns = ...

local byID, buffs, itemBuffs = {}, {}, {}

local function Add(ids, name, biomes, effect, ...)
    local row = { name = name, biomes = biomes, effect = effect }
    for _, id in ipairs(ids) do
        byID[id] = row
        for _, buff in ipairs({ ... }) do
            buffs[buff] = buffs[buff] or { biomes = biomes, items = {} }
            buffs[buff].items[id] = true
            itemBuffs[id] = itemBuffs[id] or {}
            table.insert(itemBuffs[id], buff)
        end
    end
end

-- forest
Add({ 19120 },  "Rune of the Guard Captain",      { "forest" }, "AP 14 -> 42", 1317999, 1287704)
Add({ 270275 }, "Cleansed Vilebranch Medallion",  { "forest" }, "AP 14 -> 42", 1317999, 1287704)
Add({ 270225 }, "Jewel of the Guard Captain",     { "forest" }, "Spell power 8 -> 24", 1318002, 1318003)
Add({ 270276 }, "Cleansed Vilebranch Icon",       { "forest" }, "Spell power 8 -> 24", 1318002, 1318003)
Add({ 18470 },  "Royal Seal of Eldre'Thalas (Druid)", { "forest" }, "+16 Spirit", 1318478)
Add({ 21566 },  "Rune of Perfection",             { "forest" }, "Spell Piercing 2 -> 6", 1315971)
Add({ 21565 },  "Rune of Perfection",             { "forest" }, "Spell Piercing 3 -> 10", 1317444)
Add({ 21568 },  "Rune of Duty",                   { "forest" }, "Resistances 2 -> 6", 1315990)
Add({ 21567 },  "Rune of Duty",                   { "forest" }, "Resistances 3 -> 10", 1317442)
Add({ 271905 }, "Enriched Seal",                  { "forest" }, "Mp5 3 -> 9", 1316054)
Add({ 271903 }, "Enriched Seal",                  { "forest" }, "Mp5 5 -> 15", 1318132)
Add({ 272059 }, "Darkspear Voodoo Seal",          { "forest" }, "Mp5 3 -> 9", 1316056)
Add({ 272061 }, "Darkspear Voodoo Seal",          { "forest" }, "Mp5 5 -> 15", 1318125)
Add({ 271904 }, "Volunteer's Lucky Seal",         { "forest" }, "Resistances 3 -> 8", 1316058)
Add({ 271906 }, "Volunteer's Lucky Seal",         { "forest" }, "Resistances 4 -> 12", 1318103)
Add({ 272062 }, "Relentless Raider's Seal",       { "forest" }, "Resistances 3 -> 8", 1316052)
Add({ 272060 }, "Relentless Raider's Seal",       { "forest" }, "Resistances 4 -> 12", 1318130)
Add({ 279892 }, "Wisdom of Ursol",                { "forest" }, "Mp5 +4", 1308531)
Add({ 278211 }, "Grovewalker Treads",             { "forest" }, "+5% move speed", 1306076)
Add({ 278480 }, "Foreststalker Treads",           { "forest" }, "Stealth level +1", 1308022)
-- Their buff (1308520) does not name a biome, so we do not trust it as proof
-- until someone has seen that it goes away outside forests.
Add({ 287043 }, "Predaceous Band",                { "forest" }, "+2% move speed")
Add({ 279891 }, "Guidance of Ursoc",              { "forest" }, "+2% move speed")
Add({ 270226 }, "Golden Banana",                  { "forest" }, "Use: +16 -> +32 stats, 15 -> 30 s")
Add({ 277910 }, "Mysticbloom Seed",               { "forest" }, "Use: also +10 Stamina")

-- marsh
Add({ 12930 },  "Briarwood Reed",                 { "marsh" }, "Spell power 15 -> 30", 1318327)
Add({ 278250 }, "Sporebloom Bracers",             { "marsh" }, "Hp5 +30", 1306672)

-- wasteland
Add({ 278253 }, "Fallen Grove Sabatons",          { "wasteland" }, "Mp5 +10", 1306632)
Add({ 277950 }, "Wastewanderer Rations",          { "wasteland" }, "Well Fed lasts longer")
Add({ 11302 },  "Uther's Strength",               { "wasteland", "haunted" }, "Proc 2% -> 4%")
Add({ 20512 },  "Sanctified Orb",                 { "wasteland", "haunted" }, "Use: mana x2")

-- desert
Add({ 274648 }, "The Desert Rose",                { "desert" }, "+7% mounted speed", 1294646)
Add({ 277844 }, "Mirage Mirror",                  { "desert" }, "Use: +25% speed, invisibility")
Add({ 286556 }, "Winds of Tanaris",               { "desert" }, "Use: slow 50% -> 80%")

-- snow
Add({ 278656 }, "Snowrunners",                    { "snow" }, "Spell power 21 -> 42", 1308352)
Add({ 278611 }, "Legguards of Bitter Cold",       { "snow" }, "Crit 1% -> 2%", 1308511)
Add({ 278316 }, "Froststride Sabatons",           { "snow" }, "+3% move speed", 1306908)
Add({ 278223 }, "Fang of the Forlorn",            { "snow" }, "+18 healing, +6 spell damage", 1306905)
Add({ 278224 }, "Yjn'raathma, Sword of the Still Wind", { "snow" }, "Proc: also Fire damage")
Add({ 249469 }, "Frozen Heart of the Mountain",   { "snow" }, "Use: Frost/Shadow power x2")
Add({ 274760 }, "Everlook Delivery Bot",          { "snow" }, "Half as many hits to trigger")

-- mountain
Add({ 278268 }, "Girdle of Living Granite",       { "mountain" }, "+18 healing, +6 spell damage", 1306699)
Add({ 278915 }, "Pauldrons of Shattered Summits", { "mountain" }, "+6 Strength", 1308764)
Add({ 278920 }, "Talusguard Legplates",           { "mountain" }, "Block 1% -> 2%", 1308770)
Add({ 11819 },  "Second Wind",                    { "mountain" }, "Use: mana x2")

-- haunted
Add({ 18472 },  "Royal Seal of Eldre'Thalas (Paladin)", { "haunted" }, "Mp5 +9", 1318477)
Add({ 278433 }, "Loop of Lingering Echoes",       { "haunted" }, "AP 38 -> 50", 1307199)
Add({ 278450 }, "Phantomspeaker Mask",            { "haunted" }, "+18 healing, +6 spell damage", 1307334)

-- underground
Add({ 18469 },  "Royal Seal of Eldre'Thalas (Priest)", { "underground" }, "+16 Spirit", 1318480)

-- city
Add({ 279863 }, "Black Horn Necklace",            { "city" }, "Healing and spell power x2", 1320332)
Add({ 19287 },  "Darkmoon Card: Heroism",         { "city" }, "Heal procs twice as often")

-- volcanic
Add({ 249470 }, "Molten Heart of the Mountain",   { "volcanic" }, "Use: AP x2")

ns.SeedItems = { byID = byID }
ns.BiomeBuffs = buffs
ns.ItemBuffs = itemBuffs

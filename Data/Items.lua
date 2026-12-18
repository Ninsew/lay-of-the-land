-- Lay of the Land: biome item seed list.
-- Source: public guides. Every row is UNVERIFIED until checked in game.
-- The item tooltip always wins over this table; it is only a fallback for
-- items the tooltip scanner has not learned yet.
--
-- byID:   itemID -> { name, biomes, effect, verified }
-- byName: English item name -> same, for items whose ID is not known yet.
local _, ns = ...

local function Row(name, biomes, effect)
    return { name = name, biomes = biomes, effect = effect, verified = false }
end

local byID = {}
local byName = {}

local function Add(ids, name, biomes, effect)
    local row = Row(name, biomes, effect)
    if ids then
        for _, id in ipairs(ids) do
            byID[id] = row
        end
    else
        byName[name] = row
    end
end

-- forest
Add(nil,              "Rune of the Guard Captain",            { "forest" }, "AP 14 -> 42")
Add(nil,              "Cleansed Vilebranch Medallion",        { "forest" }, "AP 14 -> 42")
Add(nil,              "Jewel of the Guard Captain",           { "forest" }, "Spell power 8 -> 24")
Add(nil,              "Cleansed Vilebranch Icon",             { "forest" }, "Spell power 8 -> 24")
Add(nil,              "Golden Banana",                        { "forest" }, "Use: +16 -> +32 stats, 15 -> 30 s")
Add(nil,              "Mysticbloom Seed",                     { "forest" }, "Use: also +10 Stamina")
Add({ 18470 },        "Royal Seal of Eldre'Thalas (Druid)",   { "forest" }, "+16 Spirit")
Add({ 21566, 21565 }, "Rune of Perfection",                   { "forest" }, "Spell resist ignored x3")
Add({ 21568, 21567 }, "Rune of Duty",                         { "forest" }, "Resistances x3")
Add({ 271905, 271903 }, "Enriched Seal",                      { "forest" }, "Mp5 x3")
Add({ 272059, 272061 }, "Darkspear Voodoo Seal",              { "forest" }, "Mp5 x3")
Add({ 271904, 271906 }, "Volunteer's Lucky Seal",             { "forest" }, "Resistance bonus up")
Add({ 272062, 272060 }, "Relentless Raider's Seal",           { "forest" }, "Resistance bonus up")
Add({ 287043 },       "Predaceous Band",                      { "forest" }, "+2% move speed")
Add({ 279891 },       "Guidance of Ursoc",                    { "forest" }, "+2% move speed")
Add({ 279892 },       "Wisdom of Ursol",                      { "forest" }, "Mp5 +4")

-- marsh
Add({ 12930 },        "Briarwood Reed",                       { "marsh" }, "Spell power 15 -> 30")

-- wasteland / desert / haunted
-- Guides disagree: wasteland + haunted vs desert + haunted. Tooltip decides.
Add({ 11302 },        "Uther's Strength",                     { "wasteland", "haunted" }, "Proc 2% -> 4%")
Add({ 20512 },        "Sanctified Orb",                       { "wasteland", "haunted" }, "Use: mana x2")
Add({ 18472 },        "Royal Seal of Eldre'Thalas (Paladin)", { "haunted" }, "Mp5 +9")
Add({ 277950 },       "Wastewanderer Rations",                { "wasteland" }, "Well Fed lasts longer")

-- desert
Add({ 274648 },       "The Desert Rose",                      { "desert" }, "+7% mounted speed")
Add({ 277844 },       "Mirage Mirror",                        { "desert" }, "Use: +25% speed, invisibility")
Add({ 286556 },       "Winds of Tanaris",                     { "desert" }, "Use: slow 50% -> 80%")

-- snow
Add({ 249469 },       "Frozen Heart of the Mountain",         { "snow" }, "Use: Frost/Shadow power x2")
Add({ 274760 },       "Everlook Delivery Bot",                { "snow" }, "Half as many hits to trigger")

-- mountain
Add({ 11819 },        "Second Wind",                          { "mountain" }, "Use: mana x2")

-- underground
Add({ 18469 },        "Royal Seal of Eldre'Thalas (Priest)",  { "underground" }, "+16 Spirit")

-- city
Add({ 279863 },       "Black Horn Necklace",                  { "city" }, "Healing and spell power x2")
Add({ 19287 },        "Darkmoon Card: Heroism",               { "city" }, "Heal procs twice as often")

-- volcanic
Add({ 249470 },       "Molten Heart of the Mountain",         { "volcanic" }, "Use: AP x2")

ns.SeedItems = { byID = byID, byName = byName }

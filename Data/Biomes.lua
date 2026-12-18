-- Lay of the Land: the 10 biome definitions.
-- Colors are chosen to stay readable on a dark background.
local _, ns = ...
local L = ns.L

local MEDIA = "Interface\\AddOns\\LayOfTheLand\\Media\\"

local function Biome(id, hex)
    return {
        id = id,
        name = L["BIOME_" .. id],
        hex = hex,
        r = tonumber(hex:sub(1, 2), 16) / 255,
        g = tonumber(hex:sub(3, 4), 16) / 255,
        b = tonumber(hex:sub(5, 6), 16) / 255,
        icon = MEDIA .. id, -- Media/<id>.tga, added in phase 2
    }
end

ns.BiomeOrder = {
    "forest", "marsh", "wasteland", "desert", "snow",
    "mountain", "haunted", "underground", "city", "volcanic",
}

ns.Biomes = {
    forest      = Biome("forest",      "6FBF4A"),
    marsh       = Biome("marsh",       "3FA89A"),
    wasteland   = Biome("wasteland",   "B08A5A"),
    desert      = Biome("desert",      "E6C36A"),
    snow        = Biome("snow",        "A9D8F0"),
    mountain    = Biome("mountain",    "8C97A6"),
    haunted     = Biome("haunted",     "9B7FD4"),
    underground = Biome("underground", "7A7A7A"),
    city        = Biome("city",        "E0A43A"),
    volcanic    = Biome("volcanic",    "E0573A"),
}

for i, id in ipairs(ns.BiomeOrder) do
    ns.Biomes[id].order = i
end

-- "|cffRRGGBBName|r"
function ns.ColoredBiomeName(id)
    local biome = ns.Biomes[id]
    if not biome then return L["BIOME_UNKNOWN"] end
    return "|cff" .. biome.hex .. biome.name .. "|r"
end

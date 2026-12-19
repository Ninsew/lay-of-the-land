-- Lay of the Land: which equipped items are biome items, and are they on?
--
-- An item's biomes come from, in order:
--   1. its own tooltip: the "... in <Biome> areas" phrase (enUS clients),
--      cached in LayOfTheLandDB.learnedItems;
--   2. the seed list in Data/Items.lua.
-- Whether it is active comes from the current biomes (Detect.lua), because the
-- game does not show it (see DECISIONS.md D-004).
--
-- Public:
--   LotL:GetBiomeItems()            -> list of equipped biome items
--   LotL:GetItemBiomes(itemID, link) -> biomes list or nil
--   LotL:GetItemState(biomes)        -> "active" | "inactive" | "unknown"
--   callback "GEAR_CHANGED" (items)
local _, ns = ...
local LotL = ns.LotL

local IS_ENGLISH = (GetLocale() == "enUS" or GetLocale() == "enGB")

-- Words in the tooltip phrase -> biome id. The game's own biome names are
-- longer ("Forest and Grassland", "Cavernous or Underground"), so match words.
local PHRASE_WORDS = {
    forest = "forest", grassland = "forest",
    marsh = "marsh", swamp = "marsh",
    wasteland = "wasteland",
    desert = "desert",
    snow = "snow", snowy = "snow",
    mountain = "mountain", mountainous = "mountain",
    haunted = "haunted",
    cavernous = "underground", underground = "underground",
    stronghold = "city", city = "city",
    strongholds = "city", cities = "city",
    volcanic = "volcanic",
}

-- Slots that can hold biome items. Shirt (4) and tabard (19) are skipped.
local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }

local function ItemIDFromLink(link)
    return link and tonumber(link:match("item:(%d+)"))
end

local function NameFromLink(link)
    return link and link:match("%[(.-)%]")
end

-- Biomes named in one tooltip line, or nil.
local function ParseLine(text)
    if type(text) ~= "string" then return nil end
    text = text:lower()
    -- The game writes "in Snowy areas", but "in Strongholds and Cities".
    return ns.BiomesInPhrase(text:match(" in ([%a%s,']-) areas") or text:match(" in (strongholds and cities)"))
end
ns.ParseBiomeLine = ParseLine

-- Biomes named in a phrase like "stronghold or city", or nil.
function ns.BiomesInPhrase(phrase)
    if not phrase then return nil end
    local found, seen = {}, {}
    for word in phrase:gmatch("%a+") do
        local id = PHRASE_WORDS[word]
        if id and not seen[id] then
            seen[id] = true
            found[#found + 1] = id
        end
    end
    return #found > 0 and found or nil
end

-- Biomes in the text of a buff: "In a Desert area, mounted speed increased...".
-- Singular, with "a": item effects say "in Desert areas" and can also leave a
-- buff outside the biome. A few buffs leave out "area": "In a Stronghold or
-- City, healing done...".
function ns.ParseBuffText(text)
    if type(text) ~= "string" then return nil end
    text = " " .. text:lower()
    return ns.BiomesInPhrase(text:match(" in an? ([%a%s,']-) area%f[%A]") or text:match("^ in an? ([%a%s']-),"))
end

-- Left-hand text of a tooltip from C_TooltipInfo, or nil if unreadable.
local function LinesFrom(getter, ...)
    if not getter then return nil end
    local ok, data = pcall(getter, ...)
    if ok and type(data) == "table" and data.lines then
        local out = {}
        for i, line in ipairs(data.lines) do out[i] = line.leftText end
        return out
    end
    return nil
end

-- Biomes named anywhere in a tooltip. Returns false if the tooltip was readable
-- but names none, nil if it could not be read, otherwise:
--   { biomes }                             the item's own effect
--   { biomes, set = true, setName, need }  only a set bonus names a biome;
--                                          need = pieces the bonus asks for,
--                                          nil when the bonus is on.
-- The game writes "(4) Set: ..." for a bonus that needs more pieces, and
-- "Set: ..." once enough are worn.
local function ScanLines(lines)
    if not IS_ENGLISH then return nil end
    if not lines or #lines == 0 then return nil end
    local own, on, off = {}, {}, {}
    local need, setName
    local function Merge(list, found)
        for _, id in ipairs(found) do
            if not list[id] then
                list[id] = true
                list[#list + 1] = id
            end
        end
    end
    for _, text in ipairs(lines) do
        if type(text) == "string" then
            setName = setName or text:match("^(.+) %(%d+/%d+%)$")
            local found = ParseLine(text)
            if found then
                local pieces = tonumber(text:match("^%((%d+)%) Set:"))
                if pieces then
                    need = math.min(need or pieces, pieces)
                    Merge(off, found)
                elseif text:find("^Set:") then
                    Merge(on, found)
                else
                    Merge(own, found)
                end
            end
        end
    end
    local function List(list)
        local out = {}
        for i, id in ipairs(list) do out[i] = id end
        return out
    end
    if #own > 0 then return { biomes = List(own) } end
    if #on > 0 then return { biomes = List(on), set = true, setName = setName } end
    if #off > 0 then return { biomes = List(off), set = true, setName = setName, need = need } end
    return false
end
ns.ScanBiomeLines = ScanLines

-- Learn an item's biomes once from its tooltip. getter/args read the tooltip
-- (e.g. C_TooltipInfo.GetBagItem, bag, slot). Returns false if the tooltip
-- could not be read yet, true otherwise.
function LotL:LearnItem(itemID, link, getter, ...)
    local db = self.db
    if not itemID or not db or db.learnedItems[itemID] ~= nil then return true end
    if not IS_ENGLISH then return true end
    local found = ScanLines(LinesFrom(getter, ...))
    if found then
        db.learnedItems[itemID] = { biomes = found.biomes, set = found.set, name = NameFromLink(link) }
    elseif found == false then
        db.learnedItems[itemID] = false -- not a biome item
    else
        return false
    end
    return true
end

function LotL:GetItemBiomes(itemID, link)
    if itemID and self.db and self.db.learnedItems[itemID] then
        local learned = self.db.learnedItems[itemID]
        return learned and learned.biomes or nil
    end
    local seed = ns.SeedItems
    local row = itemID and seed.byID[itemID]
    return row and row.biomes or nil
end

-- True when only a set bonus, not the item itself, depends on the biome.
function LotL:IsSetBonusItem(itemID)
    local learned = self.db and self.db.learnedItems[itemID]
    return learned and learned.set or false
end

function LotL:GetItemState(biomes)
    if not biomes then return "unknown" end
    local current = self:GetCurrentBiomes()
    if not current or current.confidence == "unknown" then return "unknown" end
    for _, here in ipairs(current.biomes) do
        for _, needed in ipairs(biomes) do
            if here == needed then return "active" end
        end
    end
    if current.confidence == "partial" then return "unknown" end
    return "inactive"
end

local items = {}

function LotL:GetBiomeItems()
    return items
end

local retryPending = false

local function Rescan()
    local list = {}
    local unreadable = false
    local setsSeen = {}
    for _, slot in ipairs(SLOTS) do
        local link = GetInventoryItemLink("player", slot)
        local itemID = ItemIDFromLink(link)
        if itemID then
            -- Learn from the tooltip once per item; the text does not change.
            local getter = C_TooltipInfo and C_TooltipInfo.GetInventoryItem
            if not LotL:LearnItem(itemID, link, getter, "player", slot) then
                unreadable = true
            end
            local biomes = LotL:GetItemBiomes(itemID, link)
            local name = NameFromLink(link)
            local isSet = LotL:IsSetBonusItem(itemID)
            if isSet then
                -- How many pieces are worn changes, so read it again. List the
                -- set once, and only while enough pieces are worn.
                local scan = ScanLines(LinesFrom(getter, "player", slot))
                local key = scan and (scan.setName or itemID)
                if scan and not scan.need and not setsSeen[key] then
                    setsSeen[key] = true
                    biomes, name = scan.biomes, scan.setName or name
                else
                    biomes = nil
                end
            end
            if biomes then
                list[#list + 1] = {
                    slot = slot,
                    itemID = itemID,
                    link = link,
                    name = name,
                    set = isSet,
                    icon = GetInventoryItemTexture("player", slot),
                    biomes = biomes,
                }
            end
        end
    end
    items = list
    LotL.callbacks:Fire("GEAR_CHANGED", items)

    -- Item data may not be cached right after login: try once more.
    if unreadable and not retryPending and C_Timer and C_Timer.After then
        retryPending = true
        C_Timer.After(2, function()
            retryPending = false
            Rescan()
        end)
    end
end

local pending = false
local function ScheduleRescan()
    if pending then return end
    pending = true
    local function run()
        pending = false
        Rescan()
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.3, run) else run() end
end

LotL.callbacks:Register("READY", "Gear", function()
    LotL:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", ScheduleRescan)
    LotL:RegisterEvent("PLAYER_ENTERING_WORLD", ScheduleRescan)
    Rescan()
end)

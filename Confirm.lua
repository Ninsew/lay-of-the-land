-- Lay of the Land: proof from the game that a biome bonus is on.
--
-- While a biome item's equip bonus is on, the player has a buff (listed in
-- Data/Items.lua), and its text names the biome: "In a Desert area, mounted speed
-- increased by 7%." (DECISIONS.md D-007). So:
--   * the buff is there: the bonus is on, and this place has that biome, even
--     if the area table (Detect.lua) does not say so;
--   * no buff: proves nothing (the bonus may need a mount, say), so the table
--     still counts.
--
-- A place the table got wrong is remembered in LayOfTheLandDB.learned. Dungeon
-- rooms without a name are not, because the biome can differ between rooms.
--
-- Every proof, also where the table was right, goes to Proofs.lua.
--
-- Public:
--   LotL:IsConfirmed(itemID)  -> true while the game shows the item's buff
--   LotL:GetWornState(item)   -> "active" | "inactive" | "unknown"
--   LotL:GetExtraBiomes(ctx)  -> { [biome] = "live" | "learned" }
--   LotL:GetProofText()       -> "spellID:biome,..." or nil, for reports
--   LotL:ForgetPlaces()
--   callback "CONFIRM_CHANGED"
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

local IS_ENGLISH = (GetLocale() == "enUS" or GetLocale() == "enGB")

-- The zone name can change a moment before the buff goes, so a buff that
-- disagrees with the table only counts after this long in one place.
local SETTLE = 5

local MAX_AURAS = 80

local confirmed = {}             -- itemID -> true
local live = { key = nil }       -- key, biomes = { [biome] = spellID }
local placeKey, placeSince

local function Hidden(v)
    return issecretvalue and issecretvalue(v) and true or false
end

-- "Zone|Subzone", or "i<instanceID>|Subzone". Second value: may be stored.
local function PlaceKey(ctx)
    local inside = ctx.instanceType and ctx.instanceType ~= "none"
    local base = inside and ("i" .. tostring(ctx.instanceID)) or tostring(ctx.zone)
    return base .. "|" .. (ctx.subzone or ""), not inside or ctx.subzone ~= nil
end

---------------------------------------------------------------------------
-- Reading buffs
---------------------------------------------------------------------------

local textCache = {} -- spellID -> biomes named in the buff's text, or false

local function BiomesOfBuff(index, spellID)
    if ns.BiomeBuffs[spellID] then return ns.BiomeBuffs[spellID].biomes end
    if not IS_ENGLISH then return nil end
    if textCache[spellID] ~= nil then return textCache[spellID] or nil end
    local getter = C_TooltipInfo and (C_TooltipInfo.GetUnitAura or C_TooltipInfo.GetUnitBuff)
    if not getter then return nil end
    local ok, data = pcall(getter, "player", index, "HELPFUL")
    local line = ok and type(data) == "table" and data.lines and data.lines[2]
    local text = line and line.leftText
    if text == nil or Hidden(text) or type(text) ~= "string" or text == "" then return nil end
    textCache[spellID] = ns.ParseBuffText(text) or false
    return textCache[spellID] or nil
end

-- List of { name, spellID, biomes }, or nil if the game hides buffs now.
local function ReadBiomeBuffs()
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return nil end
    local out = {}
    for i = 1, MAX_AURAS do
        local ok, aura = pcall(get, "player", i, "HELPFUL")
        if not ok or Hidden(aura) then return nil end
        if not aura then break end
        if Hidden(aura.name) or Hidden(aura.spellId) then return nil end
        local biomes = aura.spellId and BiomesOfBuff(i, aura.spellId)
        if biomes then
            out[#out + 1] = { name = aura.name, spellID = aura.spellId, biomes = biomes }
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Checking
---------------------------------------------------------------------------

local function SameKeys(a, b)
    for k in pairs(a) do if not b[k] then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
end

local function Remember(key, biome, spellID)
    local learned = LotL.db.learned
    local row = learned[key]
    if row and row[biome] then return end
    learned[key] = row or {}
    learned[key][biome] = spellID
    if LotL.db.newPlaceMessage then
        LotL:Print(L["CONFIRM_NEW_PLACE_FMT"]:format(ns.ColoredBiomeName(biome)))
    end
end

local Schedule

local function Check()
    local ctx = LotL:GetLocationContext()
    local key, mayStore = PlaceKey(ctx)
    local now = GetTime()
    local moved = key ~= placeKey
    if moved then placeKey, placeSince = key, now end

    local buffs = ReadBiomeBuffs()
    local known = {}
    for _, id in ipairs(ns.Detect.TableBiomes(ctx)) do known[id] = true end
    local again = ns.Proofs.WatchMissing(ctx, key, mayStore, known, buffs)
    if again then Schedule(again + 0.1, "missing") end

    if not buffs then
        -- Hidden (combat): keep what we saw, but not for another place.
        if not moved then return end
        buffs = {}
    end

    local settled = now - placeSince >= SETTLE

    local biomes, items = {}, {}
    for _, buff in ipairs(buffs) do
        if not settled then Schedule(SETTLE - (now - placeSince) + 0.1) end
        local agrees = false
        for _, id in ipairs(buff.biomes) do agrees = agrees or known[id] or false end
        if agrees or settled then
            -- "In a Forest or Marsh area" does not say which of them it is.
            if #buff.biomes == 1 then
                local id = buff.biomes[1]
                biomes[id] = buff.spellID
                if not known[id] and mayStore then Remember(key, id, buff.spellID) end
                if settled and (known[id] or mayStore) then ns.Proofs.Prove(ctx, known[id] or false, id, buff) end
            end
            for _, item in ipairs(LotL:GetBiomeItems()) do
                local known = ns.BiomeBuffs[buff.spellID]
                if known and known.items[item.itemID]
                    or not known and item.name and strtrim(item.name) == strtrim(buff.name or "") then
                    items[item.itemID] = true
                end
            end
        end
    end

    local changed = live.key ~= key or not SameKeys(items, confirmed)
        or not SameKeys(biomes, live.biomes or {})
    confirmed = items
    live = { key = key, biomes = biomes }
    if changed then
        LotL:RefreshBiomes()
        LotL.callbacks:Fire("CONFIRM_CHANGED")
    end
end

-- One pending check per delay: buffs and zone events come in bursts.
local pending = {}
function Schedule(delay, slot)
    slot = slot or delay > 1 and "late" or "soon"
    if pending[slot] then return end
    pending[slot] = true
    C_Timer.After(delay, function()
        pending[slot] = nil
        Check()
    end)
end

local function Soon() Schedule(0.4) end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

function LotL:IsConfirmed(itemID)
    return itemID and confirmed[itemID] or false
end

function LotL:GetWornState(item)
    if confirmed[item.itemID] then return "active" end
    return self:GetItemState(item.biomes)
end

function LotL:GetExtraBiomes(ctx)
    local out = {}
    local key = PlaceKey(ctx)
    for id in pairs(self.db and self.db.learned[key] or {}) do
        if ns.Biomes[id] then out[id] = "learned" end
    end
    if live.key == key then
        for id in pairs(live.biomes or {}) do out[id] = "live" end
    end
    return out
end

function LotL:GetProofText()
    local ctx = self:GetLocationContext()
    local key = PlaceKey(ctx)
    local seen, out = {}, {}
    local function Add(list)
        for id, spellID in pairs(list or {}) do
            if not seen[id] then
                seen[id] = true
                out[#out + 1] = tostring(spellID) .. ":" .. id
            end
        end
    end
    if live.key == key then Add(live.biomes) end
    Add(self.db.learned[key])
    table.sort(out)
    return #out > 0 and table.concat(out, ",") or nil
end

function LotL:ForgetPlaces()
    self.db.learned = {}
    -- Biomes the list does not have go too; proof that the list is right stays.
    for place, biomes in pairs(self.db.proven) do
        for id, p in pairs(biomes) do
            if not p.listed then biomes[id] = nil end
        end
        if not next(biomes) then self.db.proven[place] = nil end
    end
    self:RefreshBiomes()
    self:Print(L["FORGOT_PLACES"])
end

LotL.callbacks:Register("READY", "Confirm", function()
    for _, event in ipairs({
        "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
        "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED",
    }) do
        LotL:RegisterEvent(event, Soon)
    end
    LotL:RegisterUnitEvent("UNIT_AURA", "player", Soon)
    Soon()
end)
LotL.callbacks:Register("GEAR_CHANGED", "Confirm", Soon)

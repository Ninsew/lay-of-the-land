-- Lay of the Land: detection engine.
--
-- The game has no biome API, and item tooltips and auras do not change with
-- the biome (see DECISIONS.md D-004), so the biome comes from our area table.
--
-- Public:
--   LotL:GetCurrentBiomes() -> { biomes = {...}, source,
--                                confidence ("known" | "partial" | "unknown"),
--                                ("partial": only proven by a buff, so
--                                other biomes may be missing)
--                                extra = { [biome] = "live" | "learned" },
--                                key, matchedBy, ctx }
--   callback "BIOME_CHANGED" (new, old)
local _, ns = ...
local LotL = ns.LotL

local IS_ENGLISH = (GetLocale() == "enUS" or GetLocale() == "enGB")

---------------------------------------------------------------------------
-- Indexes, built once at load
---------------------------------------------------------------------------

local byMap, byInstance = {}, {}
local byName = {}          -- lower-case English name -> rows
local byLocalName = {}     -- localized name (from area IDs, any locale) -> rows

local function AddTo(index, key, row)
    index[key] = index[key] or {}
    table.insert(index[key], row)
end

local indexed = false
local function BuildIndexes()
    if indexed then return end
    indexed = true
    local getAreaInfo = C_Map and C_Map.GetAreaInfo
    for _, row in ipairs(ns.Areas.rows) do
        if row.map then byMap[row.map] = row end
        if row.instance then byInstance[row.instance] = row end
        AddTo(byName, row.name:lower(), row)
        if row.area and getAreaInfo then
            local ok, localName = pcall(getAreaInfo, row.area)
            if ok and type(localName) == "string" and localName ~= "" then
                AddTo(byLocalName, strtrim(localName), row)
            end
        end
    end
    -- A town also has the biomes of the zone around it: The Desert Rose works
    -- in Gadgetzan (DECISIONS.md D-010).
    for _, row in ipairs(ns.Areas.rows) do
        local zone = row.kind == "subzone" and byMap[row.parentMap or 0]
        if zone then
            local merged, have = {}, {}
            for _, list in ipairs({ row.biomes, zone.biomes }) do
                for _, id in ipairs(list) do
                    if not have[id] then
                        have[id] = true
                        merged[#merged + 1] = id
                    end
                end
            end
            row.biomes = merged
        end
    end
end

---------------------------------------------------------------------------
-- Lookup: instance -> subzone -> uiMapID (walking up parents) -> zone name
---------------------------------------------------------------------------

local function FirstOfKind(list, kinds, ctx)
    if not list then return nil end
    for _, row in ipairs(list) do
        if kinds[row.kind] then
            -- a subzone only counts inside its own zone
            local inScope = not row.parentMap
                or row.parentMap == ctx.mapID
                or row.parentMap == ctx.parentMapID
            if inScope then return row end
        end
    end
end

local INSTANCE_KINDS = { instance = true, area = true }
local SUBZONE_KINDS = { subzone = true, area = true }
local ZONE_KINDS = { zone = true, area = true }

-- Zone-level row for a uiMapID: the map itself, then its parents.
local function RowForMap(id)
    local guard = 0
    while id and id ~= 0 and guard < 6 do
        guard = guard + 1
        local row = byMap[id]
        if row then return row end
        local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
        local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if not info or (info.mapType and info.mapType < zoneType) then return nil end
        id = info.parentMapID
    end
end

-- Row for a place on the world map: a named area inside the zone that has
-- biomes of its own (Gadgetzan), otherwise the zone.
local function LookupMap(mapID, areaName)
    BuildIndexes()
    if areaName then
        areaName = strtrim(areaName)
        local ctx = { mapID = mapID }
        local row = FirstOfKind(byLocalName[areaName], SUBZONE_KINDS, ctx)
            or (IS_ENGLISH and FirstOfKind(byName[areaName:lower()], SUBZONE_KINDS, ctx))
        if row then return row end
    end
    return RowForMap(mapID)
end

local function Lookup(ctx)
    -- 1. Instances never inherit their zone's biomes.
    if ctx.instanceType and ctx.instanceType ~= "none" then
        local row = ctx.instanceID and byInstance[ctx.instanceID]
        if row then return row, "instance" end
        if ctx.instanceName then
            row = FirstOfKind(byLocalName[ctx.instanceName], INSTANCE_KINDS, ctx)
            if row then return row, "instance area" end
        end
        if IS_ENGLISH and ctx.instanceName then
            row = FirstOfKind(byName[ctx.instanceName:lower()], INSTANCE_KINDS, ctx)
            if row then return row, "instance name" end
        end
        -- The zone inside may have another name than the instance (D-017).
        if ctx.zone then
            row = FirstOfKind(byLocalName[ctx.zone], INSTANCE_KINDS, ctx)
                or (IS_ENGLISH and FirstOfKind(byName[ctx.zone:lower()], INSTANCE_KINDS, ctx))
            if row then return row, "instance zone" end
        end
        return nil, "instance"
    end

    -- 2. Subzones with biomes on top of their zone's (Gadgetzan, Booty Bay...).
    if ctx.subzone then
        local row = FirstOfKind(byLocalName[ctx.subzone], SUBZONE_KINDS, ctx)
        if row then return row, "subzone" end
        if IS_ENGLISH then
            row = FirstOfKind(byName[ctx.subzone:lower()], SUBZONE_KINDS, ctx)
            if row then return row, "subzone name" end
        end
    end

    -- 3. uiMapID, then parent maps down to zone level.
    local mapRow = RowForMap(ctx.mapID)
    if mapRow then return mapRow, "map" end

    -- 4. Zones new in Forever: area ID (any locale), then English zone name.
    for _, name in ipairs({ ctx.zone, ctx.mapName }) do
        if name then
            local row = FirstOfKind(byLocalName[name], ZONE_KINDS, ctx)
            if row then return row, "zone area" end
        end
    end
    if IS_ENGLISH then
        for _, name in ipairs({ ctx.zone, ctx.mapName }) do
            if name then
                local row = FirstOfKind(byName[name:lower()], ZONE_KINDS, ctx)
                if row then return row, "zone name" end
            end
        end
    end
    return nil, "none"
end

---------------------------------------------------------------------------
-- State and events
---------------------------------------------------------------------------

local function SortedBiomes(list)
    local out = {}
    for i, id in ipairs(list) do out[i] = id end
    table.sort(out, function(a, b)
        return (ns.Biomes[a] and ns.Biomes[a].order or 99) < (ns.Biomes[b] and ns.Biomes[b].order or 99)
    end)
    return out
end

-- Biomes the table gives a place, before any proof from the game.
local function TableBiomes(ctx)
    BuildIndexes()
    local row = Lookup(ctx)
    return row and row.biomes or {}
end

-- Add biomes the game has proven here (Confirm.lua) to the table's.
local function AddProven(result)
    local extra = LotL.GetExtraBiomes and LotL:GetExtraBiomes(result.ctx) or {}
    result.extra = extra
    local have = {}
    for _, id in ipairs(result.biomes) do have[id] = true end
    local added = false
    for id in pairs(extra) do
        if not have[id] then
            result.biomes[#result.biomes + 1] = id
            added = true
        end
    end
    if added then
        result.biomes = SortedBiomes(result.biomes)
        if result.confidence == "unknown" then
            result.confidence = "partial"
            result.source = "game"
        end
    end
    return result
end

local function Evaluate()
    BuildIndexes()
    local ctx = LotL:GetLocationContext()
    local row, matchedBy = Lookup(ctx)
    local result
    if row then
        result = {
            biomes = SortedBiomes(row.biomes),
            source = "table",
            confidence = "known",
            key = row.name,
            matchedBy = matchedBy,
            ctx = ctx,
        }
    else
        result = {
            biomes = {},
            source = "none",
            confidence = "unknown",
            matchedBy = matchedBy,
            ctx = ctx,
        }
    end
    return AddProven(result)
end

local current
local function SetKey(result)
    return table.concat(result.biomes, ",") .. "|" .. result.confidence
end

local function Update()
    local new = Evaluate()
    local old = current
    current = new
    if not old or SetKey(old) ~= SetKey(new) then
        LotL:Debug("Biome:", table.concat(new.biomes, ", "), "(" .. tostring(new.key) .. ", " .. new.matchedBy .. ")")
        LotL.callbacks:Fire("BIOME_CHANGED", new, old)
    end
end

function LotL:RefreshBiomes()
    Update()
end

-- Zone text can lag a frame behind the event; collapse bursts into one check.
local pending = false
local function ScheduleUpdate()
    if pending then return end
    pending = true
    local function run()
        pending = false
        Update()
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.2, run)
    else
        run()
    end
end

function LotL:GetCurrentBiomes()
    if not current then Update() end
    return current
end

-- One line for "this place is in the wrong biome" reports.
function LotL:GetReportString()
    local r = self:GetCurrentBiomes()
    local c = r.ctx
    local proof = self.GetProofText and self:GetProofText()
    return table.concat({
        "LOTL1",
        "v=" .. tostring(self.version),
        "map=" .. tostring(c.mapID),
        "zone=" .. tostring(c.zone),
        "sub=" .. tostring(c.subzone or ""),
        "inst=" .. tostring(c.instanceID) .. ":" .. tostring(c.instanceType),
        "biomes=" .. table.concat(r.biomes, ","),
        "by=" .. tostring(r.matchedBy),
        "loc=" .. GetLocale(),
    }, "|") .. (proof and ("|proof=" .. proof) or "")
end

---------------------------------------------------------------------------
-- /lotl ids: find uiMapIDs and area IDs for rows that only have a name.
-- English client only (it compares English names). Prints a summary and
-- stores the full result in LayOfTheLandDB.idScan.
---------------------------------------------------------------------------

function LotL:ScanIDs()
    if not IS_ENGLISH then
        self:Print("/lotl ids needs an English client.")
        return
    end
    local wanted = {}
    for _, row in ipairs(ns.Areas.rows) do
        if (row.kind == "zone" and not row.map) or (row.kind == "area" and not row.area) then
            wanted[row.name:lower()] = row.name
        end
    end
    local found = {}
    local function Note(name, kind, id, extra)
        local key = wanted[name:lower()]
        if not key then return end
        found[key] = found[key] or {}
        table.insert(found[key], kind .. id .. (extra or ""))
    end
    if C_Map and C_Map.GetMapInfo then
        for id = 1, 5000 do
            local info = C_Map.GetMapInfo(id)
            if info and info.name then
                Note(info.name, "m", id, "(t" .. tostring(info.mapType) .. ",p" .. tostring(info.parentMapID) .. ")")
            end
        end
    end
    if C_Map and C_Map.GetAreaInfo then
        for id = 1, 40000 do
            local ok, name = pcall(C_Map.GetAreaInfo, id)
            if ok and type(name) == "string" and name ~= "" then
                Note(name, "a", id)
            end
        end
    end
    local parts, missing = { "LOTLIDS", "v=" .. tostring(self.version) }, {}
    local names = {}
    for _, name in pairs(wanted) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        if found[name] then
            parts[#parts + 1] = name .. "=" .. table.concat(found[name], ",")
        else
            missing[#missing + 1] = name
        end
    end
    if #missing > 0 then parts[#parts + 1] = "missing=" .. table.concat(missing, ",") end
    local line = table.concat(parts, "|")
    self.db.idScan = line
    self:Print(line)
    self:Print("Saved. /reload to write it to disk.")
end

ns.Detect = {
    Lookup = Lookup, Evaluate = Evaluate,
    LookupMap = LookupMap, SortedBiomes = SortedBiomes, TableBiomes = TableBiomes,
}

LotL.callbacks:Register("READY", "Detect", function()
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
        LotL:RegisterEvent(event, ScheduleUpdate)
    end
    Update()
end)

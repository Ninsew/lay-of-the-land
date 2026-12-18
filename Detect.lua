-- Lay of the Land: detection engine.
--
-- The game has no biome API, and item tooltips and auras do not change with
-- the biome (see DECISIONS.md D-004), so the biome comes from our area table.
--
-- Public:
--   LotL:GetCurrentBiomes() -> { biomes = {...}, source, confidence,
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
local subzoneByLocal = {}  -- localized subzone name (from area IDs) -> rows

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
                AddTo(subzoneByLocal, localName, row)
            end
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

local function Lookup(ctx)
    -- 1. Instances never inherit their zone's biomes.
    if ctx.instanceType and ctx.instanceType ~= "none" then
        local row = ctx.instanceID and byInstance[ctx.instanceID]
        if row then return row, "instance" end
        if IS_ENGLISH and ctx.instanceName then
            row = FirstOfKind(byName[ctx.instanceName:lower()], INSTANCE_KINDS, ctx)
            if row then return row, "instance name" end
        end
        return nil, "instance"
    end

    -- 2. Subzone overrides (Gadgetzan, Booty Bay...).
    if ctx.subzone then
        local row = FirstOfKind(subzoneByLocal[ctx.subzone], SUBZONE_KINDS, ctx)
        if row then return row, "subzone" end
        if IS_ENGLISH then
            row = FirstOfKind(byName[ctx.subzone:lower()], SUBZONE_KINDS, ctx)
            if row then return row, "subzone name" end
        end
    end

    -- 3. uiMapID, then parent maps down to zone level.
    local id, guard = ctx.mapID, 0
    while id and id ~= 0 and guard < 6 do
        guard = guard + 1
        local row = byMap[id]
        if row then return row, "map" end
        local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
        local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if not info or (info.mapType and info.mapType < zoneType) then break end
        id = info.parentMapID
    end

    -- 4. Zones new in Forever: English zone name.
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

local function Evaluate()
    BuildIndexes()
    local ctx = LotL:GetLocationContext()
    local row, matchedBy = Lookup(ctx)
    local result
    if row then
        result = {
            biomes = SortedBiomes(row.biomes),
            source = "table",
            confidence = row.verified and "confirmed" or "likely",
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
    return result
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
    }, "|")
end

ns.Detect = { Lookup = Lookup, Evaluate = Evaluate }

LotL.callbacks:Register("READY", "Detect", function()
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
        LotL:RegisterEvent(event, ScheduleUpdate)
    end
    Update()
end)

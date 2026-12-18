-- LotLProbe: throwaway detection spike for Lay of the Land (phase 1).
-- Finds out how WoW Forever exposes biomes. Writes everything to LotLProbeDB.
--
--   /lotlprobe [label]   run every check once and save it as a run
--   /lotlprobe watch     toggle watch mode: log events, aura changes and
--                        biome item tooltips every time the zone changes
--   /lotlprobe clear     delete all saved runs and watch logs
--
-- After probing: /reload (or log out) so the game writes
-- WTF/Account/<ACC>/SavedVariables/LotLProbe.lua

local VERSION = "0.1.0"
local MAX_RUNS = 60
local MAX_WATCH_LOG = 600
local MAX_SNAPSHOTS = 120

-- Names we look for in the API.
local API_PATTERNS = { "biome", "terrain", "environment", "habitat", "landscape" }

-- Words that mark an item tooltip line as biome related (enUS; the probe
-- records whole tooltips, so other locales still show up as raw text).
local BIOME_WORDS = {
    "biome", "forest", "marsh", "wasteland", "desert", "snow",
    "mountain", "haunted", "underground", "city", "volcanic",
    "water", "swim", "underwater", "luffa",
}

-- Seed list from the build plan (unverified).
local SEED_IDS = {
    [18470] = true, [21566] = true, [21565] = true, [21568] = true, [21567] = true,
    [271905] = true, [271903] = true, [272059] = true, [272061] = true,
    [271904] = true, [271906] = true, [272062] = true, [272060] = true,
    [287043] = true, [279891] = true, [279892] = true, [12930] = true,
    [11302] = true, [20512] = true, [18472] = true, [277950] = true,
    [274648] = true, [277844] = true, [286556] = true, [249469] = true,
    [274760] = true, [11819] = true, [18469] = true, [279863] = true,
    [249470] = true,
}
local SEED_NAMES = {
    ["Rune of the Guard Captain"] = true,
    ["Cleansed Vilebranch Medallion"] = true,
    ["Jewel of the Guard Captain"] = true,
    ["Cleansed Vilebranch Icon"] = true,
    ["Golden Banana"] = true,
    ["Mysticbloom Seed"] = true,
}

local db

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function Print(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[#parts + 1] = tostring((select(i, ...)))
    end
    DEFAULT_CHAT_FRAME:AddMessage("|cff6fbf4aLotLProbe:|r " .. table.concat(parts, " "))
end

local function Resolve(path)
    local value = _G
    for part in path:gmatch("[^%.]+") do
        if type(value) ~= "table" then return nil end
        value = value[part]
    end
    return value
end

local function ColorString(r, g, b)
    if type(r) ~= "number" then return nil end
    return string.format("%.2f %.2f %.2f", r, g or 0, b or 0)
end

local function ColorOf(c)
    if type(c) ~= "table" then return nil end
    if type(c.GetRGB) == "function" then
        local ok, r, g, b = pcall(c.GetRGB, c)
        if ok then return ColorString(r, g, b) end
    end
    return ColorString(c.r, c.g, c.b)
end

-- Turn any value into something SavedVariables can store.
local function Clean(value, depth)
    local t = type(value)
    if t == "nil" or t == "number" or t == "string" or t == "boolean" then
        return value
    end
    if t == "table" then
        depth = depth or 0
        if type(value.GetRGB) == "function" then
            return ColorOf(value)
        end
        if depth >= 3 then return "<table>" end
        local out, n = {}, 0
        for k, v in pairs(value) do
            if type(v) ~= "function" then
                n = n + 1
                if n > 60 then
                    out["_truncated"] = true
                    break
                end
                local key = (type(k) == "number" or type(k) == "string") and k or tostring(k)
                out[key] = Clean(v, depth + 1)
            end
        end
        return out
    end
    return "<" .. t .. ">"
end

-- pcall a function and keep every return value, nils included.
local function PackCall(fn, ...)
    local result = {}
    local function collect(ok, ...)
        if not ok then
            result.error = tostring((...))
            return
        end
        result.n = select("#", ...)
        for i = 1, result.n do
            result[i] = Clean((select(i, ...)))
        end
    end
    if type(fn) ~= "function" then
        result.error = "not a function"
        return result
    end
    collect(pcall(fn, ...))
    return result
end

-- Call a global (or dotted path) if it exists.
local function G(path, ...)
    local fn = Resolve(path)
    if type(fn) ~= "function" then return { missing = true } end
    return PackCall(fn, ...)
end

-- First return value of a global call, or nil.
local function G1(path, ...)
    local fn = Resolve(path)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return v end
end

local function NameMatches(name)
    local lower = name:lower()
    for _, p in ipairs(API_PATTERNS) do
        if lower:find(p, 1, true) then return p end
    end
end

local function BiomeWordsIn(text)
    if type(text) ~= "string" then return nil end
    local lower = text:lower()
    local found
    for _, w in ipairs(BIOME_WORDS) do
        if lower:find(w, 1, true) then
            found = found or {}
            found[#found + 1] = w
        end
    end
    return found
end

---------------------------------------------------------------------------
-- A. Native API search
---------------------------------------------------------------------------

local function ScanGlobals()
    local hits, strings = {}, {}
    local function Add(path, value)
        if #hits >= 400 then return end
        local hit = { path = path, type = type(value) }
        if type(value) ~= "table" and type(value) ~= "function" then
            hit.value = Clean(value)
        end
        hits[#hits + 1] = hit
    end

    for key, value in pairs(_G) do
        if type(key) == "string" then
            local keyMatches = NameMatches(key)
            if keyMatches then Add(key, value) end

            if type(value) == "table" and (key:find("^C_") or key == "Enum") then
                for k2, v2 in pairs(value) do
                    if type(k2) == "string" then
                        -- a whole matching namespace: record every member
                        if keyMatches or NameMatches(k2) then
                            Add(key .. "." .. k2, v2)
                        end
                        if key == "Enum" and type(v2) == "table" then
                            for k3, v3 in pairs(v2) do
                                if type(k3) == "string" and NameMatches(k3) then
                                    Add("Enum." .. k2 .. "." .. k3, v3)
                                end
                            end
                        end
                    end
                end
            elseif type(value) == "string" and #strings < 200 then
                local lower = value:lower()
                if lower:find("biome", 1, true) or lower:find("terrain", 1, true) then
                    strings[#strings + 1] = { key = key, value = value }
                end
            end
        end
    end
    return { hits = hits, globalStrings = strings }
end

local function ScanAPIDocs()
    local out = { available = false }
    local load = (C_AddOns and C_AddOns.LoadAddOn) or _G.LoadAddOn
    if not _G.APIDocumentation and load then
        local ok, loaded, reason = pcall(load, "Blizzard_APIDocumentation")
        out.loadResult = { ok = ok, loaded = Clean(loaded), reason = Clean(reason) }
    end
    local doc = _G.APIDocumentation
    if type(doc) ~= "table" then return out end
    out.available = true
    out.lists = {}
    out.matches = {}
    for listName, list in pairs(doc) do
        if type(listName) == "string" and type(list) == "table" then
            local count = 0
            for _, entry in pairs(list) do
                count = count + 1
                if type(entry) == "table" then
                    local name = entry.Name or entry.LiteralName
                    local full = name
                    if type(entry.GetFullName) == "function" then
                        local ok, f = pcall(entry.GetFullName, entry)
                        if ok and type(f) == "string" then full = f end
                    end
                    if type(full) == "string" and NameMatches(full) and #out.matches < 200 then
                        out.matches[#out.matches + 1] = { list = listName, name = full, type = Clean(entry.Type) }
                    end
                end
            end
            out.lists[listName] = count
        end
    end
    return out
end

local function ScanSpellbook()
    local out = {}
    if not (GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName) then
        return { missing = true }
    end
    for tab = 1, GetNumSpellTabs() do
        local tabName, _, offset, numSpells = GetSpellTabInfo(tab)
        for i = (offset or 0) + 1, (offset or 0) + (numSpells or 0) do
            local name, rank = GetSpellBookItemName(i, BOOKTYPE_SPELL or "spell")
            if name and (NameMatches(name) or BiomeWordsIn(name)) then
                out[#out + 1] = { tab = tabName, name = name, rank = rank }
            end
        end
    end
    return out
end

local GETTER_PREFIXES = { "Get", "Is", "Has", "Can", "Find", "Query", "Unit" }

local function IsGetter(path)
    local last = path:match("([^%.]+)$") or path
    for _, p in ipairs(GETTER_PREFIXES) do
        if last:sub(1, #p) == p then return true end
    end
    return false
end

-- Call every function hit (getters only: never call setters blind).
local function CallHits(scan, mapID)
    local calls = {}
    for _, hit in ipairs(scan.hits) do
        if hit.type == "function" then
            if IsGetter(hit.path) then
                local fn = Resolve(hit.path)
                calls[hit.path] = {
                    noArgs = PackCall(fn),
                    player = PackCall(fn, "player"),
                    mapID = mapID and PackCall(fn, mapID) or nil,
                }
            else
                calls[hit.path] = { skipped = "not a getter" }
            end
        end
    end
    return calls
end

---------------------------------------------------------------------------
-- B. Location context
---------------------------------------------------------------------------

local AREA_API_CANDIDATES = {
    "GetAreaID", "GetCurrentAreaID", "GetPlayerAreaID", "GetCurrentMapAreaID",
    "C_Map.GetAreaInfo", "C_Map.GetMapInfoAtPosition", "C_Map.GetMapGroupID",
    "C_MapExplorationInfo.GetExploredAreaIDsAtPosition",
    "C_MapExplorationInfo.GetExploredMapTextures",
    "C_Minimap.GetZoneText", "UnitPosition", "C_Map.GetWorldPosFromMapPos",
}

local function Location()
    local loc = {}
    loc.zoneText = G1("GetZoneText")
    loc.realZoneText = G1("GetRealZoneText")
    loc.subZoneText = G1("GetSubZoneText")
    loc.minimapZoneText = G1("GetMinimapZoneText")
    loc.indoors = G1("IsIndoors")
    loc.outdoors = G1("IsOutdoors")
    loc.resting = G1("IsResting")
    loc.mounted = G1("IsMounted")
    loc.swimming = G1("IsSwimming")
    loc.flying = G1("IsFlying")
    loc.zonePVP = G("GetZonePVPInfo")
    loc.unitPosition = G("UnitPosition", "player") -- y, x, z, instanceID

    local inst = G("GetInstanceInfo")
    loc.instanceRaw = inst
    if inst.n then
        loc.instance = {
            name = inst[1], instanceType = inst[2], difficultyID = inst[3],
            difficultyName = inst[4], maxPlayers = inst[5], instanceID = inst[8],
        }
    end

    if C_Map and C_Map.GetBestMapForUnit then
        local mapID = C_Map.GetBestMapForUnit("player")
        loc.mapID = mapID
        loc.mapChain = {}
        local id, guard = mapID, 0
        while id and id ~= 0 and guard < 10 do
            guard = guard + 1
            local info = C_Map.GetMapInfo and C_Map.GetMapInfo(id)
            if not info then break end
            loc.mapChain[#loc.mapChain + 1] = {
                mapID = id, name = info.name, mapType = info.mapType, parentMapID = info.parentMapID,
            }
            id = info.parentMapID
        end

        if mapID and C_Map.GetPlayerMapPosition then
            local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
            if ok and pos then
                local x, y
                if pos.GetXY then x, y = pos:GetXY() else x, y = pos.x, pos.y end
                loc.x, loc.y = x, y

                if C_MapExplorationInfo and C_MapExplorationInfo.GetExploredAreaIDsAtPosition then
                    local ok2, ids = pcall(C_MapExplorationInfo.GetExploredAreaIDsAtPosition, mapID, pos)
                    if ok2 and type(ids) == "table" then
                        loc.areaIDs = {}
                        for _, areaID in ipairs(ids) do
                            loc.areaIDs[#loc.areaIDs + 1] = {
                                id = areaID,
                                name = C_Map.GetAreaInfo and G1("C_Map.GetAreaInfo", areaID) or nil,
                            }
                        end
                    else
                        loc.areaIDsError = Clean(ids)
                    end
                end
                if C_Map.GetMapInfoAtPosition and x then
                    loc.mapInfoAtPosition = G("C_Map.GetMapInfoAtPosition", mapID, x, y)
                end
            end
        end
    end

    loc.areaAPIs = {}
    for _, path in ipairs(AREA_API_CANDIDATES) do
        loc.areaAPIs[path] = type(Resolve(path))
    end
    for _, name in ipairs({ "GetAreaID", "GetCurrentAreaID", "GetPlayerAreaID" }) do
        if type(_G[name]) == "function" then
            loc["call_" .. name] = PackCall(_G[name])
        end
    end
    return loc
end

---------------------------------------------------------------------------
-- C. Item tooltips (and E. item stats)
---------------------------------------------------------------------------

local tip = CreateFrame("GameTooltip", "LotLProbeTooltip", UIParent, "GameTooltipTemplate")

local function ReadHiddenTooltip(method, ...)
    tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    tip:ClearLines()
    local fn = tip[method]
    if not fn then return { error = "no method " .. method } end
    local ok, err = pcall(fn, tip, ...)
    if not ok then
        tip:Hide()
        return { error = tostring(err) }
    end
    local lines = {}
    for i = 1, tip:NumLines() do
        local left = _G["LotLProbeTooltipTextLeft" .. i]
        local right = _G["LotLProbeTooltipTextRight" .. i]
        local line = {}
        if left then
            line.l = left:GetText()
            line.lc = ColorString(left:GetTextColor())
        end
        if right and right:IsShown() and right:GetText() then
            line.r = right:GetText()
            line.rc = ColorString(right:GetTextColor())
        end
        lines[i] = line
    end
    tip:Hide()
    return lines
end

local function ReadTooltipInfo(fnName, ...)
    if not (C_TooltipInfo and C_TooltipInfo[fnName]) then return nil end
    local ok, data = pcall(C_TooltipInfo[fnName], ...)
    if not ok or type(data) ~= "table" then
        return { error = tostring(data) }
    end
    local surface = TooltipUtil and TooltipUtil.SurfaceArgs
    if surface then pcall(surface, data) end
    local out = { type = Clean(data.type), id = Clean(data.id), lines = {} }
    for i, line in ipairs(data.lines or {}) do
        if surface and line.args then pcall(surface, line) end
        out.lines[i] = {
            l = line.leftText, lc = ColorOf(line.leftColor),
            r = line.rightText, rc = ColorOf(line.rightColor),
            t = Clean(line.type),
        }
    end
    return out
end

local function LinesWithBiomeWords(lines)
    local found = {}
    if type(lines) ~= "table" then return found end
    for i, line in ipairs(lines) do
        if BiomeWordsIn(line.l) or BiomeWordsIn(line.r) then
            found[#found + 1] = i
        end
    end
    return found
end

local function ItemIDFromLink(link)
    return link and tonumber(link:match("item:(%d+)"))
end

local function NameFromLink(link)
    return link and link:match("%[(.-)%]")
end

local GetBagNumSlots = (C_Container and C_Container.GetContainerNumSlots) or _G.GetContainerNumSlots
local GetBagItemLink = (C_Container and C_Container.GetContainerItemLink) or _G.GetContainerItemLink
local GetStats = _G.GetItemStats or (C_Item and C_Item.GetItemStats)

-- Build a record for one item. `full` adds the slower comparison reads.
local function ItemRecord(link, hiddenLines, full, readInfo, hyperlinkMethod)
    local id = ItemIDFromLink(link)
    local name = NameFromLink(link)
    local biomeLines = LinesWithBiomeWords(hiddenLines)
    local seed = (id and SEED_IDS[id]) or (name and SEED_NAMES[name]) or false
    local rec = {
        itemID = id, name = name, link = link, seed = seed,
        biomeLineIndexes = biomeLines,
    }
    if seed or #biomeLines > 0 then
        rec.interesting = true
        rec.tooltip = hiddenLines
        if full then
            rec.tooltipInfo = readInfo and readInfo() or nil
            rec.hyperlinkTooltip = ReadHiddenTooltip(hyperlinkMethod or "SetHyperlink", link)
            if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
                rec.hyperlinkTooltipInfo = ReadTooltipInfo("GetHyperlink", link)
            end
            if GetStats then
                rec.stats = Clean(GetStats(link))
            end
        end
    end
    return rec
end

local function ScanItems(full, equippedOnly)
    local out = { equipped = {}, bags = {}, interesting = 0, scannedBagItems = 0 }
    for slot = 1, 19 do
        local link = GetInventoryItemLink("player", slot)
        if link then
            local lines = ReadHiddenTooltip("SetInventoryItem", "player", slot)
            local rec = ItemRecord(link, lines, full, function()
                return ReadTooltipInfo("GetInventoryItem", "player", slot)
            end)
            rec.slot = slot
            if not rec.interesting then
                rec.link = nil -- keep it short: id and name are enough
            else
                out.interesting = out.interesting + 1
            end
            out.equipped[#out.equipped + 1] = rec
        end
    end
    if equippedOnly or not (GetBagNumSlots and GetBagItemLink) then return out end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local slots = GetBagNumSlots(bag) or 0
        for slot = 1, slots do
            local link = GetBagItemLink(bag, slot)
            if link then
                out.scannedBagItems = out.scannedBagItems + 1
                local lines = ReadHiddenTooltip("SetBagItem", bag, slot)
                local rec = ItemRecord(link, lines, full, function()
                    return ReadTooltipInfo("GetBagItem", bag, slot)
                end)
                if rec.interesting then
                    rec.bag, rec.slot = bag, slot
                    out.bags[#out.bags + 1] = rec
                    out.interesting = out.interesting + 1
                end
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- D. Auras
---------------------------------------------------------------------------

local function ScanAuras()
    local out = { helpful = {}, harmful = {} }
    local useC = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    out.api = useC and "C_UnitAuras" or (UnitAura and "UnitAura") or "none"
    for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
        local list = (filter == "HELPFUL") and out.helpful or out.harmful
        for i = 1, 80 do
            if useC then
                local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, filter)
                if not ok or not a then break end
                list[#list + 1] = {
                    name = a.name, spellId = a.spellId, icon = Clean(a.icon),
                    count = a.applications, duration = a.duration,
                    expires = a.expirationTime, source = a.sourceUnit,
                }
            elseif UnitAura then
                local name, icon, count, _, duration, expires, source, _, _, spellId = UnitAura("player", i, filter)
                if not name then break end
                list[#list + 1] = {
                    name = name, spellId = spellId, icon = Clean(icon), count = count,
                    duration = duration, expires = expires, source = source,
                }
            else
                break
            end
        end
    end
    return out
end

local function AuraNameSet()
    local set = {}
    local auras = ScanAuras()
    for _, a in ipairs(auras.helpful) do set[(a.name or "?") .. "#" .. tostring(a.spellId)] = true end
    for _, a in ipairs(auras.harmful) do set["-" .. (a.name or "?") .. "#" .. tostring(a.spellId)] = true end
    return set
end

---------------------------------------------------------------------------
-- E. Player stats (does an active biome item change them?)
---------------------------------------------------------------------------

local function ScanStats()
    local s = {}
    s.attackPower = G("UnitAttackPower", "player")
    s.rangedAttackPower = G("UnitRangedAttackPower", "player")
    s.spellDamage = {}
    for school = 2, 7 do
        s.spellDamage[school] = G1("GetSpellBonusDamage", school)
    end
    s.healing = G1("GetSpellBonusHealing")
    s.manaRegen = G("GetManaRegen")
    s.stats = {}
    for i = 1, 5 do s.stats[i] = G("UnitStat", "player", i) end
    s.resistances = {}
    for i = 0, 6 do s.resistances[i] = G("UnitResistance", "player", i) end
    s.speed = G("GetUnitSpeed", "player")
    s.crit = G1("GetCritChance")
    s.spellCrit = G1("GetSpellCritChance", 2)
    s.hit = G1("GetHitModifier")
    s.spellHit = G1("GetSpellHitModifier")
    return s
end

---------------------------------------------------------------------------
-- A full run
---------------------------------------------------------------------------

local sessionScan, sessionDocs, sessionSpellbook

local function DefaultLabel()
    local sub = G1("GetSubZoneText")
    local zone = G1("GetRealZoneText") or "?"
    if sub and sub ~= "" then return zone .. " / " .. sub end
    return zone
end

local function PrintSummary(index, run)
    local loc = run.location
    local chain = {}
    for _, m in ipairs(loc.mapChain or {}) do chain[#chain + 1] = m.name end
    Print(string.format("Run #%d '%s' saved.", index, run.label))
    Print(string.format("  Map %s (%s) | subzone: %s | instance %s (%s) | indoors: %s",
        tostring(loc.mapID), table.concat(chain, " > "),
        tostring(loc.subZoneText ~= "" and loc.subZoneText or "-"),
        tostring(loc.instance and loc.instance.instanceID),
        tostring(loc.instance and loc.instance.instanceType),
        tostring(loc.indoors)))
    if loc.areaIDs then
        local names = {}
        for _, a in ipairs(loc.areaIDs) do names[#names + 1] = a.id .. "=" .. tostring(a.name) end
        Print("  Area IDs: " .. (#names > 0 and table.concat(names, ", ") or "none"))
    end

    local called = 0
    for _, c in pairs(run.apiCalls) do if not c.skipped then called = called + 1 end end
    Print(string.format("  API name hits: %d (%d getters called) | API docs: %s, %d matches | global strings: %d | spellbook: %d",
        #sessionScan.hits, called,
        sessionDocs.available and "yes" or "no", sessionDocs.matches and #sessionDocs.matches or 0,
        #sessionScan.globalStrings, type(sessionSpellbook) == "table" and #sessionSpellbook or 0))
    for i = 1, math.min(5, #sessionScan.hits) do
        Print("    " .. sessionScan.hits[i].path .. " (" .. sessionScan.hits[i].type .. ")")
    end

    Print(string.format("  Items: %d biome-related (%d equipped scanned, %d bag items scanned)",
        run.items.interesting, #run.items.equipped, run.items.scannedBagItems))
    local shown = 0
    local function ShowItem(rec)
        for _, idx in ipairs(rec.biomeLineIndexes) do
            if shown >= 8 then return end
            local line = rec.tooltip[idx]
            local r, g, b = (line.lc or "1 1 1"):match("([%d%.]+) ([%d%.]+) ([%d%.]+)")
            local function byte(v) return math.floor((tonumber(v) or 1) * 255 + 0.5) end
            local hex = string.format("%02x%02x%02x", byte(r), byte(g), byte(b))
            Print(string.format("    %s: |cff%s%s|r [%s]", tostring(rec.name), hex, tostring(line.l), tostring(line.lc)))
            shown = shown + 1
        end
    end
    for _, rec in ipairs(run.items.equipped) do if rec.interesting then ShowItem(rec) end end
    for _, rec in ipairs(run.items.bags) do ShowItem(rec) end

    local ap = run.stats.attackPower
    Print(string.format("  Auras: %d helpful, %d harmful (%s) | AP %s+%s | spell dmg %s",
        #run.auras.helpful, #run.auras.harmful, run.auras.api,
        tostring(ap[1]), tostring(ap[2]), tostring(run.stats.spellDamage[2])))
    Print("  Type /reload to write the file.")
end

local function Run(label)
    sessionScan = sessionScan or ScanGlobals()
    sessionDocs = sessionDocs or ScanAPIDocs()
    sessionSpellbook = ScanSpellbook()
    db.scan = {
        time = date("%Y-%m-%d %H:%M:%S"),
        globals = sessionScan, apiDocs = sessionDocs, spellbook = sessionSpellbook,
    }

    local run = {
        label = label,
        time = date("%Y-%m-%d %H:%M:%S"),
        probeVersion = VERSION,
        build = G("GetBuildInfo"),
        locale = GetLocale(),
        character = {
            name = UnitName("player"), realm = G1("GetRealmName"),
            class = select(2, UnitClass("player")), level = UnitLevel("player"),
        },
    }
    run.location = Location()
    run.apiCalls = CallHits(sessionScan, run.location.mapID)
    run.items = ScanItems(true, false)
    run.auras = ScanAuras()
    run.stats = ScanStats()

    table.insert(db.runs, run)
    while #db.runs > MAX_RUNS do table.remove(db.runs, 1) end
    PrintSummary(#db.runs, run)
end

---------------------------------------------------------------------------
-- Watch mode: walk across a border and see what changes, and when.
---------------------------------------------------------------------------

local watchFrame = CreateFrame("Frame")
local watching = false
local lastAuras
local snapshotPending = false

local function Light()
    return {
        t = GetTime(),
        mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil,
        zone = G1("GetRealZoneText"),
        sub = G1("GetSubZoneText"),
        indoors = G1("IsIndoors"),
    }
end

local function TakeSnapshot(reason)
    snapshotPending = false
    if not watching then return end
    local snap = Light()
    snap.reason = reason
    local items = ScanItems(false, true)
    snap.items = {}
    for _, rec in ipairs(items.equipped) do
        if rec.interesting then
            local lines = {}
            for _, idx in ipairs(rec.biomeLineIndexes) do lines[#lines + 1] = rec.tooltip[idx] end
            snap.items[#snap.items + 1] = { itemID = rec.itemID, name = rec.name, biomeLines = lines }
        end
    end
    local ap = G("UnitAttackPower", "player")
    snap.ap = { ap[1], ap[2], ap[3] }
    snap.spellDamage = G1("GetSpellBonusDamage", 2)
    snap.healing = G1("GetSpellBonusHealing")
    snap.manaRegen = G("GetManaRegen")
    snap.speed = G("GetUnitSpeed", "player") -- current, run, flight, swim
    snap.mounted = G1("IsMounted")
    local w = db.watch
    if #w.snapshots < MAX_SNAPSHOTS then
        w.snapshots[#w.snapshots + 1] = snap
    end
end

local function ScheduleSnapshot(reason)
    if snapshotPending then return end
    snapshotPending = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, function() TakeSnapshot(reason) end)
    else
        TakeSnapshot(reason)
    end
end

local function IsWatchedEvent(event)
    return NameMatches(event)
        or event:find("ZONE", 1, true)
        or event:find("AREA", 1, true)
        or event:find("MAP", 1, true)
        or event:find("BIOME", 1, true)
        or event == "PLAYER_EQUIPMENT_CHANGED"
        or event == "UNIT_INVENTORY_CHANGED"
        or event == "PLAYER_ENTERING_WORLD"
end

watchFrame:SetScript("OnEvent", function(_, event, ...)
    local w = db.watch
    w.counts[event] = (w.counts[event] or 0) + 1

    if event == "UNIT_AURA" then
        if ... ~= "player" then return end
        local now = AuraNameSet()
        local added, removed = {}, {}
        for k in pairs(now) do if not lastAuras[k] then added[#added + 1] = k end end
        for k in pairs(lastAuras) do if not now[k] then removed[#removed + 1] = k end end
        lastAuras = now
        if (#added > 0 or #removed > 0) and #w.log < MAX_WATCH_LOG then
            local entry = Light()
            entry.event = "UNIT_AURA"
            entry.added, entry.removed = added, removed
            w.log[#w.log + 1] = entry
            ScheduleSnapshot("aura")
        end
        return
    end

    if IsWatchedEvent(event) and #w.log < MAX_WATCH_LOG then
        local entry = Light()
        entry.event = event
        entry.args = PackCall(function(...) return ... end, ...)
        w.log[#w.log + 1] = entry
        if event:find("ZONE_CHANGED", 1, true) or event == "PLAYER_EQUIPMENT_CHANGED" then
            ScheduleSnapshot(event)
        end
    end
end)

local function ToggleWatch()
    if watching then
        watching = false
        watchFrame:UnregisterAllEvents()
        local distinct = 0
        for _ in pairs(db.watch.counts) do distinct = distinct + 1 end
        Print(string.format("Watch stopped: %d log entries, %d snapshots, %d distinct events. Type /reload to write the file.",
            #db.watch.log, #db.watch.snapshots, distinct))
        return
    end
    db.watch = { started = date("%Y-%m-%d %H:%M:%S"), log = {}, snapshots = {}, counts = {} }
    lastAuras = AuraNameSet()
    watching = true
    if watchFrame.RegisterAllEvents then
        watchFrame:RegisterAllEvents()
    else
        for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
            "PLAYER_ENTERING_WORLD", "UNIT_AURA", "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED" }) do
            pcall(watchFrame.RegisterEvent, watchFrame, e)
        end
    end
    TakeSnapshot("start")
    Print("Watch started. Walk across a zone border, then /lotlprobe watch again to stop.")
end

---------------------------------------------------------------------------
-- Init and slash command
---------------------------------------------------------------------------

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:SetScript("OnEvent", function(self, _, name)
    if name ~= "LotLProbe" then return end
    LotLProbeDB = LotLProbeDB or {}
    LotLProbeDB.runs = LotLProbeDB.runs or {}
    db = LotLProbeDB
    self:UnregisterEvent("ADDON_LOADED")
end)

SLASH_LOTLPROBE1 = "/lotlprobe"
SlashCmdList["LOTLPROBE"] = function(msg)
    msg = strtrim(msg or "")
    local cmd = msg:lower()
    if cmd == "watch" then
        ToggleWatch()
    elseif cmd == "clear" then
        LotLProbeDB = { runs = {} }
        db = LotLProbeDB
        watching = false
        watchFrame:UnregisterAllEvents()
        Print("All probe data cleared.")
    elseif cmd == "help" then
        Print("/lotlprobe [label] - run all checks | /lotlprobe watch - toggle border watch | /lotlprobe clear")
    else
        local ok, err = pcall(Run, msg ~= "" and msg or DefaultLabel())
        if not ok then
            Print("|cffff4040Probe error:|r " .. tostring(err))
            db.errors = db.errors or {}
            table.insert(db.errors, { time = date("%Y-%m-%d %H:%M:%S"), error = tostring(err) })
        end
    end
end

-- Lay of the Land: the player's collection of proofs, for CONFIRMED.md.
--
-- Confirm.lua reports what it sees; this file stores it and makes the text of
-- /lotl confirmed. Nothing here changes what the addon shows.
--
--   LayOfTheLandDB.proven   a buff was there: proves the biome
--   LayOfTheLandDB.missing  a buff should have been there and was not: weak
--                           evidence that the place does not have the biome
--
-- An addon cannot send anything. Players share the text themselves.
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

-- Items that may show their buff only while mounted.
local NEEDS_MOUNT = { [274648] = true } -- The Desert Rose
local MISSING_AFTER = 30 -- seconds in one place with the item on throughout

-- Google form, no sign-in. GitHub issues work too (CONFIRMED.md).
local SEND_TO = "https://forms.gle/oqbSQ9qX6Gp8mDzE9"

ns.Proofs = {}

local function OutdoorName(ctx)
    return tostring(ctx.zone) .. "/" .. (ctx.subzone or "")
end

-- First entry wins: returns true if this one is new.
local function Store(list, place, biome, entry)
    if list[place] and list[place][biome] then return false end
    list[place] = list[place] or {}
    list[place][biome] = entry
    return true
end

local function Entry(ctx, listed, spell, name)
    return {
        spell = spell, buff = name, sub = ctx.subzone or "", map = ctx.mapID,
        date = date("%Y-%m-%d"), listed = listed,
    }
end

-- The buff is here. Places the table lists go by its English name, others by
-- "Zone/Subzone".
function ns.Proofs.Prove(ctx, listed, biome, buff)
    local row = listed and ns.Detect.Lookup(ctx)
    Store(LotL.db.proven, row and row.name or OutdoorName(ctx), biome,
        Entry(ctx, listed, buff.spellID, buff.name))
    -- The buff came after all: drop what we said about this very spot.
    local here = ns.Detect.Lookup(ctx)
    for _, place in ipairs({ OutdoorName(ctx), here and here.name or nil }) do
        local missing = LotL.db.missing[place]
        if missing and missing[biome] and missing[biome].sub == (ctx.subzone or "") then
            missing[biome] = nil
            if not next(missing) then LotL.db.missing[place] = nil end
        end
    end
end

local watch = {} -- itemID -> { key, since }

-- buffs: list from Confirm.lua, or nil while the game hides them.
-- Returns seconds until it is worth looking again, or nil.
function ns.Proofs.WatchMissing(ctx, key, mayStore, known, buffs)
    local again
    local now, still = GetTime(), {}
    local readable = buffs and mayStore and not (UnitOnTaxi and UnitOnTaxi("player"))
        and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player"))
    local on = {}
    for _, buff in ipairs(buffs or {}) do on[buff.spellID] = true end
    for _, item in ipairs(readable and LotL:GetBiomeItems() or {}) do
        local spells = ns.ItemBuffs[item.itemID]
        local shown = false
        for _, spell in ipairs(spells or {}) do shown = shown or on[spell] end
        local ready = spells and not shown
            and (not NEEDS_MOUNT[item.itemID] or (IsMounted and IsMounted()))
        if ready then
            local w = watch[item.itemID]
            if not w or w.key ~= key then w = { key = key, since = now } end
            still[item.itemID] = w
            local left = MISSING_AFTER - (now - w.since)
            if left > 0 then
                again = math.min(again or left, left)
            else
                -- As expected: once per zone will do. Unexpected: every spot.
                local biome = ns.BiomeBuffs[spells[1]].biomes[1]
                local listed = known[biome] or false
                local row = not listed and ns.Detect.Lookup(ctx)
                Store(LotL.db.missing, row and row.name or OutdoorName(ctx), biome,
                    Entry(ctx, listed, spells[1], item.name))
            end
        end
    end
    watch = still
    return again
end

---------------------------------------------------------------------------
-- Sharing
---------------------------------------------------------------------------

-- 32-bit checksum of the lines, the same as in tools/check_report.py. It shows
-- that a pasted report was cut off or edited by hand; it is not a signature.
function ns.Checksum(lines)
    local h = 5381
    for _, line in ipairs(lines) do
        line = strtrim(line) .. "\n"
        for i = 1, #line do h = (h * 33 + line:byte(i)) % 4294967296 end
    end
    return ("%04X%04X"):format(math.floor(h / 65536), h % 65536)
end

local function Each(fn)
    for _, name in ipairs({ "proven", "missing" }) do
        for place, biomes in pairs(LotL.db[name]) do
            for biome, entry in pairs(biomes) do fn(entry, name, place, biome) end
        end
    end
end

-- place;biome;buff#spell;subzone;map;date;status. Not "|": the game reads "|n"
-- as a line break and "|c" as a color, also in the copy window. Status:
--   listed   proven, the addon's list has it      new      proven, it does not
--   missing  no buff, though the list has it      absent   no buff, as expected
function LotL:GetProofLines()
    local out = {}
    Each(function(p, kind, place, biome)
        local status
        if kind == "proven" then
            status = p.listed and "listed" or "new"
        else
            status = p.listed and "missing" or "absent"
        end
        out[#out + 1] = table.concat({
            place, biome, tostring(p.buff) .. "#" .. tostring(p.spell),
            "at=" .. tostring(p.sub), "map=" .. tostring(p.map),
            tostring(p.date), status,
        }, ";")
    end)
    table.sort(out)
    return out
end

-- Proofs the player has not had in the copy window yet. Places without the
-- buff where none was expected are not worth a reminder.
local function Unshared()
    local n = 0
    Each(function(p, kind)
        if not p.shared and (kind == "proven" or p.listed) then n = n + 1 end
    end)
    return n
end

function LotL:ShowProofs()
    local lines = self:GetProofLines()
    if #lines == 0 then
        self:Print(L["CONFIRMED_NONE"])
        return
    end
    local count = #lines
    table.insert(lines, 1, "LOTLOK1;v=" .. tostring(self.version) .. ";loc=" .. GetLocale())
    lines[#lines + 1] = "CHECK;" .. ns.Checksum(lines)
    Each(function(p) p.shared = true end)
    self.db.remindedAt = 0
    self:ShowCopyText(L["CONFIRMED_TITLE_FMT"]:format(count), table.concat(lines, "\n"), SEND_TO)
end

-- At login, not on /reload, and only when there is more than last time.
local function Remind()
    if not LotL.db.shareReminder then return end
    local n = Unshared()
    if n <= (LotL.db.remindedAt or 0) then return end
    LotL.db.remindedAt = n
    LotL:Print(L["SHARE_REMINDER_FMT"]:format(n))
end

LotL:RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin)
    if isInitialLogin == true then C_Timer.After(8, Remind) end
end)

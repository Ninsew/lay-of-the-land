-- Lay of the Land: addon table, events, SavedVariables, slash commands.
local ADDON_NAME, ns = ...
local L = ns.L

local LotL = {}
ns.LotL = LotL
_G.LayOfTheLand = LotL

local GetMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
LotL.version = (GetMetadata and GetMetadata(ADDON_NAME, "Version")) or "dev"

---------------------------------------------------------------------------
-- Output
---------------------------------------------------------------------------

function LotL:Print(...)
    DEFAULT_CHAT_FRAME:AddMessage(strjoin(" ", L["CHAT_PREFIX"], tostringall(...)))
end

function LotL:Debug(...)
    if self.db and self.db.debug then
        self:Print("|cff999999[debug]|r", ...)
    end
end

---------------------------------------------------------------------------
-- Internal callbacks, so UI modules stay decoupled from detection.
-- LotL.callbacks:Register("BIOME_CHANGED", owner, function(new, old) end)
---------------------------------------------------------------------------

local registry = {}
LotL.callbacks = {}

function LotL.callbacks:Register(event, owner, fn)
    registry[event] = registry[event] or {}
    registry[event][owner] = fn
end

function LotL.callbacks:Unregister(event, owner)
    if registry[event] then
        registry[event][owner] = nil
    end
end

function LotL.callbacks:Fire(event, ...)
    local handlers = registry[event]
    if not handlers then return end
    for _, fn in pairs(handlers) do
        local ok, err = pcall(fn, ...)
        if not ok then
            geterrorhandler()(err)
        end
    end
end

---------------------------------------------------------------------------
-- Game events. Modules call LotL:RegisterEvent(event, fn); several modules
-- may listen to the same event.
---------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local eventHandlers = {}

function LotL:RegisterEvent(event, fn)
    if not eventHandlers[event] then
        eventHandlers[event] = {}
        eventFrame:RegisterEvent(event)
    end
    table.insert(eventHandlers[event], fn)
end

function LotL:RegisterUnitEvent(event, unit, fn)
    if not eventHandlers[event] then
        eventHandlers[event] = {}
        if eventFrame.RegisterUnitEvent then
            eventFrame:RegisterUnitEvent(event, unit)
        else
            eventFrame:RegisterEvent(event)
        end
    end
    table.insert(eventHandlers[event], fn)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local handlers = eventHandlers[event]
    if not handlers then return end
    for i = 1, #handlers do
        handlers[i](event, ...)
    end
end)

---------------------------------------------------------------------------
-- SavedVariables
---------------------------------------------------------------------------

local DB_DEFAULTS = {
    pill = {
        shown = true,
        locked = false,
        scale = 1,
        background = true,
        grow = "CENTER",   -- CENTER, RIGHT or LEFT (D-016)
        point = nil, -- { point, relativePoint, x, y } once moved
    },
    showNames = true,
    showGearDots = true,
    showChecks = true,
    zoneTooltip = true,
    zoneTooltipGear = true,
    toasts = true,
    toastsInCombat = false,
    toastSound = false,
    toastGear = true,
    toastSwaps = true,
    toastHold = 2.5,   -- seconds
    tooltipLine = true,
    swapHints = true,
    mapBiomes = true,
    debug = false,
    learned = {},      -- place -> { biome = spellID }, proven by a buff (Confirm.lua)
    proven = {},       -- place -> { biome = proof }, for the project's list (Proofs.lua)
    missing = {},      -- same, where an expected buff did not come
    shareReminder = true,
    newPlaceMessage = true,
    learnedItems = {}, -- itemID -> biomes, found by tooltip scanning
}

local CHAR_DEFAULTS = {}

local function ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if target[key] == nil then
            if type(value) == "table" then
                target[key] = {}
                ApplyDefaults(target[key], value)
            else
                target[key] = value
            end
        elseif type(value) == "table" and type(target[key]) == "table" then
            ApplyDefaults(target[key], value)
        end
    end
end

LotL:RegisterEvent("ADDON_LOADED", function(_, name)
    if name ~= ADDON_NAME then return end
    LayOfTheLandDB = LayOfTheLandDB or {}
    LayOfTheLandCharDB = LayOfTheLandCharDB or {}
    ApplyDefaults(LayOfTheLandDB, DB_DEFAULTS)
    ApplyDefaults(LayOfTheLandCharDB, CHAR_DEFAULTS)
    -- 2: set bonuses are told apart from the item's own effects.
    -- 3: "in Strongholds and Cities" is understood.
    if LayOfTheLandDB.learnedVersion ~= 3 then
        LayOfTheLandDB.learnedItems = {}
        LayOfTheLandDB.learnedVersion = 3
    end
    LotL.db = LayOfTheLandDB
    LotL.charDB = LayOfTheLandCharDB
    LotL.callbacks:Fire("DB_READY")
end)

LotL:RegisterEvent("PLAYER_LOGIN", function()
    LotL.callbacks:Fire("READY")
end)

---------------------------------------------------------------------------
-- Location context: everything we know about where the player is.
-- Detection strategies key on these values; /lotl where prints them.
---------------------------------------------------------------------------

function LotL:GetLocationContext()
    local ctx = {}
    if C_Map and C_Map.GetBestMapForUnit then
        ctx.mapID = C_Map.GetBestMapForUnit("player")
        if ctx.mapID and C_Map.GetMapInfo then
            local info = C_Map.GetMapInfo(ctx.mapID)
            if info then
                ctx.mapName = info.name
                ctx.mapType = info.mapType
                ctx.parentMapID = info.parentMapID
            end
        end
    end
    -- Some names come with a stray space ("Talonbranch Glade ").
    local function Trim(name)
        return name and strtrim(name) or nil
    end
    ctx.zone = Trim(GetRealZoneText and GetRealZoneText() or (GetZoneText and GetZoneText()))
    ctx.subzone = Trim(GetSubZoneText and GetSubZoneText())
    if ctx.subzone == "" then ctx.subzone = nil end
    if GetInstanceInfo then
        local name, instanceType, _, _, _, _, _, instanceID = GetInstanceInfo()
        ctx.instanceName = Trim(name)
        ctx.instanceType = instanceType
        ctx.instanceID = instanceID
    end
    ctx.indoors = IsIndoors and IsIndoors() or nil
    return ctx
end

function LotL:PrintWhere()
    local ctx = self:GetLocationContext()
    self:Print(L["WHERE_FMT"]:format(
        tostring(ctx.mapID or L["NONE"]), tostring(ctx.mapName or "?"),
        tostring(ctx.zone or "?"), tostring(ctx.subzone or L["NONE"]),
        tostring(ctx.instanceID or L["NONE"]), tostring(ctx.instanceType or "?")))
    if self.GetCurrentBiomes then
        local result = self:GetCurrentBiomes()
        local names = {}
        for i, id in ipairs(result.biomes) do names[i] = ns.ColoredBiomeName(id) end
        if #names == 0 then names[1] = "|cff999999" .. L["BIOME_UNKNOWN"] .. "|r" end
        self:Print(L["WHERE_BIOMES_FMT"]:format(
            table.concat(names, " · "), tostring(result.key or "-"),
            tostring(result.matchedBy), tostring(result.confidence)))
    end
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

local function PrintHelp()
    LotL:Print(L["HELP_HEADER"])
    for _, key in ipairs({ "HELP_OPEN", "HELP_LOCK", "HELP_RESET", "HELP_WHERE", "HELP_REPORT", "HELP_CONFIRMED", "HELP_TOAST", "HELP_FORGET", "HELP_DEBUG" }) do
        DEFAULT_CHAT_FRAME:AddMessage("  " .. L[key])
    end
end

local commands = {}

commands["lock"] = function()
    LotL.db.pill.locked = true
    LotL.callbacks:Fire("SETTINGS_CHANGED", "pill.locked")
    LotL:Print(L["LOCKED"])
end

commands["unlock"] = function()
    LotL.db.pill.locked = false
    LotL.callbacks:Fire("SETTINGS_CHANGED", "pill.locked")
    LotL:Print(L["UNLOCKED"])
end

commands["reset"] = function()
    LotL.db.pill.point = nil
    LotL.callbacks:Fire("SETTINGS_CHANGED", "pill.point")
    LotL:Print(L["POSITION_RESET"])
end

commands["where"] = function()
    LotL:PrintWhere()
end

commands["report"] = function()
    if LotL.GetReportString then
        local text = LotL:GetReportString()
        if LotL.ShowCopyText then
            LotL:ShowCopyText(L["REPORT_TITLE"], text, "https://github.com/Ninsew/lay-of-the-land/issues")
        else
            LotL:Print(text)
        end
    else
        LotL:PrintWhere()
    end
end

-- Developer: find the uiMapIDs and area IDs of places we only know by
-- English name. Run once on an English client; results go to SavedVariables.
commands["ids"] = function()
    if LotL.ScanIDs then LotL:ScanIDs() end
end

commands["debug"] = function()
    LotL.db.debug = not LotL.db.debug
    LotL:Print(LotL.db.debug and L["DEBUG_ON"] or L["DEBUG_OFF"])
end

-- Everything the player's buffs have proven so far, ready to paste.
commands["confirmed"] = function()
    LotL:ShowProofs()
end

-- Drop the places learned from buffs.
commands["forget"] = function()
    LotL:ForgetPlaces()
end

commands["toast"] = function(msg)
    local arg = (msg or ""):lower():match("^%s*%S+%s+(%S+)")
    if arg == "on" or arg == "off" then
        LotL.db.toasts = (arg == "on")
        LotL:Print(LotL.db.toasts and L["TOASTS_ON"] or L["TOASTS_OFF"])
    elseif LotL.ShowBiomeToast then
        LotL:ShowBiomeToast(nil, true)
    end
end

commands["help"] = PrintHelp

local function HandleSlash(msg)
    local cmd = strtrim(msg or ""):lower():match("^(%S*)")
    if cmd == "" then
        if LotL.OpenSettings then
            LotL:OpenSettings()
        else
            LotL:Print(L["SETTINGS_NOT_READY"])
            PrintHelp()
        end
        return
    end
    local fn = commands[cmd]
    if fn and LotL.db then
        fn(msg)
    else
        PrintHelp()
    end
end

SLASH_LAYOFTHELAND1 = "/lotl"
SLASH_LAYOFTHELAND2 = "/layoftheland"
SlashCmdList["LAYOFTHELAND"] = HandleSlash

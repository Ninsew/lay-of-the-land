-- Lay of the Land: biomes of the place under the cursor on the world map,
-- as one line under the map's own area name.
--
-- Works on Blizzard's map and on OpenMap's stitched map, through OpenMap's
-- public API (OpenMapAPI.CursorPosition and MapAt). Only our own frame is
-- drawn on; nothing on the map frame is changed or hooked.
--
-- Public:
--   LotL:GetMapHoverBiomes() -> biomes list or nil
local _, ns = ...
local LotL = ns.LotL

local INTERVAL = 0.05

local line          -- our frame; its text sits under the area name
local label         -- the map's area label frame (Name, Description)

local function FindLabel()
    if label then return label end
    for provider in pairs(WorldMapFrame.dataProviders or {}) do
        if type(provider) == "table" and provider.Label and provider.Label.SetLabel then
            label = provider.Label
            return label
        end
    end
end

local function AreaNameAt(mapID, x, y)
    local find = MapUtil and MapUtil.FindBestAreaNameAtMouse
    if not find or not x or not y or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
    local ok, name = pcall(find, mapID, x, y)
    return ok and name or nil
end

-- uiMapID under the cursor, and the named area there when the map is zoomed
-- in on that zone. nil when the cursor is not on the map.
local function PlaceUnderCursor()
    local map = WorldMapFrame
    local container = map.ScrollContainer
    if not container or not container:IsMouseOver() then return nil end
    local shown = map:GetMapID()
    if not shown or not map.GetNormalizedCursorPosition then return nil end
    local x, y = map:GetNormalizedCursorPosition()

    local api = _G.OpenMapAPI
    if type(api) == "table" and api.IsStitched and api.IsStitched() then
        -- A dungeon's map can cover the world: then there is no area name.
        local l = FindLabel()
        if l and l.Name and (l.Name:GetText() or "") == "" then return nil end
        local u, v = api.CursorPosition()
        local id = u and api.MapAt(u, v)
        if not id then return nil end
        return id, id == shown and AreaNameAt(id, x, y) or nil
    end

    if not x or not y or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
    local info = C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(shown, x, y)
    local id = info and info.mapID or shown
    return id, id == shown and AreaNameAt(id, x, y) or nil
end

function LotL:GetMapHoverBiomes()
    local id, area = PlaceUnderCursor()
    if not id then return nil end
    local row = ns.Detect.LookupMap(id, area)
    return row and ns.Detect.SortedBiomes(row.biomes) or nil
end

local function Anchor()
    line.text:ClearAllPoints()
    local l = FindLabel()
    local above = l and (l.Description or l.Name)
    if above then
        line.text:SetPoint("TOP", above, "BOTTOM", 0, -4)
    else
        line.text:SetPoint("TOP", WorldMapFrame.ScrollContainer, "TOP", 0, -60)
    end
end

local shownKey
local function Update()
    local biomes = LotL.db.mapBiomes and LotL:GetMapHoverBiomes() or nil
    local key = biomes and table.concat(biomes, ",") or ""
    if key == shownKey then return end
    shownKey = key
    if key == "" then
        line.text:Hide()
        return
    end
    local names = {}
    for i, id in ipairs(biomes) do names[i] = ns.ColoredBiomeName(id) end
    Anchor()
    line.text:SetText(table.concat(names, "|cffdddddd · |r"))
    line.text:Show()
end

local function Create()
    if line or not (WorldMapFrame and WorldMapFrame.ScrollContainer) then return end
    line = CreateFrame("Frame", "LayOfTheLandMapLine", WorldMapFrame)
    line:SetAllPoints(WorldMapFrame.ScrollContainer)
    line:SetFrameStrata("HIGH")
    line:EnableMouse(false)
    line.text = line:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    line.text:SetShadowOffset(1, -1)
    line.text:Hide()
    local elapsed = 0
    -- Runs only while the map is open: the frame is a child of the map.
    line:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < INTERVAL then return end
        elapsed = 0
        -- Another map addon may change things under us: report once and stop,
        -- instead of an error every few frames.
        local ok, err = pcall(Update)
        if not ok then
            line:Hide()
            geterrorhandler()(err)
        end
    end)
end

LotL.callbacks:Register("READY", "Map", function()
    Create()
    if not line then
        LotL:RegisterEvent("ADDON_LOADED", function(_, name)
            if name == "Blizzard_WorldMap" then Create() end
        end)
    end
end)

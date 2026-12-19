-- Lay of the Land: biomes in the tooltip of the zone name above the minimap.
--   Biomes: Wasteland · Desert
--   The Desert Rose - should be active
-- The game's own tooltip stays; our lines are added under it.
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

-- The modern minimap, then the name older clients use.
local function FindButton()
    local cluster = _G.MinimapCluster
    return type(cluster) == "table" and cluster.ZoneTextButton or _G.MinimapZoneTextButton
end

local function OnEnter(self)
    local db = LotL.db
    if not db.zoneTooltip then return end
    if GameTooltip:IsOwned(self) then
        GameTooltip:AddLine(" ")
    else
        -- The game, or another addon, showed no tooltip here.
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(GetMinimapZoneText and GetMinimapZoneText() or L["ADDON_NAME"])
    end

    local names = {}
    for i, id in ipairs(LotL:GetCurrentBiomes().biomes) do names[i] = ns.ColoredBiomeName(id) end
    if #names == 0 then names[1] = "|cff999999" .. L["BIOME_UNKNOWN"] .. "|r" end
    GameTooltip:AddLine(L["ZONE_BIOMES_FMT"]:format(table.concat(names, " · ")), 1, 1, 1)
    if db.zoneTooltipGear then LotL:AddGearLines(GameTooltip) end
    GameTooltip:Show()
end

local function OnLeave(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

LotL.callbacks:Register("READY", "ZoneText", function()
    local button = FindButton()
    if not button or not button.HookScript then return end
    button:HookScript("OnEnter", OnEnter)
    button:HookScript("OnLeave", OnLeave)
end)

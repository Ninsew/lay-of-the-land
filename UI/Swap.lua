-- Lay of the Land: swap hints.
--
-- When a biome item in your bags is active here, and the biome item you wear
-- in that slot is not, a button next to the indicator offers to swap them.
-- Only biome items are ever replaced, only on a click, only out of combat.
--
-- Public:
--   LotL:GetSwapHints() -> list of { bag, slot, invSlot, itemID, link, name,
--                                     icon, biomes, replaces = { name, biomes } }
--   LotL:DoSwap(hint)
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

-- Equip location -> inventory slots. Weapons are left out on purpose:
-- swapping them changes weapon skill and two-hand/off-hand pairs.
local EQUIP_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 },
    INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_HOLDABLE = { 17 }, INVTYPE_RELIC = { 18 },
}

local Container = C_Container or {}
local GetNumSlots = Container.GetContainerNumSlots or GetContainerNumSlots
local GetItemLink = Container.GetContainerItemLink or GetContainerItemLink
local GetItemCooldown = Container.GetContainerItemCooldown or GetContainerItemCooldown
local PickupItem = Container.PickupContainerItem or PickupContainerItem
local GetInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

local NUM_BAGS = NUM_BAG_SLOTS or 4

local function ItemIDFromLink(link)
    return link and tonumber(link:match("item:(%d+)"))
end

local function NameFromLink(link)
    return link and link:match("%[(.-)%]")
end

local function EquipLoc(itemID)
    if not GetInfoInstant then return nil end
    local _, _, _, loc = GetInfoInstant(itemID)
    return loc
end

local function OnCooldown(bag, slot)
    if not GetItemCooldown then return false end
    local start, duration = GetItemCooldown(bag, slot)
    if not start or not duration or duration <= 1.5 then return false end
    return (start + duration - GetTime()) > 0
end

---------------------------------------------------------------------------
-- Finding hints
---------------------------------------------------------------------------

function LotL:GetSwapHints()
    local hints = {}
    if not self.db or not self.db.swapHints then return hints end
    local current = self:GetCurrentBiomes()
    if not current or current.confidence == "unknown" then return hints end
    if not GetNumSlots or not GetItemLink then return hints end

    -- What is worn, per slot.
    local worn, wornIDs = {}, {}
    for _, item in ipairs(self:GetBiomeItems()) do
        worn[item.slot] = item
    end
    for slot = 1, 19 do
        local id = GetInventoryItemID and GetInventoryItemID("player", slot)
        if id then wornIDs[id] = true end
    end

    local taken = {} -- one hint per inventory slot
    local getter = C_TooltipInfo and C_TooltipInfo.GetBagItem
    for bag = 0, NUM_BAGS do
        for slot = 1, (GetNumSlots(bag) or 0) do
            local link = GetItemLink(bag, slot)
            local itemID = ItemIDFromLink(link)
            local slots = itemID and not wornIDs[itemID] and EQUIP_SLOTS[EquipLoc(itemID) or ""]
            if slots then
                self:LearnItem(itemID, link, getter, bag, slot)
                local biomes = not self:IsSetBonusItem(itemID) and self:GetItemBiomes(itemID, link)
                if biomes and self:GetItemState(biomes) == "active" and not OnCooldown(bag, slot) then
                    for _, invSlot in ipairs(slots) do
                        local w = worn[invSlot]
                        if w and not w.set and not taken[invSlot] and self:GetItemState(w.biomes) == "inactive" then
                            taken[invSlot] = true
                            wornIDs[itemID] = true -- unique items: suggest once
                            hints[#hints + 1] = {
                                bag = bag, slot = slot, invSlot = invSlot,
                                itemID = itemID, link = link, name = NameFromLink(link),
                                icon = GetItemIcon and GetItemIcon(itemID),
                                biomes = biomes,
                                replaces = { name = w.name, biomes = w.biomes },
                            }
                            break
                        end
                    end
                end
            end
        end
    end
    return hints
end

---------------------------------------------------------------------------
-- Swapping
---------------------------------------------------------------------------

local function InCombat()
    return InCombatLockdown and InCombatLockdown()
end

function LotL:DoSwap(hint)
    if not hint then return end
    if InCombat() then
        self:Print(L["SWAP_IN_COMBAT"])
        return
    end
    -- The bags may have changed since the hint was made.
    if GetItemLink(hint.bag, hint.slot) ~= hint.link then
        self.callbacks:Fire("SWAP_REFRESH")
        return
    end
    if CursorHasItem and CursorHasItem() then ClearCursor() end
    PickupItem(hint.bag, hint.slot)
    EquipCursorItem(hint.invSlot)
    if CursorHasItem and CursorHasItem() then ClearCursor() end
    self:Print(L["SWAP_DONE_FMT"]:format(hint.link or hint.name))
end

---------------------------------------------------------------------------
-- Button next to the indicator
---------------------------------------------------------------------------

local AMBER = { 1, 0.72, 0.19 }
local button
local hints = {}

local function NeedsText(biomes)
    local names = {}
    for i, id in ipairs(biomes) do names[i] = ns.Biomes[id] and ns.Biomes[id].name or id end
    return table.concat(names, " / ")
end

local function ShowTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddLine(L["SWAP_TITLE"], AMBER[1], AMBER[2], AMBER[3])
    for i, hint in ipairs(hints) do
        if i > 1 then GameTooltip:AddLine(" ") end
        GameTooltip:AddLine(L["SWAP_EQUIP_FMT"]:format(hint.name), 0.25, 0.9, 0.25)
        GameTooltip:AddLine(L["SWAP_REPLACES_FMT"]:format(hint.replaces.name, NeedsText(hint.replaces.biomes)), 0.6, 0.6, 0.6)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(#hints > 1 and L["SWAP_CLICK_MANY"] or L["SWAP_CLICK"], 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
end

local Create

local function Refresh()
    if not button then Create() end
    if not button then return end
    hints = (not InCombat()) and LotL:GetSwapHints() or {}
    if #hints == 0 then
        button:Hide()
        return
    end
    button.icon:SetTexture(hints[1].icon)
    button.count:SetText(#hints > 1 and tostring(#hints) or "")
    button:Show()
    if GameTooltip:IsOwned(button) then ShowTooltip(button) end
end

-- Made on first use: the pill must exist first, and READY handlers run in
-- no fixed order.
function Create()
    local pill = _G.LayOfTheLandPill
    if not pill then return end
    button = CreateFrame("Button", "LayOfTheLandSwap", pill)
    button:SetSize(22, 22)
    button:SetPoint("RIGHT", pill, "LEFT", -4, 0)
    button:RegisterForClicks("LeftButtonUp")

    button.border = button:CreateTexture(nil, "BORDER")
    button.border:SetAllPoints()
    button.border:SetColorTexture(AMBER[1], AMBER[2], AMBER[3], 1)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.arrow = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.arrow:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 0)
    button.arrow:SetText("|cffffb830»|r")
    button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")

    button:SetScript("OnClick", function()
        -- Do every swap at once; each one goes to a different slot.
        for _, hint in ipairs(hints) do LotL:DoSwap(hint) end
    end)
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:Hide()
end

-- Bag updates come in bursts; check once they settle.
local pending = false
local function ScheduleRefresh()
    if pending then return end
    pending = true
    local function run()
        pending = false
        Refresh()
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.3, run) else run() end
end

LotL.callbacks:Register("READY", "Swap", function()
    LotL:RegisterEvent("BAG_UPDATE_DELAYED", ScheduleRefresh)
    LotL:RegisterEvent("BAG_UPDATE_COOLDOWN", ScheduleRefresh)
    LotL:RegisterEvent("PLAYER_REGEN_DISABLED", Refresh)
    LotL:RegisterEvent("PLAYER_REGEN_ENABLED", Refresh)
    Refresh()
end)
LotL.callbacks:Register("BIOME_CHANGED", "Swap", Refresh)
LotL.callbacks:Register("GEAR_CHANGED", "Swap", ScheduleRefresh)
LotL.callbacks:Register("SWAP_REFRESH", "Swap", Refresh)
LotL.callbacks:Register("SETTINGS_CHANGED", "Swap", Refresh)

-- Lay of the Land: one line at the bottom of every biome item's tooltip.
--   Lay of the Land: Active here (Desert)            green
--   Lay of the Land: Inactive here, needs Desert     grey
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

local IS_ENGLISH = (GetLocale() == "enUS" or GetLocale() == "enGB")

local function ItemIDFromLink(link)
    return link and tonumber(link:match("item:(%d+)"))
end

-- Biomes named in the tooltip's own text (enUS), or nil.
local function ParseTexts(texts)
    if not IS_ENGLISH then return nil end
    local merged, seen = {}, {}
    for _, text in ipairs(texts) do
        local found = ns.ParseBiomeLine(text)
        if found then
            for _, id in ipairs(found) do
                if not seen[id] then
                    seen[id] = true
                    merged[#merged + 1] = id
                end
            end
        end
    end
    return #merged > 0 and merged or nil
end

local function NeedsText(biomes)
    local names = {}
    for i, id in ipairs(biomes) do
        names[i] = ns.Biomes[id] and ns.Biomes[id].name or id
    end
    return table.concat(names, " / ")
end

local function AddLine(tooltip, itemID, link, texts)
    if not (LotL.db and LotL.db.tooltipLine) then return end
    local biomes = ParseTexts(texts) or LotL:GetItemBiomes(itemID, link)
    if not biomes then return end

    -- Remember what the tooltip told us, so the pill knows it too.
    if itemID and IS_ENGLISH and not LotL.db.learnedItems[itemID] then
        local parsed = ParseTexts(texts)
        if parsed then
            LotL.db.learnedItems[itemID] = { biomes = parsed, name = link and link:match("%[(.-)%]") }
        end
    end

    local state = LotL:GetItemState(biomes)
    local prefix = L["ADDON_NAME"] .. ": "
    if state == "active" then
        local here = {}
        local current = LotL:GetCurrentBiomes()
        for _, need in ipairs(biomes) do
            for _, h in ipairs(current.biomes) do
                if h == need then here[#here + 1] = need end
            end
        end
        tooltip:AddLine(prefix .. L["TOOLTIP_ACTIVE_FMT"]:format(NeedsText(here)), 0.25, 0.9, 0.25)
    elseif state == "inactive" then
        tooltip:AddLine(prefix .. L["TOOLTIP_INACTIVE_FMT"]:format(NeedsText(biomes)), 0.6, 0.6, 0.6)
    else
        tooltip:AddLine(prefix .. L["TOOLTIP_UNKNOWN_FMT"]:format(NeedsText(biomes)), 0.6, 0.6, 0.6)
    end
    tooltip:Show() -- resize to fit the new line
end

-- Modern clients: TooltipDataProcessor gives the tooltip's data directly.
local function OnItemData(tooltip, data)
    if not data or tooltip == _G.LotLProbeTooltip then return end
    local link
    if tooltip.GetItem then
        local ok, _, l = pcall(tooltip.GetItem, tooltip)
        if ok then link = l end
    end
    local itemID = (type(data.id) == "number" and data.id) or ItemIDFromLink(link)
    if not itemID then return end
    local texts = {}
    for i, line in ipairs(data.lines or {}) do texts[i] = line.leftText end
    AddLine(tooltip, itemID, link, texts)
end

-- Older clients: read the tooltip's own font strings.
local function OnTooltipSetItem(tooltip)
    local _, link = tooltip:GetItem()
    local itemID = ItemIDFromLink(link)
    if not itemID then return end
    local texts = {}
    local name = tooltip:GetName()
    if name then
        for i = 1, tooltip:NumLines() do
            local fs = _G[name .. "TextLeft" .. i]
            texts[i] = fs and fs:GetText()
        end
    end
    AddLine(tooltip, itemID, link, texts)
end

LotL.callbacks:Register("READY", "Tooltip", function()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemData)
    else
        for _, tip in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
            if tip and tip.HookScript then
                tip:HookScript("OnTooltipSetItem", OnTooltipSetItem)
            end
        end
    end
end)

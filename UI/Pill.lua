-- Lay of the Land: the pill under the minimap.
--   Forest · Haunted  [gear dots]
-- Shift+drag to move (unless locked). Right-click: settings.
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

local PAD_X, PAD_Y = 8, 5
local DOT_SIZE = 16
local SWATCH = 8
local GAP = 4

local pill
local chips = {}   -- { swatch, text, sep }
local dots = {}    -- { frame, icon, border, question }

local BORDER_ACTIVE = { 0.25, 0.9, 0.25 }
local BORDER_INACTIVE = { 0.45, 0.45, 0.45 }

---------------------------------------------------------------------------
-- Position
---------------------------------------------------------------------------

-- Which way the pill grows when it gets wider (DECISIONS.md D-016).
-- The edge it grows away from is the one it is anchored by.
local GROW_SIDE = { CENTER = "", RIGHT = "LEFT", LEFT = "RIGHT" }

local function Grow()
    local g = LotL.db.pill.grow
    return GROW_SIDE[g] and g or "CENTER"
end

local function ApplyPosition()
    pill:ClearAllPoints()
    local p = LotL.db.pill.point
    if p then
        pill:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    elseif Minimap then
        local side = GROW_SIDE[Grow()]
        pill:SetPoint("TOP" .. side, Minimap, "BOTTOM" .. side, 0, -8)
    else
        pill:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -40, -200)
    end
end

-- Saves where the pill is now, anchored by the edge that matches the grow
-- direction, so the point the game picks after a drag does not decide it.
-- GetLeft and SetPoint offsets are both in the pill's own scale.
local function SavePosition()
    local left, right = pill:GetLeft(), pill:GetRight()
    local top, bottom = pill:GetTop(), pill:GetBottom()
    if left and right and top and bottom then
        local y = (top + bottom) / 2
        local grow = Grow()
        if grow == "RIGHT" then
            LotL.db.pill.point = { "LEFT", "BOTTOMLEFT", left, y }
        elseif grow == "LEFT" then
            LotL.db.pill.point = { "RIGHT", "BOTTOMLEFT", right, y }
        else
            LotL.db.pill.point = { "CENTER", "BOTTOMLEFT", (left + right) / 2, y }
        end
        return
    end
    local point, _, relativePoint, x, y = pill:GetPoint(1)
    LotL.db.pill.point = { point, relativePoint, x, y }
end

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------

local function GetChip(i)
    local chip = chips[i]
    if chip then return chip end
    chip = {}
    chip.sep = pill:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    chip.sep:SetText("·")
    chip.swatch = pill:CreateTexture(nil, "ARTWORK")
    chip.swatch:SetSize(SWATCH, SWATCH)
    chip.text = pill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    chips[i] = chip
    return chip
end

local function GetDot(i)
    local dot = dots[i]
    if dot then return dot end
    dot = {}
    dot.border = pill:CreateTexture(nil, "BORDER")
    dot.border:SetSize(DOT_SIZE + 2, DOT_SIZE + 2)
    dot.icon = pill:CreateTexture(nil, "ARTWORK")
    dot.icon:SetSize(DOT_SIZE, DOT_SIZE)
    dot.icon:SetPoint("CENTER", dot.border, "CENTER")
    dot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    dot.question = pill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    dot.question:SetPoint("BOTTOMRIGHT", dot.icon, "BOTTOMRIGHT", 1, -1)
    dot.question:SetText("?")
    dot.check = pill:CreateTexture(nil, "OVERLAY")
    dot.check:SetSize(10, 10)
    dot.check:SetPoint("BOTTOMRIGHT", dot.border, "BOTTOMRIGHT", 3, -3)
    dot.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    dots[i] = dot
    return dot
end

local function HideFrom(list, first)
    for i = first, #list do
        for _, region in pairs(list[i]) do region:Hide() end
    end
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

local function Refresh()
    if not pill then return end
    local db = LotL.db
    if not db.pill.shown then
        pill:Hide()
        return
    end
    pill:Show()
    pill:SetScale(db.pill.scale or 1)
    if pill.SetBackdrop then
        local alpha = db.pill.background and 1 or 0
        pill:SetBackdropColor(0, 0, 0, 0.7 * alpha)
        pill:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.9 * alpha)
    end

    local result = LotL:GetCurrentBiomes()
    local x = PAD_X
    local height = 14

    local count = 0
    if #result.biomes == 0 then
        local chip = GetChip(1)
        chip.sep:Hide()
        chip.swatch:Hide()
        chip.text:SetText("|cff999999" .. L["BIOME_UNKNOWN"] .. " ?|r")
        chip.text:ClearAllPoints()
        chip.text:SetPoint("LEFT", pill, "LEFT", x, 0)
        chip.text:Show()
        x = x + chip.text:GetStringWidth()
        count = 1
    else
        for i, id in ipairs(result.biomes) do
            local biome = ns.Biomes[id]
            local chip = GetChip(i)
            if i > 1 then
                chip.sep:ClearAllPoints()
                chip.sep:SetPoint("LEFT", pill, "LEFT", x + 2, 0)
                chip.sep:Show()
                x = x + chip.sep:GetStringWidth() + 6
            else
                chip.sep:Hide()
            end
            chip.swatch:SetColorTexture(biome.r, biome.g, biome.b, 1)
            chip.swatch:ClearAllPoints()
            chip.swatch:SetPoint("LEFT", pill, "LEFT", x, 0)
            chip.swatch:Show()
            x = x + SWATCH + 3
            if db.showNames then
                chip.text:SetText(ns.ColoredBiomeName(id))
                chip.text:ClearAllPoints()
                chip.text:SetPoint("LEFT", pill, "LEFT", x, 0)
                chip.text:Show()
                x = x + chip.text:GetStringWidth()
            else
                chip.text:Hide()
            end
            count = i
        end
    end
    HideFrom(chips, count + 1)

    -- Gear dots
    local items = db.showGearDots and LotL:GetBiomeItems() or {}
    if #items > 0 then x = x + GAP + 2 end
    for i, item in ipairs(items) do
        local dot = GetDot(i)
        local state = LotL:GetWornState(item)
        dot.icon:SetTexture(item.icon)
        dot.icon:SetDesaturated(state ~= "active")
        dot.icon:SetAlpha(state == "active" and 1 or 0.6)
        local c = (state == "active") and BORDER_ACTIVE or BORDER_INACTIVE
        dot.border:SetColorTexture(c[1], c[2], c[3], 1)
        dot.border:ClearAllPoints()
        dot.border:SetPoint("LEFT", pill, "LEFT", x, 0)
        dot.border:Show()
        dot.icon:Show()
        dot.question:SetShown(state == "unknown")
        dot.check:SetShown(db.showChecks and LotL:IsConfirmed(item.itemID))
        x = x + DOT_SIZE + 2 + GAP
        height = DOT_SIZE + 2
    end
    if #items > 0 then x = x - GAP end
    HideFrom(dots, #items + 1)

    pill:SetSize(x + PAD_X, height + PAD_Y * 2)
end

---------------------------------------------------------------------------
-- Tooltip
---------------------------------------------------------------------------

local SOURCE_TEXT = {
    table = "SOURCE_TABLE",
    none = "SOURCE_NONE",
    game = "SOURCE_GAME",
}

-- One line per worn biome item. Also used by the zone name's tooltip.
function LotL:AddGearLines(tooltip)
    for _, item in ipairs(self:GetBiomeItems()) do
        local state = self:GetWornState(item)
        local needs = {}
        for i, id in ipairs(item.biomes) do needs[i] = ns.Biomes[id] and ns.Biomes[id].name or id end
        if state == "active" then
            local fmt = self:IsConfirmed(item.itemID) and "ITEM_CONFIRMED_FMT" or "ITEM_ACTIVE_FMT"
            tooltip:AddLine(L[fmt]:format(item.name), 0.25, 0.9, 0.25)
        else
            local fmt = state == "inactive" and "ITEM_NEEDS_FMT" or "ITEM_UNKNOWN_FMT"
            tooltip:AddLine(L[fmt]:format(item.name, table.concat(needs, " / ")), 0.6, 0.6, 0.6)
        end
    end
end

local function ShowTooltip(self)
    local result = LotL:GetCurrentBiomes()
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(L["ADDON_NAME"])
    if #result.biomes == 0 then
        GameTooltip:AddLine(L["BIOME_UNKNOWN"], 0.6, 0.6, 0.6)
    else
        for _, id in ipairs(result.biomes) do
            local b = ns.Biomes[id]
            local proven = result.extra and result.extra[id] == "live"
            GameTooltip:AddLine(proven and L["BIOME_CONFIRMED_FMT"]:format(b.name) or b.name, b.r, b.g, b.b)
        end
    end
    GameTooltip:AddLine(L[SOURCE_TEXT[result.source] or "SOURCE_NONE"]
        .. (result.key and (" (" .. result.key .. ")") or ""), 0.7, 0.7, 0.7)

    if #LotL:GetBiomeItems() > 0 then
        GameTooltip:AddLine(" ")
        LotL:AddGearLines(GameTooltip)
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(LotL.db.pill.locked and L["HINT_LOCKED"] or L["HINT_MOVE"], 0.5, 0.5, 0.5)
    GameTooltip:AddLine(L["HINT_RIGHTCLICK"], 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

---------------------------------------------------------------------------
-- Creation
---------------------------------------------------------------------------

local function Create()
    pill = CreateFrame("Frame", "LayOfTheLandPill", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    pill:SetFrameStrata("LOW")
    pill:SetClampedToScreen(true)
    pill:SetMovable(true)
    pill:EnableMouse(true)
    pill:RegisterForDrag("LeftButton")
    if pill.SetBackdrop then
        pill:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
    end

    pill:SetScript("OnDragStart", function(self)
        if not LotL.db.pill.locked and IsShiftKeyDown() then
            self.isMoving = true
            self:StartMoving()
        end
    end)
    pill:SetScript("OnDragStop", function(self)
        if not self.isMoving then return end
        self.isMoving = false
        self:StopMovingOrSizing()
        SavePosition()
    end)
    pill:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            if LotL.OpenSettings then
                LotL:OpenSettings()
            else
                LotL:Print(L["SETTINGS_NOT_READY"])
            end
        end
    end)
    pill:SetScript("OnEnter", ShowTooltip)
    pill:SetScript("OnLeave", function() GameTooltip:Hide() end)

    ApplyPosition()
end

LotL.callbacks:Register("READY", "Pill", function()
    Create()
    Refresh()
end)
LotL.callbacks:Register("BIOME_CHANGED", "Pill", Refresh)
LotL.callbacks:Register("GEAR_CHANGED", "Pill", Refresh)
LotL.callbacks:Register("CONFIRM_CHANGED", "Pill", Refresh)
LotL.callbacks:Register("SETTINGS_CHANGED", "Pill", function(key)
    if not pill then return end
    if key == "pill.point" then ApplyPosition() end
    if key == "pill.grow" then
        -- A moved pill keeps its place; the default one lines up with the
        -- minimap's matching edge.
        if LotL.db.pill.point then SavePosition() end
        ApplyPosition()
    end
    Refresh()
end)

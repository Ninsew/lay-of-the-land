-- Lay of the Land: biome banner under the game's own zone text.
--   Wasteland · Desert                    (biome colors)
--   The Desert Rose is now active          (only when gear changes state)
-- Shown when you enter a new zone and whenever the biome set changes.
-- Fades in 0.3 s, stays 2.5 s (setting), fades out 0.6 s. Not in combat unless enabled.
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

local FADE_IN, FADE_OUT = 0.3, 0.6

local toast
local elapsed = 0

local function IsActiveIn(itemBiomes, here)
    for _, h in ipairs(here or {}) do
        for _, need in ipairs(itemBiomes) do
            if h == need then return true end
        end
    end
    return false
end

local function OnUpdate(self, dt)
    elapsed = elapsed + dt
    local hold = LotL.db.toastHold or 2.5
    if elapsed < FADE_IN then
        self:SetAlpha(elapsed / FADE_IN)
    elseif elapsed < FADE_IN + hold then
        self:SetAlpha(1)
    elseif elapsed < FADE_IN + hold + FADE_OUT then
        self:SetAlpha(1 - (elapsed - FADE_IN - hold) / FADE_OUT)
    else
        self:Hide()
    end
end

local function Anchor()
    toast:ClearAllPoints()
    -- SubZoneTextString sits right under the big zone name.
    local below = _G.SubZoneTextString or _G.ZoneTextString
    if below then
        toast:SetPoint("TOP", below, "BOTTOM", 0, -6)
    else
        toast:SetPoint("TOP", UIParent, "TOP", 0, -230)
    end
end

local function Create()
    toast = CreateFrame("Frame", "LayOfTheLandToast", UIParent)
    toast:SetSize(600, 50)
    toast:SetFrameStrata("MEDIUM")
    toast:Hide()

    toast.title = toast:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    toast.title:SetPoint("TOP", toast, "TOP", 0, 0)
    toast.title:SetShadowOffset(1, -1)

    toast.detail = toast:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    toast.detail:SetPoint("TOP", toast.title, "BOTTOM", 0, -4)
    toast.detail:SetShadowOffset(1, -1)

    toast:SetScript("OnUpdate", OnUpdate)
end

local function BiomeLine(result)
    if #result.biomes == 0 then
        return "|cff999999" .. L["BIOME_UNKNOWN"] .. "|r"
    end
    local names = {}
    for i, id in ipairs(result.biomes) do names[i] = ns.ColoredBiomeName(id) end
    return table.concat(names, "|cff999999 · |r")
end

-- Items whose state flips between the old and new biomes.
local function GearLines(new, old)
    if not old then return nil end
    local lines = {}
    for _, item in ipairs(LotL:GetBiomeItems()) do
        local was = old.confidence ~= "unknown" and IsActiveIn(item.biomes, old.biomes)
        local now = new.confidence ~= "unknown" and IsActiveIn(item.biomes, new.biomes)
        if now and not was then
            lines[#lines + 1] = "|cff40e640" .. L["TOAST_NOW_ACTIVE_FMT"]:format(item.name) .. "|r"
        elseif was and not now and new.confidence == "known" then
            lines[#lines + 1] = "|cffaaaaaa" .. L["TOAST_NOW_INACTIVE_FMT"]:format(item.name) .. "|r"
        end
    end
    return #lines > 0 and table.concat(lines, "\n") or nil
end

-- Gear lines from the last biome change stay until the toast fades.
local pendingDetail

function LotL:ShowBiomeToast(detail, force)
    if not toast then return end
    local db = self.db
    if not force then
        if not db.toasts then return end
        if not db.toastsInCombat and InCombatLockdown and InCombatLockdown() then return end
    end
    local result = self:GetCurrentBiomes()
    -- Already visible: update the text and restart the hold, do not stack.
    if toast:IsShown() then
        detail = detail or pendingDetail
        elapsed = math.min(elapsed, FADE_IN)
    else
        elapsed = 0
        toast:SetAlpha(0)
    end
    pendingDetail = detail
    -- Swap hints are worked out fresh each time, so they never stack.
    local text = detail
    local inCombat = InCombatLockdown and InCombatLockdown()
    local swaps = (self.GetSwapHints and db.toastSwaps and not inCombat) and self:GetSwapHints() or {}
    for _, hint in ipairs(swaps) do
        local line = "|cffffb830" .. L["TOAST_SWAP_FMT"]:format(hint.name) .. "|r"
        text = text and (text .. "\n" .. line) or line
    end
    Anchor()
    toast.title:SetText(BiomeLine(result))
    toast.detail:SetText(text or "")
    toast.detail:SetShown(text ~= nil)
    toast:Show()
    if db.toastSound and PlaySound and SOUNDKIT and SOUNDKIT.IG_QUEST_LOG_OPEN then
        PlaySound(SOUNDKIT.IG_QUEST_LOG_OPEN)
    end
end

LotL.callbacks:Register("READY", "Toast", function()
    Create()
    -- New zone, login or loading screen: the game shows the zone name, we
    -- add the biome under it.
    local function Delayed()
        if C_Timer and C_Timer.After then
            C_Timer.After(0.3, function() LotL:ShowBiomeToast() end)
        else
            LotL:ShowBiomeToast()
        end
    end
    LotL:RegisterEvent("ZONE_CHANGED_NEW_AREA", Delayed)
    LotL:RegisterEvent("PLAYER_ENTERING_WORLD", Delayed)
end)

-- Biome changed inside a zone too (e.g. riding into Gadgetzan).
LotL.callbacks:Register("BIOME_CHANGED", "Toast", function(new, old)
    if not old then return end -- login: the zone event covers it
    LotL:ShowBiomeToast(LotL.db.toastGear and GearLines(new, old) or nil)
end)

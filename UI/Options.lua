-- Lay of the Land: settings panel (Esc > Options > AddOns, or /lotl).
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

local panel, category
local controls = {}

---------------------------------------------------------------------------
-- Settings stored at a dotted path in LayOfTheLandDB, e.g. "pill.locked"
---------------------------------------------------------------------------

local function Get(path)
    local t = LotL.db
    for part in path:gmatch("[^%.]+") do
        if type(t) ~= "table" then return nil end
        t = t[part]
    end
    return t
end

local function Set(path, value)
    local t = LotL.db
    local parts = {}
    for part in path:gmatch("[^%.]+") do parts[#parts + 1] = part end
    for i = 1, #parts - 1 do t = t[parts[i]] end
    t[parts[#parts]] = value
    LotL.callbacks:Fire("SETTINGS_CHANGED", path)
end

---------------------------------------------------------------------------
-- Widgets
---------------------------------------------------------------------------

local function Checkbox(parent, path, label, tooltip, x, y)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb:SetSize(26, 26)
    local text = cb.Text or cb.text or cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:ClearAllPoints()
    text:SetPoint("LEFT", cb, "RIGHT", 4, 1)
    text:SetFontObject("GameFontHighlight")
    text:SetText(label)
    cb:SetScript("OnClick", function(self)
        Set(path, self:GetChecked() and true or false)
    end)
    if tooltip then
        cb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(label, 1, 1, 1)
            GameTooltip:AddLine(tooltip, nil, nil, nil, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    cb.Refresh = function(self) self:SetChecked(Get(path) and true or false) end
    controls[#controls + 1] = cb
    return cb
end

-- A plain native-looking slider; no template, so it works on every client.
local function Slider(parent, path, label, minValue, maxValue, step, x, y)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    holder:SetSize(240, 44)

    local title = holder:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    title:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)

    local slider = CreateFrame("Slider", nil, holder, BackdropTemplateMixin and "BackdropTemplate" or nil)
    slider:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 2, -6)
    slider:SetSize(200, 16)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minValue, maxValue)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    if slider.SetBackdrop then
        slider:SetBackdrop({
            bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
            edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
            tile = true, tileSize = 8, edgeSize = 8,
            insets = { left = 3, right = 3, top = 6, bottom = 6 },
        })
    end

    local low = holder:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    low:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -1)
    low:SetText(minValue)
    local high = holder:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    high:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, -1)
    high:SetText(maxValue)

    local function Label(v)
        title:SetText(("%s: %d%%"):format(label, math.floor(v * 100 + 0.5)))
    end
    slider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value / step + 0.5) * step
        Label(value)
        if self.refreshing then return end
        if math.abs((Get(path) or 1) - value) > 0.001 then
            Set(path, value)
        end
    end)
    holder.Refresh = function()
        local v = Get(path) or 1
        slider.refreshing = true
        slider:SetValue(v)
        slider.refreshing = false
        Label(v)
    end
    controls[#controls + 1] = holder
    return holder
end

local function Header(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------

local function RefreshAll()
    for _, c in ipairs(controls) do c:Refresh() end
end

local function Build()
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    title:SetText(L["ADDON_NAME"])

    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    sub:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
    sub:SetJustifyH("LEFT")
    sub:SetText(L["OPT_SUBTITLE"])

    local x, y = 16, -64
    Header(panel, L["OPT_HEADER_PILL"], x, y)
    Checkbox(panel, "pill.shown", L["OPT_SHOW_PILL"], L["OPT_SHOW_PILL_TIP"], x, y - 18)
    Checkbox(panel, "pill.locked", L["OPT_LOCK_PILL"], L["OPT_LOCK_PILL_TIP"], x, y - 44)
    Checkbox(panel, "showNames", L["OPT_SHOW_NAMES"], L["OPT_SHOW_NAMES_TIP"], x, y - 70)
    Checkbox(panel, "showGearDots", L["OPT_SHOW_DOTS"], L["OPT_SHOW_DOTS_TIP"], x, y - 96)
    Slider(panel, "pill.scale", L["OPT_SCALE"], 0.7, 1.5, 0.05, x + 4, y - 130)

    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(140, 22)
    reset:SetPoint("TOPLEFT", panel, "TOPLEFT", x + 4, y - 184)
    reset:SetText(L["OPT_RESET_POSITION"])
    reset:SetScript("OnClick", function()
        LotL.db.pill.point = nil
        LotL.callbacks:Fire("SETTINGS_CHANGED", "pill.point")
        LotL:Print(L["POSITION_RESET"])
    end)

    Header(panel, L["OPT_HEADER_MAP"], x, y - 222)
    Checkbox(panel, "mapBiomes", L["OPT_MAP"], L["OPT_MAP_TIP"], x, y - 240)

    local x2 = 320
    Header(panel, L["OPT_HEADER_BANNER"], x2, y)
    Checkbox(panel, "toasts", L["OPT_TOASTS"], L["OPT_TOASTS_TIP"], x2, y - 18)
    Checkbox(panel, "toastsInCombat", L["OPT_TOASTS_COMBAT"], L["OPT_TOASTS_COMBAT_TIP"], x2, y - 44)
    Checkbox(panel, "toastSound", L["OPT_TOAST_SOUND"], nil, x2, y - 70)

    local preview = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    preview:SetSize(140, 22)
    preview:SetPoint("TOPLEFT", panel, "TOPLEFT", x2 + 4, y - 102)
    preview:SetText(L["OPT_PREVIEW_BANNER"])
    preview:SetScript("OnClick", function() LotL:ShowBiomeToast(nil, true) end)

    Header(panel, L["OPT_HEADER_TOOLTIP"], x2, y - 140)
    Checkbox(panel, "tooltipLine", L["OPT_TOOLTIP_LINE"], L["OPT_TOOLTIP_LINE_TIP"], x2, y - 158)

    Header(panel, L["OPT_HEADER_SWAP"], x2, y - 196)
    Checkbox(panel, "swapHints", L["OPT_SWAP"], L["OPT_SWAP_TIP"], x2, y - 214)

    Header(panel, L["OPT_HEADER_SHARE"], x2, y - 252)
    Checkbox(panel, "shareReminder", L["OPT_SHARE"], L["OPT_SHARE_TIP"], x2, y - 270)

    local footer = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    footer:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 16, 16)
    footer:SetText(L["OPT_FOOTER"])
end

local function Register()
    panel = CreateFrame("Frame", "LayOfTheLandOptions")
    panel.name = L["ADDON_NAME"]
    local built = false
    panel:SetScript("OnShow", function()
        if not built then
            built = true
            Build()
        end
        RefreshAll()
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, L["ADDON_NAME"])
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

function LotL:OpenSettings()
    if category and Settings and Settings.OpenToCategory then
        local id = (category.GetID and category:GetID()) or category.ID
        Settings.OpenToCategory(id)
    elseif InterfaceOptionsFrame_OpenToCategory then
        -- Called twice: the first call can land on the wrong page.
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    else
        self:Print(L["SETTINGS_NOT_READY"])
    end
end

-- Keep the panel in step when settings change elsewhere (/lotl lock...).
LotL.callbacks:Register("SETTINGS_CHANGED", "Options", function()
    if panel and panel:IsShown() then RefreshAll() end
end)

LotL.callbacks:Register("READY", "Options", Register)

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

local function Percent(v) return ("%d%%"):format(math.floor(v * 100 + 0.5)) end
local function Seconds(v) return L["SECONDS_FMT"]:format(v) end

-- A plain native-looking slider; no template, so it works on every client.
local function Slider(parent, path, label, minValue, maxValue, step, fmt, x, y)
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
    low:SetText(fmt(minValue))
    local high = holder:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    high:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, -1)
    high:SetText(fmt(maxValue))

    local function Label(v)
        title:SetText(label .. ": " .. fmt(v))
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

    -- Scrolls, so every setting can be reached in a small options window.
    local scroll = CreateFrame("ScrollFrame", "LayOfTheLandOptionsScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -58)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 34)
    local page = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(page)

    -- Each column is filled from the top; y is where the next thing goes.
    local function Column(x)
        local col = { y = -4 }
        function col.Header(key)
            if col.y < -4 then col.y = col.y - 12 end
            Header(page, L[key], x, col.y)
            col.y = col.y - 18
        end
        function col.Check(path, key)
            Checkbox(page, path, L[key], L[key .. "_TIP"], x, col.y)
            col.y = col.y - 26
        end
        function col.Slider(path, key, low, high, step, fmt)
            Slider(page, path, L[key], low, high, step, fmt, x + 4, col.y - 8)
            col.y = col.y - 62
        end
        function col.Button(key, onClick)
            local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
            b:SetSize(140, 22)
            b:SetPoint("TOPLEFT", page, "TOPLEFT", x + 4, col.y - 4)
            b:SetText(L[key])
            b:SetScript("OnClick", onClick)
            col.y = col.y - 30
        end
        -- A button that steps through choices; its text shows the current one.
        -- values: { { value, label key }, ... }
        function col.Choice(path, key, values)
            local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
            b:SetSize(180, 22)
            b:SetPoint("TOPLEFT", page, "TOPLEFT", x + 4, col.y - 4)
            local function Index()
                local current = Get(path)
                for i, v in ipairs(values) do
                    if v[1] == current then return i end
                end
                return 1
            end
            b.Refresh = function(self)
                self:SetText(L[key]:format(L[values[Index()][2]]))
            end
            b:SetScript("OnClick", function(self)
                Set(path, values[Index() % #values + 1][1])
                self:Refresh()
            end)
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(self:GetText(), 1, 1, 1)
                GameTooltip:AddLine(L[key .. "_TIP"], nil, nil, nil, true)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            controls[#controls + 1] = b
            col.y = col.y - 30
        end
        return col
    end

    local a = Column(16)
    a.Header("OPT_HEADER_PILL")
    a.Check("pill.shown", "OPT_SHOW_PILL")
    a.Check("pill.locked", "OPT_LOCK_PILL")
    a.Check("pill.background", "OPT_BACKGROUND")
    a.Check("showNames", "OPT_SHOW_NAMES")
    a.Check("showGearDots", "OPT_SHOW_DOTS")
    a.Check("showChecks", "OPT_SHOW_CHECKS")
    a.Slider("pill.scale", "OPT_SCALE", 0.7, 1.5, 0.05, Percent)
    a.Choice("pill.grow", "OPT_GROW", {
        { "CENTER", "GROW_CENTER" }, { "RIGHT", "GROW_RIGHT" }, { "LEFT", "GROW_LEFT" },
    })
    a.Button("OPT_RESET_POSITION", function()
        LotL.db.pill.point = nil
        LotL.callbacks:Fire("SETTINGS_CHANGED", "pill.point")
        LotL:Print(L["POSITION_RESET"])
    end)
    a.Header("OPT_HEADER_ZONE")
    a.Check("zoneTooltip", "OPT_ZONE")
    a.Check("zoneTooltipGear", "OPT_ZONE_GEAR")
    a.Header("OPT_HEADER_MAP")
    a.Check("mapBiomes", "OPT_MAP")

    local b = Column(320)
    b.Header("OPT_HEADER_BANNER")
    b.Check("toasts", "OPT_TOASTS")
    b.Check("toastsInCombat", "OPT_TOASTS_COMBAT")
    b.Check("toastGear", "OPT_TOAST_GEAR")
    b.Check("toastSwaps", "OPT_TOAST_SWAPS")
    b.Check("toastSound", "OPT_TOAST_SOUND")
    b.Slider("toastHold", "OPT_TOAST_HOLD", 1, 8, 0.5, Seconds)
    b.Button("OPT_PREVIEW_BANNER", function() LotL:ShowBiomeToast(nil, true) end)
    b.Header("OPT_HEADER_TOOLTIP")
    b.Check("tooltipLine", "OPT_TOOLTIP_LINE")
    b.Header("OPT_HEADER_SWAP")
    b.Check("swapHints", "OPT_SWAP")
    b.Header("OPT_HEADER_SHARE")
    b.Check("shareReminder", "OPT_SHARE")
    b.Check("newPlaceMessage", "OPT_NEW_PLACE")

    page:SetSize(600, 8 - math.min(a.y, b.y))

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

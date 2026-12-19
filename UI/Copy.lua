-- Lay of the Land: a small window with text to copy (chat text cannot be).
--
-- Public: LotL:ShowCopyText(title, text, link)
--   link: where to send the text, shown in a box of its own (optional)
local _, ns = ...
local LotL = ns.LotL
local L = ns.L

local WIDTH, HEIGHT = 560, 240
local window

local function Create()
    window = CreateFrame("Frame", "LayOfTheLandCopy", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    window:SetSize(WIDTH, HEIGHT)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:EnableMouse(true)
    if window.SetBackdrop then
        window:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        window:SetBackdropColor(0, 0, 0, 0.9)
    end
    if UISpecialFrames then table.insert(UISpecialFrames, "LayOfTheLandCopy") end -- Esc closes

    window.title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    window.title:SetPoint("TOPLEFT", window, "TOPLEFT", 12, -12)
    window.hint = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    window.hint:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 12, 10)
    window.hint:SetText(L["COPY_HINT"])

    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)

    local scroll = CreateFrame("ScrollFrame", "LayOfTheLandCopyScroll", window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", window, "TOPLEFT", 12, -34)
    scroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -32, 56)

    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject("ChatFontNormal")
    box:SetWidth(WIDTH - 50)
    box:SetScript("OnEscapePressed", function() window:Hide() end)
    scroll:SetScrollChild(box)
    window.box = box

    window.linkLabel = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    window.linkLabel:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 12, 32)
    window.linkLabel:SetText(L["COPY_SEND_TO"])
    local link = CreateFrame("EditBox", nil, window)
    link:SetAutoFocus(false)
    link:SetFontObject("ChatFontNormal")
    link:SetPoint("LEFT", window.linkLabel, "RIGHT", 6, 0)
    link:SetSize(400, 18)
    link:SetScript("OnEscapePressed", function() window:Hide() end)
    link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    window.link = link
end

function LotL:ShowCopyText(title, text, link)
    if not window then Create() end
    window.title:SetText(title)
    window.box:SetText(text)
    window.link:SetText(link or "")
    window.link:SetShown(link ~= nil)
    window.linkLabel:SetShown(link ~= nil)
    window:Show()
    window.box:SetFocus()
    window.box:HighlightText()
end

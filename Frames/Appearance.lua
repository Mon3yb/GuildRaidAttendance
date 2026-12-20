local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

local appearanceFrame = GRA:CreateFrame(L["Appearance"] .. " (WIP)", "GRA_AppearanceFrame", gra.mainFrame, 151, gra.mainFrame:GetHeight())
gra.appearanceFrame = appearanceFrame
appearanceFrame:SetPoint("TOPLEFT", gra.mainFrame, "TOPRIGHT", 2, 0)
appearanceFrame.header.closeBtn:SetText("←")
local fontName = appearanceFrame.header.closeBtn:GetFontString():GetFont()
appearanceFrame.header.closeBtn:GetFontString():SetFont(fontName, 11)
appearanceFrame.header.closeBtn:SetScript("OnClick", function() appearanceFrame:Hide() gra.configFrame:Show() end)

local reloadBtn = GRA:CreateButton(appearanceFrame, L["Reload UI"], "red", {appearanceFrame:GetWidth()-10, 20}, "GRA_FONT_SMALL")
reloadBtn:SetPoint("BOTTOM", 0, 5)
reloadBtn:SetScript("OnClick", function()
    ReloadUI()
end)

local tip = appearanceFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
tip:SetJustifyH("LEFT")
tip:SetSpacing(3)
tip:SetPoint("BOTTOMLEFT", reloadBtn, "TOPLEFT", 0, 5)
tip:SetPoint("BOTTOMRIGHT", reloadBtn, "TOPRIGHT", 0, 5)
tip:SetText(gra.colors.firebrick.s .. L["Some of the settings above require a UI reload."])

-----------------------------------------
-- font
-----------------------------------------
local fontSection = appearanceFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
fontSection:SetText("|cff80FF00"..L["Font"].."|r")
fontSection:SetPoint("TOPLEFT", 5, -5)
GRA:CreateSeparator(appearanceFrame, fontSection)

-- DropDown: one of the game's fonts
local fontDropDown = GRA:CreateDropDownMenu(appearanceFrame, appearanceFrame:GetWidth()-10)
fontDropDown:SetPoint("TOPLEFT", fontSection, "BOTTOMLEFT", 0, -10)

local function FontLabel(key)
    for _, f in ipairs(gra.gameFonts) do
        if f.key == key then return L[f.label] end
    end
    return L[gra.gameFonts[1].label]
end

local fontItems = {}
for _, f in ipairs(gra.gameFonts) do
    if _G[f.key] then -- skip a font object a client does not have
        table.insert(fontItems, {
            ["text"] = L[f.label],
            ["onClick"] = function()
                GRA_A_Variables["font"] = f.key
                GRA:UpdateFont()
            end,
        })
    end
end
fontDropDown:SetItems(fontItems)

-- DropDown: font size, as an offset from the default size
local fontSizeDropDown = GRA:CreateDropDownMenu(appearanceFrame, appearanceFrame:GetWidth()-10)
fontSizeDropDown:SetPoint("TOPLEFT", fontDropDown, "BOTTOMLEFT", 0, -5)

local function FontSizeLabel(offset)
    if offset == 0 then return L["Font Size"] .. ": " .. L["Default"] end
    return L["Font Size"] .. ": " .. (offset > 0 and "+" or "") .. offset
end

local fontSizeItems = {}
for offset = -2, 3 do
    table.insert(fontSizeItems, {
        ["text"] = FontSizeLabel(offset),
        ["onClick"] = function()
            GRA_A_Variables["fontSizeOffset"] = offset
            GRA:UpdateFont()
        end,
    })
end
fontSizeDropDown:SetItems(fontSizeItems)

-- (retail fix-up) the unfinished "Frame Size" option of the original is hidden; use Frame Scale

-----------------------------------------
-- scale
-----------------------------------------
function GRA:GetScale()
    return LPP:GetPixelPerfectScale() * GRA_A_Variables["scaleFactor"]
end

function GRA:GetCursorPosition()
    local x, y = GetCursorPosition()
    return x / GRA:GetScale(), y / GRA:GetScale()
end

-- frame.scaleFactor is required if want to LPP to TOPLEFT
function GRA:SetScale(factor)
    GRA_A_Variables["scaleFactor"] = factor
    local scale = LPP:GetPixelPerfectScale() * factor
    -- tooltips
    GRA_Tooltip:SetScale(scale)
    GRA_ShoppingTooltip1:SetScale(scale)
    GRA_ShoppingTooltip2:SetScale(scale)
    -- frames
    gra.mainFrame:SetScale(scale)               -- gra.mainFrame.scaleFactor = factor
    gra.memberAttendanceFrame:SetScale(scale)   -- gra.memberAttendanceFrame.scaleFactor = factor
    gra.helpFrame:SetScale(scale)               -- gra.helpFrame.scaleFactor = factor
    gra.whatsNewFrame:SetScale(scale)           -- gra.whatsNewFrame.scaleFactor = factor
    gra.exportFrame:SetScale(scale)             gra.exportFrame.scaleFactor = factor
    -- popup
    gra.popupsAnchor:SetScale(scale)
    -- static popup
    if gra.staticPopup then gra.staticPopup:SetScale(scale) end
    -- popup selector
    if gra.popupSelector then gra.popupSelector:SetScale(scale) end
    -- context menu
    if gra.contextMenu then gra.contextMenu:SetScale(scale) end
    -- float buttons
    -- gra.floatButtonsAnchor:SetScale(scale)
end

local scaleSection = appearanceFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
scaleSection:SetText("|cff80FF00"..L["Frame Scale"].."|r")
scaleSection:SetPoint("TOPLEFT", 5, -85)
GRA:CreateSeparator(appearanceFrame, scaleSection)

local scaleDropDown = GRA:CreateDropDownMenu(appearanceFrame, appearanceFrame:GetWidth()-10)
scaleDropDown:SetPoint("TOPLEFT", scaleSection, "BOTTOMLEFT", 0, -10)

local scaleTip = appearanceFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
scaleTip:SetJustifyH("LEFT")
scaleTip:SetSpacing(3)
scaleTip:SetPoint("TOPLEFT", scaleDropDown, "BOTTOMLEFT", 0, -5)
scaleTip:SetPoint("TOPRIGHT", scaleDropDown, "BOTTOMRIGHT", 0, -5)
scaleTip:SetText(L["Use %s to reset scale."]:format(gra.colors.firebrick.s .. "/gra resetscale|r"))

local indices = {1, 1.5, 2, 2.5, 3, 4}
local scaleFactors = {
    [1] = "100% " .. L["(Pixel Perfect)"],
    [1.5] = "150%",
    [2] = "200% " .. L["(Pixel Perfect)"],
    [2.5] = "250%",
    [3] = "300%",
    [4] = "400% " .. L["(Pixel Perfect)"],
}

local items = {}
for _, factor in pairs(indices) do
    table.insert(items, {
        ["text"] = scaleFactors[factor],
        ["onClick"] = function()
            GRA:SetScale(factor)
        end,
    })
end

scaleDropDown:SetItems(items)

-----------------------------------------
-- OnShow/Hide
-----------------------------------------
appearanceFrame:SetScript("OnShow", function()
    fontDropDown:SetSelected(FontLabel(GRA_A_Variables["font"]))
    fontSizeDropDown:SetSelected(FontSizeLabel(GRA_A_Variables["fontSizeOffset"]))
    scaleDropDown:SetSelected(scaleFactors[GRA_A_Variables["scaleFactor"]])
end)

appearanceFrame:SetScript("OnHide", function(self)
	self:Hide()
end)
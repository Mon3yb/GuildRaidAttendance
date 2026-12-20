local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

local appearanceFrame = GRA:CreateFrame(L["Appearance"], "GRA_AppearanceFrame", gra.mainFrame, 151, gra.mainFrame:GetHeight())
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
-- style (Widgets/Style.lua)
-----------------------------------------
local styleSection = appearanceFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
styleSection:SetText("|cff80FF00"..L["Style"].."|r")
styleSection:SetPoint("TOPLEFT", 5, -165)
GRA:CreateSeparator(appearanceFrame, styleSection)

local styleDropDown = GRA:CreateDropDownMenu(appearanceFrame, appearanceFrame:GetWidth()-10)
styleDropDown:SetPoint("TOPLEFT", styleSection, "BOTTOMLEFT", 0, -10)

local styleNames = {
    ["modern"] = L["Modern"],
    ["blizzard"] = L["Blizzard"],
}

-- Blizzard style: window background and how much it is darkened (changes at once)
local bgDropDown = GRA:CreateDropDownMenu(appearanceFrame, appearanceFrame:GetWidth()-10)
bgDropDown:SetPoint("TOPLEFT", styleDropDown, "BOTTOMLEFT", 0, -5)

local function BackgroundLabel(key)
    for _, def in ipairs(gra.STYLE_BACKGROUNDS) do
        if def.key == key then return L[def.label] end
    end
    return L[gra.STYLE_BACKGROUNDS[1].label]
end

local bgItems = {}
for _, def in ipairs(gra.STYLE_BACKGROUNDS) do
    table.insert(bgItems, {
        ["text"] = L[def.label],
        ["onClick"] = function()
            GRA_A_Variables["styleBackground"] = def.key
            GRA:UpdateStyleBackground()
        end,
    })
end
bgDropDown:SetItems(bgItems)

local dimDropDown = GRA:CreateDropDownMenu(appearanceFrame, appearanceFrame:GetWidth()-10)
dimDropDown:SetPoint("TOPLEFT", bgDropDown, "BOTTOMLEFT", 0, -5)

local function DimLabel(dim)
    return L["Darken"] .. ": " .. math.floor(dim * 100 + .5) .. "%"
end

local dimItems = {}
for _, dim in ipairs({0, .25, .5, .65, .8}) do
    table.insert(dimItems, {
        ["text"] = DimLabel(dim),
        ["onClick"] = function()
            GRA_A_Variables["styleBackgroundDim"] = dim
            GRA:UpdateStyleBackground()
        end,
    })
end
dimDropDown:SetItems(dimItems)

local styleTip = appearanceFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
styleTip:SetJustifyH("LEFT")
styleTip:SetSpacing(3)
styleTip:SetPoint("TOPLEFT", dimDropDown, "BOTTOMLEFT", 0, -5)
styleTip:SetPoint("TOPRIGHT", dimDropDown, "BOTTOMRIGHT", 0, -5)

local function UpdateStyleTip()
    if GRA_A_Variables["style"] ~= GRA:GetStyle() then
        styleTip:SetText(gra.colors.firebrick.s .. L["Reload the UI to change the style."])
    else
        styleTip:SetText("")
    end
end

local styleItems = {}
for _, style in ipairs(gra.STYLES) do
    table.insert(styleItems, {
        ["text"] = styleNames[style],
        ["onClick"] = function()
            GRA_A_Variables["style"] = style
            UpdateStyleTip()
        end,
    })
end
styleDropDown:SetItems(styleItems)

-----------------------------------------
-- OnShow/Hide
-----------------------------------------
appearanceFrame:SetScript("OnShow", function()
    fontDropDown:SetSelected(FontLabel(GRA_A_Variables["font"]))
    fontSizeDropDown:SetSelected(FontSizeLabel(GRA_A_Variables["fontSizeOffset"]))
    scaleDropDown:SetSelected(scaleFactors[GRA_A_Variables["scaleFactor"]])
    styleDropDown:SetSelected(styleNames[GRA_A_Variables["style"]] or styleNames["modern"])
    bgDropDown:SetSelected(BackgroundLabel(GRA_A_Variables["styleBackground"]))
    dimDropDown:SetSelected(DimLabel(GRA_A_Variables["styleBackgroundDim"]))
    -- only the Blizzard style has a background to choose
    local blizzard = GRA:IsBlizzardStyle()
    bgDropDown:SetAlpha(blizzard and 1 or .4)
    dimDropDown:SetAlpha(blizzard and 1 or .4)
    bgDropDown:EnableMouse(blizzard)
    bgDropDown.button:SetEnabled(blizzard)
    dimDropDown:EnableMouse(blizzard)
    dimDropDown.button:SetEnabled(blizzard)
    UpdateStyleTip()
end)

appearanceFrame:SetScript("OnHide", function(self)
	self:Hide()
end)
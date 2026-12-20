local addonName, addonTable = ...
local GRA, gra = unpack(addonTable)
local L = addonTable.L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

-- TODO: incomplete
local helpFrame = GRA:CreateMovableFrame("GRA " .. L["Help"] .. " (OUTDATED)", "GRA_HelpFrame", 550, 400, "GRA_FONT_NORMAL", "HIGH")
gra.helpFrame = helpFrame
helpFrame:SetToplevel(true)
helpFrame:SetScript("OnShow", function()
    LPP:PixelPerfectPoint(helpFrame)
end)

--------------------------------------------------------
-- list
--------------------------------------------------------
local listRegion = CreateFrame("Frame", nil ,helpFrame, "BackdropTemplate")
GRA:StylizeFrame(listRegion, {.15, .15, .15, .7})
listRegion:SetPoint("TOPLEFT")
listRegion:SetPoint("BOTTOMRIGHT", helpFrame, "BOTTOMLEFT", 150, 0)

-- local listScroll = GRA:CreateScrollFrame(listRegion)
-- listScroll:SetScrollStep(19)

local list = CreateFrame("SimpleHTML", nil, listRegion)
list:SetSize(130, 300)
list:SetPoint("TOP")
list:SetFontObject("p", "GRA_FONT_TEXT2")
-- list:SetFont("p", "Interface\\AddOns\\GuildRaidAttendance\\Media\\Fonts\\calibrib.ttf", 12)
list:SetSpacing("p", 7)
-- list:SetHyperlinksEnabled(true)
list:SetHyperlinkFormat("|H%s|h|cFF80E600%s|r|h")

-- retail fix-up: the list is rebuilt on click so the selected page is highlighted
local LIST_ITEMS = {
    {"ABOUT:560", L["Credits"], "|cffff3030"},
    {"GET_STARTED:480", L["Get Started"]},
    {"START_TRACKING", L["Start Tracking"]},
    {"ROSTER:420", L["Roster"]},
    {"RAID_LOGS:450", L["Raid Logs"]},
    {"EDIT_ATTENDANCE", L["Edit Attendance"]},
    {"SLASH_COMMANDS", L["Slash Commands"]},
}
local function SetListSelected(selected)
    local html = "<html><body><p></p>"
    for _, item in ipairs(LIST_ITEMS) do
        local page = strsplit(":", item[1])
        local label = (item[3] or "") .. item[2] .. (item[3] and "|r" or "")
        if page == selected then
            label = "|cffFFD100> |r|cffffffff" .. item[2] .. "|r"
        end
        html = html .. '<p><a href="' .. item[1] .. '">' .. label .. "</a></p>"
    end
    list:SetText(html .. "</body></html>")
end
SetListSelected("ABOUT")

--------------------------------------------------------
-- content
--------------------------------------------------------
local contentRegion = CreateFrame("Frame", nil ,helpFrame)
contentRegion:SetPoint("TOPLEFT", 149, 0)
contentRegion:SetPoint("BOTTOMRIGHT")

local contentScroll = GRA:CreateScrollFrame(contentRegion)

local content = CreateFrame("SimpleHTML", nil, contentScroll.content)
content:SetResizable(true)
content:SetPoint("TOPLEFT", 15, 0)
content:SetSize(370, 20)

content:SetSpacing("h1", 7)
content:SetSpacing("h2", 7)
content:SetSpacing("p", 7)
content:SetFontObject("h1", "GRA_FONT_TEXT3")
content:SetFontObject("p", "GRA_FONT_TEXT")
-- content:SetHyperlinkFormat("|H%s|h|cffffa0b4%s|r|h")
content:SetHyperlinkFormat("|H%s|h"..gra.colors.yellow.s.."%s|r|h")

-- content:SetText([[
--     <html><body>
--     <h1>SimpleHTML Demo: Ambush</h1>
--     <img src="Interface\Icons\Ability_Ambush" width="32" height="32" align="right"/>
--     <p align="center">|cffee4400'You think this hurts? Just wait.'|r</p>
--     <br/><br/>
--     <p>Among every ability a rogue has at his disposal,<br/>
--     Ambush is without a doubt the hardest hitting Rogue ability.</p>
--     </body></html>
-- ]])

-- retail fix-up: credits page instead of "how to get help and updates"
local about = [[
    <html><body>
    <p></p>
    <h1>]]..L["Credits"]..[[</h1>
    <p>]]..L["Original addon, design and code"]..[[: |cff80FF00enderneko (KevinSK)|r</p>
    <img src="Interface\AddOns\GuildRaidAttendance\Media\author" height="16" align="left"/>
    <p></p>
    <p></p>
    <p>]]..L["Retail fix-up (this version)"]..[[: |cff80FF00Mon3yb|r</p>
    <p></p>
    <p>]]..L["The original GuildRaidAttendance was last released as r97 (January 2021, Shadowlands) and is no longer maintained by its author. This version (%s) is a reworked continuation for retail: attendance tracking and CSV export only. EPGP, DKP and the loot tools were removed."]:format(C_AddOns.GetAddOnMetadata(addonName, "Version") or "?")..[[</p>
    <p></p>
    <p>|cffff3030]]..L["Please report problems with this version here, not to the original author (click to copy):"]..[[|r</p>
    <p><a href="link">]]..(C_AddOns.GetAddOnMetadata(addonName, "X-Issues") or "")..[[</a></p>
    <br/>
    <h1>]]..L["Original pages (archive, click to copy)"]..[[</h1>
    <p><a href="link">https://www.curseforge.com/wow/addons/guild-raid-attendance</a></p>
    <p><a href="link">https://github.com/enderneko/GuildRaidAttendance</a></p>
    <br/>
    <h1>]]..L["Libraries"]..[[</h1>
    <p>Ace3 (AceComm-3.0, AceSerializer-3.0), LibStub, CallbackHandler-1.0: Ace3 team</p>
    <p>LibDeflate: Haoqian He (SafeteeWoW)</p>
    <p>LibDataBroker-1.1: tekkub; LibDBIcon-1.0: funkehdude</p>
    <p>LibSmoothStatusBar-1.0: ckknight</p>
    <p>LibPixelPerfect, LibGuildNotes: enderneko</p>
    <br/>
    <h1>]]..L["License"]..[[</h1>
    <p>]]..L["MIT License, released with the explicit permission of the original author. See LICENSE.txt in the addon folder. Bundled libraries keep their own licenses."]..[[</p>
    </body></html>
]]

content:SetHeight(560)
content:SetText(about)

--------------------------------------------------------
-- on click
--------------------------------------------------------
local copyEB = GRA:CreateEditBox(contentRegion, 200, 20)
copyEB:Hide()
copyEB:SetFrameStrata("DIALOG")
GRA:StylizeFrame(copyEB, {.1, .1, .1, 1}, {1, .82, 0, 1})
copyEB:SetScript("OnShow", function() copyEB:SetFocus(true) end)
copyEB:SetScript("OnEditFocusLost", function() copyEB:Hide() end)

list:SetScript("OnHyperlinkClick", function(self, linkData, link, button)
    local page, height = strsplit(":", linkData)
    SetListSelected(page)
    content:SetHeight(height or 400)
    contentScroll:ResetScroll()
    contentScroll:ResetHeight()
    if page == "ABOUT" then
        content:SetText(about)
    else
        content:SetText([[
            <html><body>
            <p></p>]] .. 
            L[page] .. 
            [[</body></html>
        ]])
    end
    copyEB:Hide()
end)

content:SetScript("OnHyperlinkClick", function(self, linkData, link, button)
    local page, height = strsplit(":", linkData)
    if page == "link" then
        copyEB:SetText(link)
        copyEB:SetCursorPosition(0)
        copyEB:HighlightText()
        copyEB:ClearAllPoints()
        local x, y = GRA:GetCursorPosition()
        copyEB:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
        copyEB:Show()
    else
        SetListSelected(page) -- links inside a page also move the list highlight
        content:SetHeight(height or 390)
        contentScroll:ResetScroll()
        contentScroll:ResetHeight()
        content:SetText([[
            <html><body>
            <p></p>]] .. 
            L[page] .. 
            [[</body></html>
        ]])
        copyEB:Hide()
    end
end)
local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L

-----------------------------------------
-- Seasons frame (retail fix-up): start date per season for the "Season" rate column
-----------------------------------------
local seasonsFrame = GRA:CreateFrame(L["Seasons"], "GRA_SeasonsFrame", gra.mainFrame, 151, gra.mainFrame:GetHeight())
gra.seasonsFrame = seasonsFrame
seasonsFrame:SetPoint("TOPLEFT", gra.mainFrame, "TOPRIGHT", 2, 0)
seasonsFrame.header.closeBtn:SetText("←")
local fontName = seasonsFrame.header.closeBtn:GetFontString():GetFont()
seasonsFrame.header.closeBtn:GetFontString():SetFont(fontName, 11, "")
seasonsFrame.header.closeBtn:SetScript("OnClick", function() seasonsFrame:Hide() gra.configFrame:Show() end)

local currentSection = seasonsFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
currentSection:SetText("|cff80FF00" .. L["Current Season"] .. "|r")
currentSection:SetPoint("TOPLEFT", 5, -5)
GRA:CreateSeparator(seasonsFrame, currentSection)

local currentText = seasonsFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
currentText:SetJustifyH("LEFT")
currentText:SetPoint("TOPLEFT", currentSection, 0, -20)
currentText:SetWidth(seasonsFrame:GetWidth() - 10)

local datesSection = seasonsFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
datesSection:SetText("|cff80FF00" .. L["Start Dates"] .. "|r")
datesSection:SetPoint("TOPLEFT", 5, -60)
GRA:CreateSeparator(seasonsFrame, datesSection)

local emptyText = seasonsFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
emptyText:SetJustifyH("LEFT")
emptyText:SetPoint("TOPLEFT", datesSection, 0, -20)
emptyText:SetWidth(seasonsFrame:GetWidth() - 10)
emptyText:SetText("|cff999999" .. L["No season seen yet. Log in on a character once Mythic+ data has loaded."])

local tip = seasonsFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
tip:SetJustifyH("LEFT")
tip:SetSpacing(3)
tip:SetPoint("BOTTOMLEFT", 5, 5)
tip:SetWidth(seasonsFrame:GetWidth() - 10)

local rows = {}
local function GetRow(i)
	if rows[i] then return rows[i] end
	local row = CreateFrame("Frame", nil, seasonsFrame)
	row:SetSize(seasonsFrame:GetWidth() - 10, 20)
	row:SetPoint("TOPLEFT", datesSection, 0, -20 - (i - 1) * 22)

	row.label = row:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	row.label:SetPoint("LEFT")
	row.label:SetJustifyH("LEFT")

	row.value = row:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	row.value:SetPoint("RIGHT", -2, 0)

	row.eb = GRA:CreateEditBox(row, 75, 18, false, "GRA_FONT_SMALL")
	row.eb:SetPoint("RIGHT")
	row.eb:SetMaxLetters(10)
	row.eb:SetScript("OnEnterPressed", function(self)
		local d = GRA:ParseSeasonDate(self:GetText())
		if d and GRA:SetSeasonStart(row.seasonID, d) then
			self:ClearFocus()
			GRA:ShowNotificationString(seasonsFrame, gra.colors.firebrick.s .. L["Season start date has been updated."], "TOPRIGHT", self, "BOTTOMRIGHT", 0, -5)
		else
			GRA:Print(gra.colors.firebrick.s .. (gra.usDates and L["Invalid date. Use MM/DD/YYYY, for example 08/19/2026."] or L["Invalid date. Use DD.MM.YYYY, for example 19.08.2026."]))
		end
	end)
	row.eb:SetScript("OnEscapePressed", function(self)
		self:SetText(GRA:FormatSeasonDate(GRA:GetSeasons()[row.seasonID]))
		self:ClearFocus()
	end)
	row.eb:SetScript("OnEditFocusLost", function(self)
		self:SetText(GRA:FormatSeasonDate(GRA:GetSeasons()[row.seasonID]))
	end)
	row.eb:SetScript("OnEnter", function(self)
		GRA_Tooltip:SetOwner(self, "ANCHOR_TOP", 0, 1)
		GRA_Tooltip:AddLine(L["Season Start Date"])
		GRA_Tooltip:AddLine(gra.usDates and L["Raid logs from this day on count for the \"Season\" attendance rate column. Type a date as MM/DD/YYYY and press Enter."] or L["Raid logs from this day on count for the \"Season\" attendance rate column. Type a date as DD.MM.YYYY and press Enter."], 1, 1, 1, true)
		GRA_Tooltip:SetWidth(220)
		GRA_Tooltip:Show()
	end)
	row.eb:SetScript("OnLeave", function() GRA_Tooltip:Hide() end)

	rows[i] = row
	return row
end

local MAX_ROWS = 12
local function Refresh()
	local current = GRA:GetCurrentSeasonID()
	local seasons = GRA:GetSeasons()
	if current then
		currentText:SetText(L["Season"] .. " |cff0080FF" .. current .. "|r, " .. L["since"] .. " |cff0080FF" .. GRA:FormatSeasonDate(seasons[current]))
	else
		currentText:SetText("|cff999999" .. L["Not known yet (waiting for Mythic+ data)."])
	end

	local ids = {}
	for id in pairs(seasons) do ids[#ids + 1] = id end
	table.sort(ids, function(a, b) return a > b end)

	for _, row in pairs(rows) do row:Hide() end
	emptyText:SetShown(#ids == 0)
	local canEdit = gra.isAdmin and true or false
	for i = 1, math.min(#ids, MAX_ROWS) do
		local row = GetRow(i)
		row.seasonID = ids[i]
		row.label:SetText(L["Season"] .. " " .. ids[i] .. (ids[i] == current and " |cff80FF00*|r" or ""))
		row.eb:SetText(GRA:FormatSeasonDate(seasons[ids[i]]))
		row.eb:ClearFocus()
		row.value:SetText("|cff0080FF" .. GRA:FormatSeasonDate(seasons[ids[i]]))
		row.eb:SetShown(canEdit)
		row.value:SetShown(not canEdit)
		row:Show()
	end

	if canEdit then
		tip:SetText(L["New seasons are added automatically. Change a date if it is wrong, then send the roster so members get it too."])
	else
		tip:SetText(L["Only a GRA admin can change start dates. They come with the roster an admin sends."])
	end
end
gra.RefreshSeasonsFrame = Refresh

GRA:RegisterEvent("GRA_SEASON", "SeasonsFrame_Refresh", function()
	if seasonsFrame:IsVisible() then Refresh() end
end)
GRA:RegisterEvent("GRA_PERMISSION", "SeasonsFrame_CheckPermissions", function()
	if seasonsFrame:IsVisible() then Refresh() end
end)
GRA:RegisterEvent("GRA_R_DONE", "SeasonsFrame_RosterReceived", function()
	if seasonsFrame:IsVisible() then Refresh() end
end)

seasonsFrame:SetScript("OnShow", function()
	Refresh()
end)

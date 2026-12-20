local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

local dates, sortedDates, details = {}, {}, {}
local selected = 1
local selectedArchiveName
local UpdateList

-- dates of the shown archive only (REVIEW.md M19: buttons used to be shared by all archives)
local function GetSelectedDates()
	local selectedDates = {}
	local archive = selectedArchiveName and _G[GRA_R_Archived][selectedArchiveName]
	if not archive then return selectedDates end
	for d, b in pairs(dates) do
		if b.isSelected and archive[d] then
			table.insert(selectedDates, d)
		end
	end
	table.sort(selectedDates)
	return selectedDates
end

-----------------------------------------
-- archived logs frame
-----------------------------------------
local archivedLogsFrame = CreateFrame("Frame", "GRA_ArchivedLogsFrame", gra.mainFrame)
archivedLogsFrame:SetPoint("TOPLEFT", gra.mainFrame, 8, -30)
archivedLogsFrame:SetPoint("BOTTOMRIGHT", gra.mainFrame, -8, 29)
archivedLogsFrame:Hide()
gra.archivedLogsFrame = archivedLogsFrame

-----------------------------------------
-- title
-----------------------------------------
local titleFrame = CreateFrame("Frame", nil, archivedLogsFrame)
titleFrame:SetPoint("TOPLEFT")
titleFrame:SetPoint("BOTTOMRIGHT", archivedLogsFrame, "TOPRIGHT", 0, -16)

local titleText = titleFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
titleText:SetPoint("LEFT", 5, 0)
local function UpdateTitleText(d)
	titleText:SetText(gra.colors.accent.s .. L["Raids: "] .. "|r" .. GRA:Getn(_G[GRA_R_Archived][selectedArchiveName])
		.. "    " .. gra.colors.accent.s .. L["Current: "] .. "|r" .. GRA:FormatDate(d)
		.. "    " .. gra.colors.accent.s .. L["Raid Hours"] .. ":|r " .. GRA:SecondsToTime(_G[GRA_R_Archived][selectedArchiveName][d]["startTime"]) .. " - " ..  GRA:SecondsToTime(_G[GRA_R_Archived][selectedArchiveName][d]["endTime"]))
end

-----------------------------------------
-- button frame
-----------------------------------------
local buttonFrame = CreateFrame("Frame", nil, archivedLogsFrame)
buttonFrame:SetPoint("TOPLEFT", archivedLogsFrame, "BOTTOMLEFT", 0, 20)
buttonFrame:SetPoint("BOTTOMRIGHT")

local archivedDropDownMenu = GRA:CreateDropDownMenu(buttonFrame, 205)
archivedDropDownMenu:SetPoint("BOTTOMLEFT")

-----------------------------------------
-- date list
-----------------------------------------
local listFrame = CreateFrame("Frame", nil, archivedLogsFrame, "BackdropTemplate")
GRA:StylizeFrame(listFrame, {.5, .5, .5, .1})
listFrame:SetPoint("TOPLEFT", 0, -16)
listFrame:SetPoint("BOTTOMRIGHT", archivedLogsFrame, "BOTTOMLEFT", 170, 24)
-- listFrame:SetPoint("TOPRIGHT", archivedLogsFrame, "TOPLEFT", 100, 0)
-- listFrame:SetHeight(300)
GRA:CreateScrollFrame(listFrame)
listFrame.scrollFrame:SetScrollStep(15)

-----------------------------------------
-- tabs
-----------------------------------------
local tabs, tabButtons = {}, {}
local currentTab
local function ShowTab(tabToShow, d)
	if not tabToShow then return end -- no logs, no date list, no button to click
	if not d then d = sortedDates[selected] end
	local archive = selectedArchiveName and _G[GRA_R_Archived][selectedArchiveName]
	if not d or not archive or not archive[d] then return end -- the log is gone (REVIEW.md M19)
	GRA:Debug("|cffFFC0CBShowTab:|r " .. tabToShow .. " " .. (d or "nil"))
	for n, tab in pairs(tabs) do
		local b = tabButtons[n]
		if n == tabToShow then
			b:SetBackdropColor(unpack(b.hoverColor))
			b:SetScript("OnEnter", nil)
			b:SetScript("OnLeave", nil)
			tab.func(d) -- load content
			tab:Show()
		else
			b:SetBackdropColor(unpack(b.color))
			b:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(b.hoverColor)) end)
			b:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(b.color)) end)
			tab:Hide()
		end
	end
	currentTab = tabToShow
end

tabButtons["attendances"] = GRA:CreateButton(titleFrame, L["Attendances"], "green-hover", {70, 17})
tabButtons["attendances"]:SetPoint("BOTTOMRIGHT", 0, -1)
tabButtons["attendances"]:SetEnabled(false)
tabButtons["attendances"]:SetScript("OnClick", function(self)
	ShowTab("attendances", sortedDates[selected])
end)

tabButtons["summary"] = GRA:CreateButton(titleFrame, L["Summary"], "red-hover", {70, 17})
tabButtons["summary"]:SetPoint("RIGHT", tabButtons["attendances"], "LEFT", 1, 0)
tabButtons["summary"]:SetScript("OnClick", function(self)
	ShowTab("summary", sortedDates[selected])
end)

-----------------------------------------
-- summary
-----------------------------------------
local summaryTab = CreateFrame("Frame", "GRA_ArchivedLogsFrame_Summary", archivedLogsFrame, "BackdropTemplate")
tabs["summary"] = summaryTab
GRA:StylizeFrame(summaryTab, {.5, .5, .5, .1})
summaryTab:SetPoint("TOPLEFT", listFrame, "TOPRIGHT", 5, 0)
summaryTab:SetPoint("BOTTOMRIGHT", 0, 24)

local noteFrame = CreateFrame("Frame", nil, summaryTab, "BackdropTemplate")
GRA:StylizeFrame(noteFrame, {0, 0, 0, 0})
noteFrame:SetPoint("TOPLEFT")
noteFrame:SetPoint("RIGHT")
noteFrame:SetHeight(36)

noteFrame.text = noteFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
noteFrame.text:SetPoint("TOPLEFT", 5, -5)
noteFrame.text:SetPoint("TOPRIGHT", -5, -5)
noteFrame.text:SetSpacing(3)
noteFrame.text:SetWordWrap(true)
noteFrame.text:SetMaxLines(2)
noteFrame.text:SetJustifyH("LEFT")
noteFrame.text:SetJustifyV("TOP")

local function GetNote(note)
	note = string.gsub(note, "%[", gra.colors.firebrick.s)
	note = string.gsub(note, "%]", "|r")
	return note
end

local attendeesFrame = CreateFrame("Frame", nil, summaryTab, "BackdropTemplate")
GRA:StylizeFrame(attendeesFrame, {0, 0, 0, 0})
attendeesFrame:SetPoint("TOPLEFT", noteFrame, "BOTTOMLEFT", 0, 1)
attendeesFrame:SetPoint("RIGHT")
attendeesFrame:SetHeight(51)

attendeesFrame.text = attendeesFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
attendeesFrame.text:SetPoint("TOPLEFT", 5, -5)
attendeesFrame.text:SetPoint("TOPRIGHT", -5, -5)
attendeesFrame.text:SetSpacing(3)
attendeesFrame.text:SetWordWrap(true)
attendeesFrame.text:SetMaxLines(3)
attendeesFrame.text:SetJustifyH("LEFT")
attendeesFrame.text:SetJustifyV("TOP")

local absenteesFrame = CreateFrame("Frame", nil, summaryTab, "BackdropTemplate")
GRA:StylizeFrame(absenteesFrame, {0, 0, 0, 0})
absenteesFrame:SetPoint("TOPLEFT", attendeesFrame, "BOTTOMLEFT", 0, 1)
absenteesFrame:SetPoint("RIGHT")
absenteesFrame:SetHeight(51)

absenteesFrame.text = absenteesFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
absenteesFrame.text:SetPoint("TOPLEFT", 5, -5)
absenteesFrame.text:SetPoint("TOPRIGHT", -5, -5)
absenteesFrame.text:SetSpacing(3)
absenteesFrame.text:SetWordWrap(true)
absenteesFrame.text:SetMaxLines(3)
absenteesFrame.text:SetJustifyH("LEFT")
absenteesFrame.text:SetJustifyV("TOP")

local bossesFrame = CreateFrame("Frame", nil, summaryTab, "BackdropTemplate")
GRA:StylizeFrame(bossesFrame, {0, 0, 0, 0})
bossesFrame:SetPoint("TOPLEFT", absenteesFrame, "BOTTOMLEFT", 0, 1)
bossesFrame:SetPoint("BOTTOMRIGHT")
GRA:CreateScrollFrame(bossesFrame, -5, 6)
bossesFrame.scrollFrame:SetScrollStep(41)
local bossPool = bossesFrame.scrollFrame:CreatePool(function(content)
	local b = GRA:CreateBossButton(content)
	b:SetScript("OnClick", function()
		if gra.isAdmin then GRA:Print("Editing boss details is WIP.") end
	end)
	return b
end, function(b)
	b.bossTable = nil
end)

local exportBtn = GRA:CreateButton(summaryTab, L["Export CSV"], "blue", {70, 20})
exportBtn:SetPoint("BOTTOMRIGHT", buttonFrame)
exportBtn:SetEnabled(false)
exportBtn:SetScript("OnClick", function()
	GRA:ShowExportFrame(sortedDates[selected])
end)

-----------------------------------------
-- attendances
-----------------------------------------
local attendancesTab = CreateFrame("Frame", "GRA_ArchivedLogsFrame_Attendance", archivedLogsFrame, "BackdropTemplate")
tabs["attendances"] = attendancesTab
GRA:StylizeFrame(attendancesTab, {.5, .5, .5, .1})
attendancesTab:SetPoint("TOPLEFT", listFrame, "TOPRIGHT", 5, 0)
attendancesTab:SetPoint("BOTTOMRIGHT", 0, 24)
attendancesTab:Hide()
-- attendance editor
local attendanceEditor = GRA:CreateAttendanceEditor(attendancesTab)
attendanceEditor:SetAllPoints(attendancesTab)
attendanceEditor.discardBtn:SetPoint("BOTTOMRIGHT", buttonFrame)
attendanceEditor.saveBtn:SetPoint("RIGHT", attendanceEditor.discardBtn, "LEFT", -5, 0)

-----------------------------------------
-- buttonFrame buttons
-----------------------------------------
local sendBtn = GRA:CreateButton(buttonFrame, L["Send"], "blue", {70, 20}, nil, false,
	L["Send archived logs to raid members"],
	L["GRA must be installed to receive data."])
sendBtn:SetPoint("LEFT", archivedDropDownMenu, "RIGHT", 5, 0)
sendBtn:Hide()
sendBtn:SetScript("OnClick", function()
	local confirm = GRA:CreateConfirmPopup(archivedLogsFrame, 180, L["Send archived logs data to raid/party members?"], function()

	end, true)
	confirm:SetPoint("CENTER")
end)
-- disabled while sending
sendBtn:SetScript("OnUpdate", function()
	sendBtn:SetEnabled(IsInGroup(LE_PARTY_CATEGORY_HOME) and not gra.sending)
end)

local deleteBtn = GRA:CreateButton(buttonFrame, L["Delete"], "blue", {70, 20}, nil, false,
L["Delete archived log"],
L["Delete archived raid logs."])
deleteBtn:SetPoint("LEFT", archivedDropDownMenu, "RIGHT", 5, 0)
deleteBtn:SetScript("OnClick", function()
	local text = L["Delete selected raid logs?"]

	local confirm = GRA:CreateConfirmPopup(archivedLogsFrame, 180, gra.colors.firebrick.s .. text, function()
		local selectedDates = GetSelectedDates()
		if #selectedDates == 0 then return end
		_G[GRA_R_Archived][selectedArchiveName] = GRA:RemoveElementsByKeys(_G[GRA_R_Archived][selectedArchiveName], selectedDates)
		GRA:Print(L["Deleted archived logs: "] .. GRA:TableToString(selectedDates))
		-- hide
		UpdateList()
	end, true)
	confirm:SetPoint("CENTER")
end)

local editBtn = GRA:CreateButton(buttonFrame, L["Edit"], "blue", {70, 20}, nil, false)
editBtn:Hide()

-----------------------------------------
-- tab content functions
-----------------------------------------
local function SortByClass(a, b)
	local classA = _G[GRA_R_Roster][a] and GRA:GetIndex(gra.CLASS_ORDER, _G[GRA_R_Roster][a]["class"]) or 99
	local classB = _G[GRA_R_Roster][b] and GRA:GetIndex(gra.CLASS_ORDER, _G[GRA_R_Roster][b]["class"]) or 99
	if classA ~= classB then
		return 	classA < classB
	else
		return a < b
	end
end

-- ShowRaidSummary
summaryTab.func = function(d)
	local t = _G[GRA_R_Archived][selectedArchiveName][d]
	local attendeesString, absenteesString = "", ""

	-- fill table
	local attendees, absentees = GRA:GetAttendeesAndAbsentees(t, true)
	-- sort by class
	table.sort(attendees, function(a, b) return SortByClass(a, b) end)
	table.sort(absentees, function(a, b) return SortByClass(a, b) end)

	for _, n in pairs(attendees) do
		attendeesString = attendeesString .. GRA:GetClassColoredName(n) .. " "
	end
	for _, n in pairs(absentees) do
		absenteesString = absenteesString .. GRA:GetClassColoredName(n) .. " "
	end

	if t["note"] and t["note"] ~= "" then
		noteFrame.text:SetText(gra.colors.accent.s .. L["Note"] .. ": |r" .. GetNote(t["note"]))
	else
		noteFrame.text:SetText(gra.colors.accent.s .. L["Note"] .. ": |r" .. gra.colors.grey.s .. L["Right-click to edit. Characters in [square brackets] will be shown in red color."])
	end
	attendeesFrame.text:SetText(gra.colors.accent.s .. L["Attendees"] .. "(" .. GRA:Getn(attendees) .. "): " .. attendeesString)
	absenteesFrame.text:SetText(gra.colors.accent.s .. L["Absentees"] .. "(" .. GRA:Getn(absentees) .. "): " .. absenteesString)

	wipe(attendees)
	wipe(absentees)

	-- bosses (buttons are pooled, REVIEW.md M22)
	bossesFrame.scrollFrame:Reset()
	local last, n = nil, 0
	for _, boss in pairs(t["bosses"]) do
		local b = bossPool:Acquire()
		b:SetBoss(boss)
		b:SetPoint("LEFT", 5, 0)
		b:SetPoint("RIGHT", -5, 0)

		if last then
			b:SetPoint("TOP", last, "BOTTOM", 0, -5)
		else
			b:SetPoint("TOP")
		end
		last = b
		n = n + 1
	end
	bossesFrame.scrollFrame:SetContentHeight(n * 41 - 5) -- buttons are 36 high, 5 apart

	if bossesFrame.scrollRequired then
		bossesFrame.scrollFrame:SetScrollClamped(math.huge)
		bossesFrame.scrollRequired = false
	end
end

-- ShowRaidAttendances
attendancesTab.func = function(d)
	GRA:ShowAttendanceEditor(d)
end

-----------------------------------------
-- load date list
-----------------------------------------
-- multi-selection with Shift and Ctrl; b.date and b.index are set by LoadDateList
local function DateButton_OnClick(self)
	if IsShiftKeyDown() then
		if selected then
			-- print("selected: " .. selected .. " current:" .. self.index)
			for i = 1, #sortedDates do
				if selected < self.index then -- ... selected ... clicked ...
					if  i < selected or i > self.index then
						dates[sortedDates[i]]:Deselect()
					else
						dates[sortedDates[i]]:Select()
					end
				elseif selected > self.index then -- ... clicked ... selected ...
					if  i > selected or i < self.index then
						dates[sortedDates[i]]:Deselect()
					else
						dates[sortedDates[i]]:Select()
					end
				else -- ... clicked(selected) ...
					if  i ~= self.index then
						dates[sortedDates[i]]:Deselect()
					end
				end
			end
		end
	elseif IsControlKeyDown() then
		if self.isSelected then
			self:Deselect()
		else
			self:Select()
		end
	else
		selected = self.index
		for i = 1, #sortedDates do
			if dates[sortedDates[i]].index ~= selected then
				dates[sortedDates[i]]:Deselect()
			end
		end
		
		ShowTab("summary", self.date)
		UpdateTitleText(self.date)
	end
end

-- date buttons are pooled (REVIEW.md M22); UpdateList gives them all back, so each archive gets its
-- own buttons and no selection carries over to another archive (REVIEW.md M19)
local datePool = listFrame.scrollFrame:CreatePool(function(content)
	local b = GRA:CreateListButton(content, " ", "transparent-light", {content:GetWidth(), gra.size.height-4})
	-- highlight selected, dehighlight others
	b:HookScript("OnClick", DateButton_OnClick)
	return b
end, function(b)
	b:Deselect()
	b.date, b.index = nil, nil
end)

local function LoadDateList()
	GRA:Debug("|cffFFC0CBLoading date list...|r ")

	local archive = _G[GRA_R_Archived][selectedArchiveName]
	for d, t in pairs(archive) do
		table.insert(sortedDates, d)
	end
	table.sort(sortedDates, function(a, b) return a < b end)

	for i = 1, #sortedDates do
		local d = sortedDates[i]
		if not dates[d] then
			local note = archive[d]["note"] and (" " .. GetNote(archive[d]["note"])) or ""
			local b = datePool:Acquire()
			b:SetWidth(listFrame.scrollFrame.content:GetWidth())
			b:SetText(GRA:FormatDate(d) .. note)
			b:Deselect()
			b.date = d
			dates[d] = b
			listFrame.scrollFrame:SetWidgetAutoWidth(b)
		end
		-- update index, used for multi-selection
		dates[d].index = i
	end

	-- set point
	local last = nil
	for _, d in pairs(sortedDates) do
		dates[d]:ClearAllPoints()
		if last then
			dates[d]:SetPoint("TOP", last, "BOTTOM", 0, 1)
		else
			dates[d]:SetPoint("TOPLEFT")
		end
		dates[d]:Show()
		last = dates[d]
	end
	-- buttons are (height - 4) high and overlap by 1 (REVIEW.md M23: no measuring)
	listFrame.scrollFrame:SetContentHeight(#sortedDates * (gra.size.height - 5) + 1)
end

local function PrepareRaidLogs()
	wipe(sortedDates)
	if not selectedArchiveName or GRA:Getn(_G[GRA_R_Archived][selectedArchiveName]) == 0 then
		GRA:CreateMask(archivedLogsFrame, L["No archived log"], {-1, 1, 1, -1})
		titleText:SetText("")
		noteFrame.text:SetText("")
		attendeesFrame.text:SetText("")
		absenteesFrame.text:SetText("")

		bossesFrame.scrollFrame:Reset()
		attendanceEditor.scrollFrame:Reset()

	else
		if archivedLogsFrame.mask then archivedLogsFrame.mask:Hide() end
		LoadDateList()
		-- show last log by default
		local dateToShow = sortedDates[#sortedDates]
		GRA:Debug("|cffFFC0CBShowing log: |r" .. (dateToShow or "nil"))
		if dates[dateToShow] then
			dates[dateToShow]:Click() -- highlight this date button and load its content
			-- scroll list
			C_Timer.After(.1, function()
				if not dates[dateToShow] then return end
				if dates[dateToShow].index > 23 then
					listFrame.scrollFrame:SetVerticalScroll((gra.size.height-5) * (dates[dateToShow].index - 23))
				else
					listFrame.scrollFrame:SetVerticalScroll(0)
				end
			end)
		end
	end
end

-- update list and scroll
UpdateList = function()
	listFrame.scrollFrame:Reset() -- date buttons go back to datePool
	wipe(dates)
	selected = nil
	PrepareRaidLogs()
end

local init, updateRequired = false, nil
archivedLogsFrame:SetScript("OnShow", function()
	LPP:PixelPerfectPoint(gra.mainFrame)
	gra.mainFrame:SetWidth(GRA:GetFrameSize("archivedLogs") or gra.size.archivedLogsFrame[1])

	-- TODO: move it!
	local items = {}
	for archiveName, archiveTable in pairs(_G[GRA_R_Archived]) do
		if not selectedArchiveName then selectedArchiveName = archiveName end
		tinsert(items, {
            ["text"] = archiveName,
			["onClick"] = function()
				selectedArchiveName = archiveName
				UpdateList()
            end,
        })
	end
	archivedDropDownMenu:SetItems(items)
	archivedDropDownMenu:SetSelected(selectedArchiveName)

	if updateRequired then
		init = true
		UpdateList()
		updateRequired = nil
	end

	if not init then
		init = true
		UpdateList()
	end
end)

GRA:RegisterEvent("GRA_LOGS_ACV", "ArchivedLogsFrame_RaidLogsArchived", function(dates, archivedTo)
	if archivedTo == archivedDropDownMenu.selected then
		if archivedLogsFrame:IsVisible() then
			UpdateList()
		else
			updateRequired = true
		end
	end
end)

-----------------------------------------
-- permission
-----------------------------------------
-- GRA:RegisterEvent("GRA_PERMISSION", "ArchivedLogsFrame_CheckPermissions", function(isAdmin)
-- 	if isAdmin then
-- 		sendBtn:Show()
-- 		deleteBtn:SetPoint("LEFT", sendBtn, "RIGHT", 5, 0)
-- 		editBtn:SetPoint("LEFT", deleteBtn, "RIGHT", 5, 0)
-- 		exportBtn:Show()

-- 		-- current tab = details
-- 		if GRA:Getn(dates) ~= 0 and currentTab == "details" then
-- 			ShowTab("details", sortedDates[selected])
-- 		end
-- 	end
-- end)

-- window size (retail fix-up): the view stretches with the main window
gra.resizeViews["archivedLogs"] = {
	frame = archivedLogsFrame,
	minWidth = function() return gra.size.archivedLogsFrame[1] end,
	onResized = function(width)
		GRA:SetFrameSize("archivedLogs", width > gra.size.archivedLogsFrame[1] and width or nil)
	end,
	onReset = function() gra.mainFrame:SetWidth(gra.size.archivedLogsFrame[1]) end,
}

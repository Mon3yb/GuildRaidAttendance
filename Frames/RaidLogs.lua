local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

local dates, sortedDates, details = {}, {}, {}
local selected = 1

-- only dates whose log still exists (REVIEW.md M19), oldest first
local function GetSelectedDates()
	local selectedDates = {}
	for d, b in pairs(dates) do
		if b.isSelected and _G[GRA_R_RaidLogs][d] then
			table.insert(selectedDates, d)
		end
	end
	table.sort(selectedDates)
	return selectedDates
end

-----------------------------------------
-- raid logs frame
-----------------------------------------
local raidLogsFrame = CreateFrame("Frame", "GRA_RaidLogsFrame", gra.mainFrame)
raidLogsFrame:SetPoint("TOPLEFT", gra.mainFrame, 8, -30)
raidLogsFrame:SetPoint("BOTTOMRIGHT", gra.mainFrame, -8, 29)
raidLogsFrame:Hide()
gra.raidLogsFrame = raidLogsFrame

-----------------------------------------
-- title
-----------------------------------------
local titleFrame = CreateFrame("Frame", nil, raidLogsFrame)
titleFrame:SetPoint("TOPLEFT")
titleFrame:SetPoint("BOTTOMRIGHT", raidLogsFrame, "TOPRIGHT", 0, -16)

local titleText = titleFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
titleText:SetPoint("LEFT", 5, 0)
local function UpdateTitleText(d)
	titleText:SetText(gra.colors.chartreuse.s .. L["Raids: "] .. "|r" .. GRA:Getn(_G[GRA_R_RaidLogs])
		.. "    |cff80FF00" .. L["Current: "] .. "|r" .. GRA:FormatDate(d)
		.. "    |cff80FF00" .. L["Raid Hours"] .. ":|r " .. GRA:GetRaidStartTime(d) .. " - " ..  GRA:GetRaidEndTime(d))
end

-----------------------------------------
-- button frame
-----------------------------------------
local buttonFrame = CreateFrame("Frame", nil, raidLogsFrame)
buttonFrame:SetPoint("TOPLEFT", raidLogsFrame, "BOTTOMLEFT", 0, 20)
buttonFrame:SetPoint("BOTTOMRIGHT")

-----------------------------------------
-- date list
-----------------------------------------
local listFrame = CreateFrame("Frame", nil, raidLogsFrame, "BackdropTemplate")
GRA:StylizeFrame(listFrame, {.5, .5, .5, .1})
listFrame:SetPoint("TOPLEFT", 0, -16)
listFrame:SetPoint("BOTTOMRIGHT", raidLogsFrame, "BOTTOMLEFT", 170, 24)
-- listFrame:SetPoint("TOPRIGHT", raidLogsFrame, "TOPLEFT", 100, 0)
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
	if not d or not _G[GRA_R_RaidLogs][d] then return end -- the log is gone (REVIEW.md M19)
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
tabButtons["attendances"]:Hide() -- admins only
tabButtons["attendances"]:SetScript("OnClick", function(self)
	ShowTab("attendances", sortedDates[selected])
end)

tabButtons["summary"] = GRA:CreateButton(titleFrame, L["Summary"], "red-hover", {70, 17})
tabButtons["summary"]:SetPoint("BOTTOMRIGHT", 0, -1)
tabButtons["summary"]:SetScript("OnClick", function(self)
	ShowTab("summary", sortedDates[selected])
end)

-----------------------------------------
-- summary
-----------------------------------------
local summaryTab = CreateFrame("Frame", "GRA_RaidLogsFrame_Summary", raidLogsFrame, "BackdropTemplate")
tabs["summary"] = summaryTab
GRA:StylizeFrame(summaryTab, {.5, .5, .5, .1})
summaryTab:SetPoint("TOPLEFT", listFrame, "TOPRIGHT", 5, 0)
summaryTab:SetPoint("BOTTOMRIGHT", 0, 24)

local noteFrame = CreateFrame("Frame", nil, summaryTab, "BackdropTemplate")
GRA:StylizeFrame(noteFrame, {0, 0, 0, 0})
noteFrame:SetPoint("TOPLEFT")
noteFrame:SetPoint("RIGHT")
noteFrame:SetHeight(36)
noteFrame:SetScript("OnMouseUp", function(self, button)
	local log = sortedDates[selected] and _G[GRA_R_RaidLogs][sortedDates[selected]]
	if gra.isAdmin and button == "RightButton" and log then
		noteFrame.editBox:SetText(log["note"] or "")
		noteFrame.editBox:Show()
	end
end)

noteFrame.text = noteFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
noteFrame.text:SetPoint("TOPLEFT", 5, -5)
noteFrame.text:SetPoint("TOPRIGHT", -5, -5)
noteFrame.text:SetSpacing(3)
noteFrame.text:SetWordWrap(true)
noteFrame.text:SetMaxLines(2)
noteFrame.text:SetJustifyH("LEFT")
noteFrame.text:SetJustifyV("TOP")

local function GetNote(d)
	local note = _G[GRA_R_RaidLogs][d]["note"] or ""
	note = string.gsub(note, "%[", gra.colors.firebrick.s)
	note = string.gsub(note, "%]", "|r")
	return note
end

noteFrame.editBox = GRA:CreateEditBox(noteFrame)
noteFrame.editBox:SetAllPoints(noteFrame)
noteFrame.editBox:Hide()
noteFrame.editBox:SetAutoFocus(true)
noteFrame.editBox:SetMultiLine(true)
noteFrame.editBox:SetMaxLetters(200)
noteFrame.editBox:SetTextInsets(5, 5, 5, 5)
noteFrame.editBox:SetScript("OnHide", function(self) self:Hide() end)
noteFrame.editBox:SetScript("OnEscapePressed", function(self) self:Hide()end)
noteFrame.editBox:SetScript("OnEnterPressed", function(self)
	local d = sortedDates[selected]
	if not d or not _G[GRA_R_RaidLogs][d] or not dates[d] then self:Hide() return end -- the log is gone
	local note = self:GetText()
	if note == "" then
		_G[GRA_R_RaidLogs][d]["note"] = nil
		noteFrame.text:SetText(gra.colors.chartreuse.s .. L["Note"] .. ": |r" .. gra.colors.grey.s .. L["Right-click to edit. Characters in [square brackets] will be shown in red color."])
		dates[d]:SetText(GRA:FormatDate(d))
	else
		_G[GRA_R_RaidLogs][d]["note"] = note
		noteFrame.text:SetText(gra.colors.chartreuse.s .. L["Note"] .. ": |r" .. GetNote(d))
		dates[d]:SetText(GRA:FormatDate(d) .. " " .. GetNote(d))
	end
	self:Hide()
end)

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

local addBossBtn = GRA:CreateButton(summaryTab, L["Add Boss"], "blue", {70, 20})
addBossBtn:SetPoint("BOTTOMRIGHT", buttonFrame)
addBossBtn:Hide()
addBossBtn:SetEnabled(false)
addBossBtn:SetScript("OnClick", function()
	-- test
	-- table.insert(_G[GRA_R_RaidLogs][sortedDates[selected]]["bosses"], {"bossName", 15, 300, 1556281938, 1556285462, 10, {{1-1,1-2,1-3,1-4,1-5}, {2-1,2-2,2-3,2-4,2-5}}})
end)

local exportBtn = GRA:CreateButton(summaryTab, L["Export CSV"], "blue", {70, 20})
exportBtn:SetPoint("RIGHT", addBossBtn, "LEFT", -5, 0)
exportBtn:Hide()
exportBtn:SetScript("OnClick", function()
	GRA:ShowExportFrame(sortedDates[selected])
end)

-----------------------------------------
-- attendances
-----------------------------------------
local attendancesTab = CreateFrame("Frame", "GRA_RaidLogsFrame_Attendance", raidLogsFrame, "BackdropTemplate")
tabs["attendances"] = attendancesTab
GRA:StylizeFrame(attendancesTab, {.5, .5, .5, .1})
attendancesTab:SetPoint("TOPLEFT", listFrame, "TOPRIGHT", 5, 0)
attendancesTab:SetPoint("BOTTOMRIGHT", 0, 24)
attendancesTab:Hide()
-- attendance editor
local attendanceEditor = GRA:CreateAttendanceEditor(attendancesTab)
attendanceEditor:SetAllPoints(attendancesTab)
-- the user picked another date but chose to keep the editor's unsaved changes: select the edited date again
attendanceEditor.onKeepEditing = function(keptDate)
	if not dates[keptDate] then return end
	selected = dates[keptDate].index
	for _, d in pairs(sortedDates) do
		if d == keptDate then
			dates[d]:Select()
		else
			dates[d]:Deselect()
		end
	end
	UpdateTitleText(keptDate)
end
attendanceEditor.discardBtn:SetPoint("BOTTOMRIGHT", buttonFrame)
attendanceEditor.saveBtn:SetPoint("RIGHT", attendanceEditor.discardBtn, "LEFT", -5, 0)

-----------------------------------------
-- buttonFrame buttons
-----------------------------------------
local sendToRaidBtn = GRA:CreateButton(buttonFrame, L["Send"], "blue", {70, 20}, nil, false,
	L["Send selected logs to raid members"],
	L["GRA must be installed to receive data."],
	L["Pick the parts: raid logs, attendance rates, roster, raid settings."],
	L["Select multiple logs with the Ctrl and Shift keys."])
sendToRaidBtn:SetPoint("BOTTOMLEFT")
sendToRaidBtn:Hide()
sendToRaidBtn:SetScript("OnClick", function()
	-- retail fix-up (REVIEW.md H7): selectable share; logs no longer carry the roster
	GRA:ShowSharePicker(raidLogsFrame, GetSelectedDates(), {logs = true, rates = true})
end)
-- disabled while sending
sendToRaidBtn:SetScript("OnUpdate", function()
	sendToRaidBtn:SetEnabled(IsInGroup(LE_PARTY_CATEGORY_HOME) and not gra.sending)
end)

local newRaidLogBtn = GRA:CreateButton(buttonFrame, L["New"], "blue", {70, 20}, nil, false,
	L["Create a new raid log"], L["After creating it, you can manually edit attendance."])
newRaidLogBtn:SetPoint("LEFT", sendToRaidBtn, "RIGHT", 5, 0)
newRaidLogBtn:Hide()
newRaidLogBtn:SetScript("OnClick", function()
	GRA:NewRaidLog(newRaidLogBtn)
end)

local deleteRaidLogBtn = GRA:CreateButton(buttonFrame, L["Delete"], "blue", {70, 20}, nil, false,
	L["Delete raid log"],
	L["Delete selected raid logs."],
	L["Select multiple logs with the Ctrl and Shift keys."])
deleteRaidLogBtn:SetScript("OnClick", function()
	local text = L["Delete selected raid logs?"]
	if gra.isAdmin then
		text = text .. "\n|cffFFFFFF" .. L["This will affect attendance rate!"]
	end
	local confirm = GRA:CreateConfirmPopup(raidLogsFrame, 180, gra.colors.firebrick.s .. text, function()
		local selectedDates = GetSelectedDates()
		if #selectedDates == 0 then return end
		_G[GRA_R_RaidLogs] = GRA:RemoveElementsByKeys(_G[GRA_R_RaidLogs], selectedDates)
		GRA:Print(L["Deleted raid logs: "] .. GRA:TableToString(selectedDates))
		GRA:FireEvent("GRA_LOGS_DEL", selectedDates)
	end, true)
	confirm:SetPoint("CENTER")

	if GRA_RaidLogsEditFrame then GRA_RaidLogsEditFrame:Hide() end
	if GRA_RaidLogsArchiveFrame then GRA_RaidLogsArchiveFrame:Hide() end
end)

local editRaidLogBtn = GRA:CreateButton(buttonFrame, L["Edit"], "blue", {70, 20}, nil, false,
	L["Edit raid log"],
	L["Edit raid hours and notes of selected raid logs."],
	L["Select multiple logs with the Ctrl and Shift keys."])
editRaidLogBtn:SetPoint("LEFT", deleteRaidLogBtn, "RIGHT", 5, 0)
editRaidLogBtn:Hide()
editRaidLogBtn:SetScript("OnClick", function()
	local selectedDates = GetSelectedDates()
	GRA:ShowRaidLogsEditFrame(editRaidLogBtn, selectedDates)
end)

local archiveRaidLogBtn = GRA:CreateButton(buttonFrame, L["Archive"], "blue", {70, 20}, nil, false,
	L["Archive raid log"],
	L["Archive selected raid logs."],
	L["Archived logs will not be used for AR calculation and will be read-only (for now)."],
	L["Select multiple logs with the Ctrl and Shift keys."])
archiveRaidLogBtn:SetPoint("LEFT", editRaidLogBtn, "RIGHT", 5, 0)
archiveRaidLogBtn:Hide()
archiveRaidLogBtn:SetScript("OnClick", function()
	GRA:ShowRaidLogsArchiveFrame(archiveRaidLogBtn, GetSelectedDates())
end)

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
	local t = _G[GRA_R_RaidLogs][d]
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
		noteFrame.text:SetText(gra.colors.chartreuse.s .. L["Note"] .. ": |r" .. GetNote(d))
	else
		noteFrame.text:SetText(gra.colors.chartreuse.s .. L["Note"] .. ": |r" .. gra.colors.grey.s .. L["Right-click to edit. Characters in [square brackets] will be shown in red color."])
	end
	attendeesFrame.text:SetText(gra.colors.chartreuse.s .. L["Attendees"] .. "(" .. GRA:Getn(attendees) .. "): " .. attendeesString)
	absenteesFrame.text:SetText(gra.colors.chartreuse.s .. L["Absentees"] .. "(" .. GRA:Getn(absentees) .. "): " .. absenteesString)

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
	GRA:ShowAttendanceEditor(attendancesTab, d)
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

-- date buttons are pooled (REVIEW.md M22)
local datePool = listFrame.scrollFrame:CreatePool(function(content)
	local b = GRA:CreateListButton(content, " ", "transparent-light", {content:GetWidth(), gra.size.height-4})
	-- highlight selected, dehighlight others
	b:HookScript("OnClick", DateButton_OnClick)
	return b
end, function(b)
	b:Deselect()
	b.date, b.index = nil, nil
end)

-- drop the buttons of logs that no longer exist: deleted, archived or /gra testlogs clear (REVIEW.md M19)
local function PruneDateList()
	for d, b in pairs(dates) do
		if not _G[GRA_R_RaidLogs][d] then
			dates[d] = nil
			datePool:Release(b)
		end
	end
end

local function LoadDateList()
	GRA:Debug("|cffFFC0CBLoading date list...|r ")

	for d, t in pairs(_G[GRA_R_RaidLogs]) do
		table.insert(sortedDates, d)
	end
	table.sort(sortedDates, function(a, b) return a < b end)

	for i = 1, #sortedDates do
		local d = sortedDates[i]
		if not dates[d] then
			local note = _G[GRA_R_RaidLogs][d]["note"] and (" " .. GetNote(d)) or ""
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
	PruneDateList()
	if GRA:Getn(_G[GRA_R_RaidLogs]) == 0 then
		GRA:CreateMask(raidLogsFrame, L["No raid log"], {-1, 1, 1, -1})
		titleText:SetText("")
		noteFrame.text:SetText("")
		attendeesFrame.text:SetText("")
		absenteesFrame.text:SetText("")

		bossesFrame.scrollFrame:Reset()
		attendanceEditor.scrollFrame:Reset()
		listFrame.scrollFrame:ResetHeight()

		newRaidLogBtn:SetFrameLevel(127)
	else
		if raidLogsFrame.mask then raidLogsFrame.mask:Hide() end
		newRaidLogBtn:SetFrameLevel(4)
		LoadDateList()
		-- if not sortedDates[selected] then selected = #sortedDates end
	end
end

-- update list and scroll
local function UpdateList(dateToShow)
	listFrame.scrollFrame:ResetScroll()
	PrepareRaidLogs()
	-- show last log by default
	if not dateToShow then dateToShow = sortedDates[#sortedDates] end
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

-- updateRequired: the date to show when the frame is shown again
-- listDirty: logs were added while hidden, so the date list must be rebuilt (REVIEW.md M18)
local init, updateRequired, listDirty = false, nil, false
raidLogsFrame:SetScript("OnShow", function()
	LPP:PixelPerfectPoint(gra.mainFrame)
	gra.mainFrame:SetWidth(GRA:GetFrameSize("raidLogs") or gra.size.raidLogsFrame[1])

	if listDirty then
		init = true
		UpdateList(updateRequired)
		updateRequired, listDirty = nil, false
	elseif updateRequired then
		init = true
		if sortedDates[selected] == updateRequired then -- 需要刷新的日期与当前显示的日期相同，仅更新当前tab
			ShowTab(currentTab, updateRequired)
		else -- 否则重新加载list并显示
			UpdateList(updateRequired)
		end
		updateRequired = nil
	end

	if not init then
		init = true
		UpdateList()
	end
end)

-----------------------------------------
-- events
-----------------------------------------
GRA:RegisterEvent("GRA_ROSTER", "RaidLogsFrame_RosterUpdate", function()
	if raidLogsFrame:IsVisible() then
		ShowTab(currentTab)
	else
		updateRequired = sortedDates[selected]
	end
end)

-- open a day's raid log (double-click on the sheet). Admins get the Attendances tab scrolled to the member;
-- unsaved editor changes on another day still ask first (then the member is not focused).
function GRA:ShowRaidLog(d, name)
	if not d or not _G[GRA_R_RaidLogs][d] then return end
	GRA:ShowRaidLogsTab()
	init = true
	updateRequired, listDirty = nil, false
	UpdateList(d) -- selects d and shows its summary
	if not (gra.isAdmin and tabButtons["attendances"]:IsShown()) then return end
	ShowTab("attendances", d)
	if attendanceEditor.dateString == d then
		attendanceEditor:FocusMember(name)
	end
end

-- retail fix-up: reload the list after fake test logs were added/removed
function GRA:ReloadRaidLogsList()
	updateRequired, listDirty = nil, false
	if raidLogsFrame:IsVisible() then
		UpdateList()
	else
		init = false
	end
end

-- Comm.lua prints what was taken over
GRA:RegisterEvent("GRA_LOGS_DONE", "RaidLogsFrame_LogsReceived", function(count, dateStrings)
	-- show last of received dates
	if raidLogsFrame:IsVisible() then
		UpdateList(dateStrings[#dateStrings])
	else
		updateRequired = dateStrings[#dateStrings]
		listDirty = true
	end
end)

-- show updated log
-- an attendance editor with unsaved changes is not rebuilt (GRA:ShowAttendanceEditor keeps it, REVIEW.md H6)
GRA:RegisterEvent("GRA_RAIDLOGS", "RaidLogsFrame_RaidLogsUpdated", function(d)
	if raidLogsFrame:IsVisible() then
		if not dates[d] then -- 需要刷新的日期未创建
			UpdateList(d)
		elseif sortedDates[selected] == d then -- 已创建 并 需要刷新的日期与当前显示的日期相同
			ShowTab(currentTab, d)
		else -- 已创建 并 当前显示其他日期log
			updateRequired = d
		end
	else
		if not dates[d] then listDirty = true end
		updateRequired = d
	end
end)

local function RaidLogsDeletedOrArchived(deletedDates)
	-- UpdateList drops the buttons of the removed logs (PruneDateList) and shows the last log
	UpdateList()

	if GRA:TContains(deletedDates, gra.trackingDate) then
		GRA:StopTracking(true)
	end
end
GRA:RegisterEvent("GRA_LOGS_DEL", "RaidLogsFrame_RaidLogsDeleted", RaidLogsDeletedOrArchived)
GRA:RegisterEvent("GRA_LOGS_ACV", "RaidLogsFrame_RaidLogsArchived", RaidLogsDeletedOrArchived)

GRA:RegisterEvent("GRA_RH_UPDATE", "RaidLogsFrame_RaidHoursUpdate", function(d)
	if d == sortedDates[selected] then
		UpdateTitleText(sortedDates[selected])
		if currentTab == "attendances" then
			ShowTab(currentTab, d)
		end
	end
end)

GRA:RegisterEvent("GRA_RN_UPDATE", "RaidLogsFrame_RaidNoteUpdate", function(d)
	if not dates[d] or not _G[GRA_R_RaidLogs][d] then return end
	-- update date list buttons
	dates[d]:SetText(GRA:FormatDate(d) .. " " .. GetNote(d))

	-- if current then update
	if d == sortedDates[selected] then
		if currentTab == "summary" then
			noteFrame.text:SetText(gra.colors.chartreuse.s .. L["Note"] .. ": |r" .. GetNote(d))
		end
	end
end)

-- bosses
local function Bosses_Refresh(d)
	if sortedDates[selected] == d and currentTab == "summary" then
		if raidLogsFrame:IsVisible() then
			ShowTab("summary", d)
		else
			updateRequired = d
		end
	end
end

local function Bosses_RefreshAndScroll(d)
	bossesFrame.scrollRequired = true
	Bosses_Refresh(d)
end

GRA:RegisterEvent("GRA_BOSS", "RaidLogsFrame_BossesRefresh", Bosses_RefreshAndScroll)
GRA:RegisterEvent("GRA_BOSS_MODIFY", "RaidLogsFrame_BossesRefresh", Bosses_Refresh) -- TODO:

-----------------------------------------
-- permission
-----------------------------------------
GRA:RegisterEvent("GRA_PERMISSION", "RaidLogsFrame_CheckPermissions", function(isAdmin)
	if isAdmin then
		sendToRaidBtn:Show()
		newRaidLogBtn:Show()
		deleteRaidLogBtn:SetPoint("LEFT", newRaidLogBtn, "RIGHT", 5, 0)
		editRaidLogBtn:Show()
		archiveRaidLogBtn:Show()

		exportBtn:Show()
		addBossBtn:Show()
		tabButtons["attendances"]:ClearAllPoints()
		tabButtons["attendances"]:SetPoint("BOTTOMRIGHT", 0, -1)
		tabButtons["attendances"]:Show()
		tabButtons["summary"]:ClearAllPoints()
		tabButtons["summary"]:SetPoint("RIGHT", tabButtons["attendances"], "LEFT", 1, 0)
	else
		deleteRaidLogBtn:SetPoint("BOTTOMLEFT")
	end
end)

if GRA:Debug() then
	-- GRA:StylizeFrame(raidLogsFrame, {0, 0, 0, 0}, {0, 0, 0, 1})
	-- GRA:StylizeFrame(titleFrame, {0, .5, 0, .1}, {0, 0, 0, 1})
	-- GRA:StylizeFrame(buttonFrame, {0, .5, 0, .1}, {0, 0, 0, 1})
end

-----------------------------------------
-- resize
-----------------------------------------
function raidLogsFrame:Resize()
	raidLogsFrame:ClearAllPoints()
	raidLogsFrame:SetPoint("TOPLEFT", gra.mainFrame, 8, gra.size.raidLogsFrame[1])
	raidLogsFrame:SetPoint("TOPRIGHT", gra.mainFrame, -8, gra.size.raidLogsFrame[1])
	raidLogsFrame:SetHeight(gra.size.raidLogsFrame[2])
	titleFrame:SetPoint("BOTTOMRIGHT", raidLogsFrame, "TOPRIGHT", 0, 3-gra.size.height)
	-- buttons
	sendToRaidBtn:SetSize(unpack(gra.size.button_main))
	newRaidLogBtn:SetSize(unpack(gra.size.button_main))
	deleteRaidLogBtn:SetSize(unpack(gra.size.button_main))
	-- list
	listFrame:SetPoint("TOPLEFT", 0, gra.size.raidLogsFrame_list[1])
	listFrame:SetPoint("BOTTOMRIGHT", raidLogsFrame, "BOTTOMLEFT", gra.size.raidLogsFrame_list[3], gra.size.raidLogsFrame_list[2])
	listFrame.scrollFrame:SetScrollStep(gra.size.height-5)
	-- summary
	attendeesFrame:SetHeight(gra.size.height+32)
	absenteesFrame:SetHeight(gra.size.height+31)
	attendeesFrame.text:SetSpacing(gra.size.fontSize-9)
	absenteesFrame.text:SetSpacing(gra.size.fontSize-9)
	-- details
	-- detailsFrame:SetPoint("BOTTOMRIGHT", 0, gra.size.raidLogsFrame_list[2])
	-- detailsFrame.scrollFrame:SetScrollStep(gra.size.height+5)
end

-- window size (retail fix-up): the view stretches with the main window
gra.resizeViews["raidLogs"] = {
	frame = raidLogsFrame,
	minWidth = function() return gra.size.raidLogsFrame[1] end,
	onResized = function(width)
		GRA:SetFrameSize("raidLogs", width > gra.size.raidLogsFrame[1] and width or nil)
	end,
	onReset = function() gra.mainFrame:SetWidth(gra.size.raidLogsFrame[1]) end,
}

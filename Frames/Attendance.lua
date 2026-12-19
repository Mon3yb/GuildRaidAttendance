local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")
local LSSB = LibStub:GetLibrary("LibSmoothStatusBar-1.0")

local ShowAR, CalcAR
-- local tooltip = GRA:CreateTooltip("GRA_AttendanceSheetTooltip")
-----------------------------------------
-- attendance frame
-----------------------------------------
local attendanceFrame = CreateFrame("Frame", "GRA_AttendanceFrame", gra.mainFrame)
attendanceFrame:SetPoint("TOPLEFT", gra.mainFrame, 8, -30)
attendanceFrame:SetPoint("BOTTOMRIGHT", gra.mainFrame, -8, 27)
attendanceFrame:Hide()
gra.attendanceFrame = attendanceFrame

-- attendanceFrame.loaded = 0 -- debug
local loaded = {}
local function GetRow(name)
	for _, row in pairs(loaded) do
		if row.name == name then
			return row
		end
	end
end

-----------------------------------------
-- sheet
-----------------------------------------
GRA:CreateScrollFrame(attendanceFrame, -25, 20, {0, 0, 0, 0})
attendanceFrame.scrollFrame:SetScrollStep(19)

-----------------------------------------
-- status frame
-----------------------------------------
local statusFrame = CreateFrame("Frame", nil, attendanceFrame)
statusFrame:SetPoint("TOPLEFT", attendanceFrame.scrollFrame, "BOTTOMLEFT")
statusFrame:SetPoint("BOTTOMRIGHT", attendanceFrame)
statusFrame:EnableMouse(true)
statusFrame:SetFrameLevel(7)

local membersText = statusFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
membersText:SetPoint("LEFT", 2, 0)

local tankIcon = GRA:GetRoleIconMarkup("TANK")
local healerIcon = GRA:GetRoleIconMarkup("HEALER")
local dpsIcon = GRA:GetRoleIconMarkup("DPS")
local function UpdateMemberInfo()
	local tank, healer, dps, members = 0, 0, 0, 0
	for n, t in pairs(_G[GRA_R_Roster]) do
		if not GRA:IsFormerMember(n) then -- former members (marked as left) aren't counted
			members = members + 1
			if t["role"] == "TANK" then
				tank = tank + 1
			elseif t["role"] == "HEALER" then
				healer = healer + 1
			else -- DPS
				dps = dps + 1
			end
		end
	end
	membersText:SetText("|cff80FF00" .. L["Members: "] .. "|r" .. members .. "   "
		.. tankIcon .. tank .. "  " .. healerIcon .. healer .. "  " .. dpsIcon .. dps)
end

-- roster received
GRA:RegisterEvent("GRA_R_DONE", "AttendanceFrame_RosterReceived", function()
	UpdateMemberInfo()
end)

-----------------------------------------
-- sort
-----------------------------------------
-- keepScroll: a recalculation (ShowAR) re-sorts without jumping to the top (REVIEW.md M22)
local keepScroll = false
local function SetRowPoints()
	local last = nil
	local height = 0
	for i = 1, #loaded do
		loaded[i]:ClearAllPoints()
		if last then
			loaded[i]:SetPoint("TOP", last, "BOTTOM", 0, 1)
			height = height + loaded[i]:GetHeight() - 1
		else
			loaded[i]:SetPoint("TOP")
			height = loaded[i]:GetHeight()
		end
		last = loaded[i]
	end
	-- rows have known heights: set the content height instead of measuring it (REVIEW.md M23)
	attendanceFrame.scrollFrame:SetContentHeight(height)
	if not keepScroll then
		attendanceFrame.scrollFrame:ResetScroll()
	end
end

local SortSheetByName, SortSheetByClass, SortSheetByATT, SortSheetByATT30, SortSheetByATT60, SortSheetByATT90, SortSheetByAR, SortSheetByAR30, SortSheetByAR60, SortSheetByAR90, SortSheetBySR, SortSheetBySO, SortSheetByARS, SortSheetByATTS

-- sort by the given row fields in order ("-field" = ascending, otherwise descending), then by name
local function SortBy(key, ...)
	local fields = {...}
	table.sort(loaded, function(a, b)
		for _, f in ipairs(fields) do
			local asc = f:sub(1, 1) == "-"
			if asc then f = f:sub(2) end
			if a[f] ~= b[f] then
				if asc then return a[f] < b[f] end
				return a[f] > b[f]
			end
		end
		return a.name < b.name
	end)
	SetRowPoints()
	GRA_Variables["sortKey"] = key
end

SortSheetByName = function()
	SortBy("name")
end

SortSheetByClass = function()
	table.sort(loaded, function(a, b)
		if a.class ~= b.class then
			return (GRA:GetIndex(gra.CLASS_ORDER, a.class) or 99) < (GRA:GetIndex(gra.CLASS_ORDER, b.class) or 99)
		elseif a.arLifetime ~= b.arLifetime then
			return a.arLifetime > b.arLifetime
		elseif a.ar30 ~= b.ar30 then
			return a.ar30 > b.ar30
		else
			return a.name < b.name
		end
	end)
	SetRowPoints()
	GRA_Variables["sortKey"] = "class"
end

SortSheetByATT = function() SortBy("att", "attLifetime", "arLifetime", "ar30") end
SortSheetByAR = function() SortBy("ar", "arLifetime", "attLifetime", "ar30") end
SortSheetByATT30 = function() SortBy("att30", "att30", "ar30", "attLifetime", "arLifetime") end
SortSheetByATT60 = function() SortBy("att60", "att60", "ar60", "attLifetime", "arLifetime") end
SortSheetByATT90 = function() SortBy("att90", "att90", "ar90", "attLifetime", "arLifetime") end
SortSheetByAR30 = function() SortBy("ar30", "ar30", "att30", "arLifetime", "attLifetime") end
SortSheetByAR60 = function() SortBy("ar60", "ar60", "att60", "arLifetime", "attLifetime") end
SortSheetByAR90 = function() SortBy("ar90", "ar90", "att90", "arLifetime", "attLifetime") end
SortSheetBySR = function() SortBy("sr", "sitOutRate", "sitOut") end
SortSheetByARS = function() SortBy("arS", "arSeason", "attSeason", "arLifetime", "attLifetime") end
SortSheetByATTS = function() SortBy("attS", "attSeason", "arSeason", "attLifetime", "arLifetime") end
SortSheetBySO = function() SortBy("so", "sitOut", "sitOutRate") end

local sorters = {
	name = SortSheetByName, class = SortSheetByClass,
	att = SortSheetByATT, att30 = SortSheetByATT30, att60 = SortSheetByATT60, att90 = SortSheetByATT90,
	ar = SortSheetByAR, ar30 = SortSheetByAR30, ar60 = SortSheetByAR60, ar90 = SortSheetByAR90,
	sr = SortSheetBySR, so = SortSheetBySO, arS = SortSheetByARS, attS = SortSheetByATTS,
}

local function SortSheet(key)
	-- old EP/GP/DKP sort keys fall back to name
	local fn = sorters[key] or SortSheetByName
	fn()
end

-----------------------------------------
-- class filter
-----------------------------------------
--[=[
local classFilterCBs = {}
classFilterCBs["ALL"] = GRA:CreateCheckButton(statusFrame, L["All"], nil, nil, "GRA_FONT_SMALL")
classFilterCBs["ALL"]:SetScript("OnClick", function(self)
	self:SetChecked(true) -- force check
	for i = 1, 12 do
		classFilterCBs[gra.CLASS_ORDER[i]]:SetChecked(true)
		GRA_Variables["classFilter"][gra.CLASS_ORDER[i]] = true
	end
	-- reload sheet
	GRA:ShowAttendanceSheet()
end)

-- refresh "all classes" CB's state
local function refreshCB_ALL()
	for _, class in pairs(gra.CLASS_ORDER) do
		if not classFilterCBs[class]:GetChecked() then -- unselected class exists
			classFilterCBs["ALL"]:SetChecked(false)
			return
		end
	end
	-- all classes selected
	classFilterCBs["ALL"]:SetChecked(true)
end

local lastCB = nil
for i = 1, 12 do
	local class = gra.CLASS_ORDER[i]
	-- create 12 CBs
	classFilterCBs[class] = GRA:CreateCheckButton(statusFrame, "", nil, function(checked)
		GRA_Variables["classFilter"][class] = checked
		refreshCB_ALL()
		-- reload sheet
		GRA:ShowAttendanceSheet()
	end, nil, GRA:GetLocalizedClassName(class), L["Check to show this class."]) --, L["Check to show this class.\nFrequently clicking will cause high memory usage."])

	-- class color
	classFilterCBs[class]:SetNormalTexture([[Interface\AddOns\GuildRaidAttendance\Media\CheckBox\CheckBox-Normal-]] .. class .. "-16x16")
	classFilterCBs[class]:SetHighlightTexture([[Interface\AddOns\GuildRaidAttendance\Media\CheckBox\CheckBox-Highlight-]] .. class .. "-16x16", "ADD")
	classFilterCBs[class]:SetCheckedTexture([[Interface\AddOns\GuildRaidAttendance\Media\CheckBox\CheckBox-Checked-]] .. class .. "-16x16")

	if lastCB then
		classFilterCBs[class]:SetPoint("LEFT", lastCB, "RIGHT", -3, 0)
	else
		classFilterCBs[class]:SetPoint("LEFT", -1, 0)
	end
	lastCB = classFilterCBs[class]
end

classFilterCBs["ALL"]:SetPoint("LEFT", lastCB, "RIGHT", 10, 0)
]=]

-----------------------------------------
-- refresh button & date picker
-----------------------------------------
-- force refresh
local refreshCD = 10
local refreshBtn = GRA:CreateButton(statusFrame, L["Refresh"], nil, {55, 20}, "GRA_FONT_SMALL")
-- refreshBtn:SetPoint("BOTTOMRIGHT", 0, 1)
refreshBtn:SetFrameLevel(8)
refreshBtn:SetScript("OnClick", function()
	GRA:ShowAttendanceSheet()
	-- re-calc attendance rate
	CalcAR()

	refreshCD = 10
	refreshBtn:SetEnabled(false)
	refreshBtn:SetText(refreshCD)
	local refreshTimer = C_Timer.NewTicker(1, function()
		refreshCD = refreshCD - 1
		refreshBtn:SetText(refreshCD)
		if refreshCD == 0 then
			refreshBtn:SetText(L["Refresh"])
			refreshBtn:SetEnabled(true)
		end
	end, 10)
end)

refreshBtn:RegisterEvent("PLAYER_REGEN_DISABLED")
refreshBtn:RegisterEvent("PLAYER_REGEN_ENABLED")
refreshBtn:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_REGEN_DISABLED" then
		refreshBtn:SetEnabled(false)
	else
		refreshBtn:SetEnabled(true)
	end
end)

-- how many lockout weeks the sheet shows (about 16 date columns)
local function GetSheetWeeks()
	local daysPerWeek = #_G[GRA_R_Config]["raidInfo"]["days"]
	if daysPerWeek <= 1 then return 16
	elseif daysPerWeek == 2 then return 8
	elseif daysPerWeek == 3 then return 5
	elseif daysPerWeek == 4 then return 4
	end
	return 3
end

-- Sheet start date (retail fix-up). Default: the start of the current season, or, if the season is longer than
-- the sheet, as far back as the sheet fits with its last week being the current lockout week. A date picked in
-- the date picker is kept until the next /reload; right-click the date box to go back to the default.
local manualStartDate
function GRA:GetDefaultStartDate()
	local fitStart = GRA:NextDate(GRA:GetLockoutsResetDate(), -7 * (GetSheetWeeks() - 1))
	local seasonStart = GRA:GetSeasonStart()
	if seasonStart and seasonStart > fitStart and seasonStart <= GRA:Date() then
		return seasonStart
	end
	return fitStart
end

function GRA:GetSheetStartDate()
	return manualStartDate or GRA:GetDefaultStartDate()
end

-- d = "YYYYMMDD", or nil for the default
function GRA:SetSheetStartDate(d)
	manualStartDate = d
end

-- date picker
local datePicker = GRA:CreateDatePicker(statusFrame, 70, 20, function(d)
	manualStartDate = d
	GRA:ShowAttendanceSheet()
end)
datePicker:SetPoint("RIGHT", refreshBtn, "LEFT", 1, 0)
datePicker:SetFrameLevel(8)

-- right-click: back to the default start date
datePicker:HookScript("OnMouseUp", function(self, button)
	if button == "RightButton" and manualStartDate then
		manualStartDate = nil
		GRA_Tooltip:Hide()
		datePicker:SetDate(GRA:GetSheetStartDate())
		GRA:ShowAttendanceSheet()
	end
end)
datePicker:HookScript("OnEnter", function(self)
	GRA_Tooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 0, 0)
	GRA_Tooltip:AddLine(L["Start date"])
	GRA_Tooltip:AddLine(L["The first day shown on the sheet. By default the start of the current season, or as far back as the sheet fits, ending with the current week."], 1, 1, 1, true)
	if manualStartDate then
		GRA_Tooltip:AddLine(gra.colors.yellow.s .. L["Picked by you until the next /reload. Right-click to go back to the default."], 1, 1, 1, true)
	end
	GRA_Tooltip:Show()
end)
datePicker:HookScript("OnLeave", function() GRA_Tooltip:Hide() end)

local startDateLabel = statusFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
startDateLabel:SetText(L["Start date"] .. ":")
startDateLabel:SetPoint("RIGHT", datePicker, "LEFT", -4, 0)

-- retail fix-up (H5): former members (marked as left in the roster editor) are hidden by default.
-- The switch is shown only when the roster has former members.
local formerCB = GRA:CreateCheckButton(statusFrame, L["Former members"], nil, function(checked)
	GRA_Variables["showFormerMembers"] = checked
	GRA:ShowAttendanceSheet()
end, "GRA_FONT_SMALL", L["Former members"], L["Show members marked as left in the roster editor."])
formerCB:SetPoint("RIGHT", startDateLabel, "LEFT", -8 - formerCB.label:GetStringWidth(), 0)
formerCB:SetFrameLevel(8)
formerCB:Hide()

local function UpdateFormerSwitch()
	local any = false
	for n, t in pairs(_G[GRA_R_Roster]) do
		if t["left"] then any = true break end
	end
	formerCB:SetChecked(GRA_Variables["showFormerMembers"] and true or false)
	formerCB:SetShown(any)
end

-- retail fix-up (H5): marks a name grid of a member who is not in the guild (orange "!"), or of a
-- former member (grey name); the tooltip says why
local function MarkNameGrid(grid, name)
	local t = _G[GRA_R_Roster][name]
	local left = t and t["left"]
	local flagged = GRA:IsNotInGuild(name)
	grid.graName = name -- grids are reused for other members (REVIEW.md M22)
	if not grid.graMark then
		if not left and not flagged then return end
		grid.graMark = grid:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT")
		grid.graMark:SetPoint("RIGHT", -3, 0)
		grid:HookScript("OnEnter", function(self)
			if not self.graTip then return end
			GRA_Tooltip:SetOwner(self, "ANCHOR_RIGHT", 1, 0)
			GRA_Tooltip:AddLine(GRA:GetClassColoredName(self.graName))
			for _, line in ipairs(self.graTip) do
				GRA_Tooltip:AddLine(line[1], line[2], line[3], line[4], true)
			end
			GRA_Tooltip:Show()
		end)
		grid:HookScript("OnLeave", function() GRA_Tooltip:Hide() end)
	end
	if left then
		grid.graMark:SetText("")
		grid:SetText("|cff909090" .. GRA:GetShortName(name) .. "|r")
		local d = left["date"] and GRA:FormatDate(left["date"]) or "?"
		grid.graTip = {{L["Former member, left on %s."]:format(d), .6, .6, .6}}
		if left["note"] then table.insert(grid.graTip, {left["note"], 1, 1, 1}) end
	elseif flagged then
		grid.graMark:SetText("|cffff8000!|r")
		grid.graTip = {{L["Not in guild: renamed, transferred or left."], 1, .5, 0}}
		if gra.isAdmin then
			table.insert(grid.graTip, {L["Fix it in Config > Roster Editor (Right-Click the member)."], 1, 1, 1})
		end
	else
		grid.graMark:SetText("")
		grid.graTip = nil
	end
end

-----------------------------------------
-- sheet legend
-----------------------------------------
local legendFrame = CreateFrame("Frame", nil, gra.mainFrame.header)
legendFrame:SetSize(29, 8)
legendFrame:SetPoint("BOTTOMRIGHT", gra.mainFrame.header.closeBtn, "BOTTOMLEFT", -1, 0)
legendFrame.tex = legendFrame:CreateTexture()
legendFrame.tex:SetTexture([[Interface\AddOns\GuildRaidAttendance\Media\legend.tga]])
legendFrame.tex:SetPoint("BOTTOMLEFT")

legendFrame:SetScript("OnEnter", function(self)
	GRA_Tooltip:SetOwner(self, "ANCHOR_LEFT", -1, -8)
	GRA_Tooltip:AddLine(L["Legend"])
	GRA_Tooltip:AddDoubleLine("|cff00FF00" .. L["Green"] .. "|r - |cffFFFFFF" .. L["Present"])
	GRA_Tooltip:AddLine("|cffFFFF00" .. L["Yellow"] .. "|r - |cffFFFFFF" .. L["Late Arrival / Early Leave"])
	GRA_Tooltip:AddLine("|cffFF0000" .. L["Red"] .. "|r - |cffFFFFFF" .. L["Absent"])
	GRA_Tooltip:AddLine("|cffFF00FF" .. L["Magenta"] .. "|r - |cffFFFFFF" .. L["On Leave"])
	GRA_Tooltip:Show()
end)

legendFrame:SetScript("OnLeave", function(self)
	GRA_Tooltip:Hide()
end)

-----------------------------------------
-- sheet header frame
-----------------------------------------
local newWidth
local headerFrame = CreateFrame("Frame", nil, attendanceFrame)
headerFrame:SetPoint("TOPLEFT", attendanceFrame)
headerFrame:SetPoint("BOTTOMRIGHT", attendanceFrame.scrollFrame, "TOPRIGHT")
headerFrame:EnableMouse(true)
headerFrame:SetFrameLevel(7)

local nameText = GRA:CreateGrid(headerFrame, 95, L["Name"], nil, false, L["Sort: "], "|cffFFD100" .. L["Left-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by name."] .. "\n|cffFFD100" .. L["Right-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by class."])
nameText:GetFontString():ClearAllPoints()
nameText:GetFontString():SetWidth(90)
nameText:GetFontString():SetPoint("BOTTOMLEFT", 20, 1)
nameText:GetFontString():SetJustifyH("LEFT")
nameText:SetPoint("BOTTOMLEFT", headerFrame)
nameText:RegisterForClicks("LeftButtonUp", "RightButtonUp")
nameText:SetScript("OnClick", function(self, button)
	if button == "LeftButton" then
		SortSheetByName()
		GRA:Print(L["Sort attendance sheet by name."])
	elseif button == "RightButton" then
		SortSheetByClass()
		GRA:Print(L["Sort attendance sheet by class."])
	end
end)

-- attendance rate
local ar30Text = GRA:CreateGrid(headerFrame, 50, "AR 30", nil, false, L["Sort: "], "|cffFFD100" .. L["Left-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance rate (30 days)."] .. "\n|cffFFD100" .. L["Right-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance (30 days)."])
ar30Text:GetFontString():ClearAllPoints()
ar30Text:GetFontString():SetPoint("BOTTOM", 0, 1)
ar30Text:RegisterForClicks("LeftButtonUp", "RightButtonUp")
ar30Text:SetScript("OnClick", function(self, button)
	if button == "LeftButton" then
		SortSheetByAR30()
		GRA:Print(L["Sort attendance sheet by attendance rate (30 days)."])
	elseif button == "RightButton" then
		SortSheetByATT30()
		GRA:Print(L["Sort attendance sheet by attendance (30 days)."])
	end
end)

local ar60Text = GRA:CreateGrid(headerFrame, 50, "AR 60", nil, false, L["Sort: "], "|cffFFD100" .. L["Left-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance rate (60 days)."] .. "\n|cffFFD100" .. L["Right-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance (60 days)."])
ar60Text:GetFontString():ClearAllPoints()
ar60Text:GetFontString():SetPoint("BOTTOM", 0, 1)
ar60Text:RegisterForClicks("LeftButtonUp", "RightButtonUp")
ar60Text:SetScript("OnClick", function(self, button)
	if button == "LeftButton" then
		SortSheetByAR60()
		GRA:Print(L["Sort attendance sheet by attendance rate (60 days)."])
	elseif button == "RightButton" then
		SortSheetByATT60()
		GRA:Print(L["Sort attendance sheet by attendance (60 days)."])
	end
end)

local ar90Text = GRA:CreateGrid(headerFrame, 50, "AR 90", nil, false, L["Sort: "], "|cffFFD100" .. L["Left-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance rate (90 days)."] .. "\n|cffFFD100" .. L["Right-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance (90 days)."])
ar90Text:GetFontString():ClearAllPoints()
ar90Text:GetFontString():SetPoint("BOTTOM", 0, 1)
ar90Text:RegisterForClicks("LeftButtonUp", "RightButtonUp")
ar90Text:SetScript("OnClick", function(self, button)
	if button == "LeftButton" then
		SortSheetByAR90()
		GRA:Print(L["Sort attendance sheet by attendance rate (90 days)."])
	elseif button == "RightButton" then
		SortSheetByATT90()
		GRA:Print(L["Sort attendance sheet by attendance (90 days)."])
	end
end)

local seasonText = GRA:CreateGrid(headerFrame, 50, "Season", nil, false, L["Sort: "], "|cffFFD100" .. L["Left-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance rate (this season)."] .. "\n|cffFFD100" .. L["Right-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance (this season)."])
seasonText:GetFontString():ClearAllPoints()
seasonText:GetFontString():SetPoint("BOTTOM", 0, 1)
seasonText:RegisterForClicks("LeftButtonUp", "RightButtonUp")
seasonText:SetScript("OnClick", function(self, button)
	if button == "LeftButton" then
		SortSheetByARS()
		GRA:Print(L["Sort attendance sheet by attendance rate (this season)."])
	elseif button == "RightButton" then
		SortSheetByATTS()
		GRA:Print(L["Sort attendance sheet by attendance (this season)."])
	end
end)

local arLifetimeText = GRA:CreateGrid(headerFrame, 50, "AR", nil, false, L["Sort: "], "|cffFFD100" .. L["Left-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance rate (lifetime)."] .. "\n|cffFFD100" .. L["Right-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by attendance (lifetime)."])
arLifetimeText:GetFontString():ClearAllPoints()
arLifetimeText:GetFontString():SetPoint("BOTTOM", 0, 1)
arLifetimeText:RegisterForClicks("LeftButtonUp", "RightButtonUp")
arLifetimeText:SetScript("OnClick", function(self, button)
	if button == "LeftButton" then
		SortSheetByAR()
		GRA:Print(L["Sort attendance sheet by attendance rate (lifetime)."])
	elseif button == "RightButton" then
		SortSheetByATT()
		GRA:Print(L["Sort attendance sheet by attendance (lifetime)."])
	end
end)

local sitOutText = GRA:CreateGrid(headerFrame, 50, "SR", nil, false, L["Sort: "], "|cffFFD100" .. L["Left-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by sit-out rate (lifetime)."] .. "\n|cffFFD100" .. L["Right-Click: "] .. "|cffFFFFFF" .. L["Sort attendance sheet by sit-out (lifetime)."])
sitOutText:GetFontString():ClearAllPoints()
sitOutText:GetFontString():SetPoint("BOTTOM", 0, 1)
sitOutText:RegisterForClicks("LeftButtonUp", "RightButtonUp")
sitOutText:SetScript("OnClick", function(self, button)
	if button == "LeftButton" then
		SortSheetBySR()
		GRA:Print(L["Sort attendance sheet by sit-out rate (lifetime)."])
	elseif button == "RightButton" then
		SortSheetBySO()
		GRA:Print(L["Sort attendance sheet by sit-out (lifetime)."])
	end
end)

-- dates
local dateGrids, headerGridsFree = {}, {}
local function CreateDateHeader()
	local days = _G[GRA_R_Config]["raidInfo"]["days"]
	local daysPerWeek = #days
	-- show x weeks in sheet: 1 day 16w, 2 days 8w, 3 days 5w, 4 days 4w, 5-7 days 3w
	local weeks = GetSheetWeeks()

	local firstRaidDay, temp, color = nil, gra.RAID_LOCKOUTS_RESET, nil
	-- calc first raid day after RAID_LOCKOUTS_RESET day
	for i = 1, 7 do
		if GRA:TContains(days, temp) then
			firstRaidDay = temp
			break
		end
		temp = (temp == 7) and 1 or (temp + 1)
	end

	local startDate = GRA:GetSheetStartDate()
	for i = 1, weeks do
		for j = 1, 7 do -- 7 days
			local wday = select(2, GRA:DateToWeekday(startDate))
			if GRA:TContains(days, wday) then -- is a raid day
				-- color first day for every raid lockouts period
				-- one day per week = white
				if daysPerWeek ~= 1 and (wday == gra.RAID_LOCKOUTS_RESET or wday == firstRaidDay) then
					color = gra.colors.firebrick.s
				else
					color = "|cffFFFFFF"
				end
				-- header grids are kept and reused (REVIEW.md M22)
				local g = headerGridsFree[#headerGridsFree]
				if g then
					headerGridsFree[#headerGridsFree] = nil
					g:SetText(color..GRA:FormatDateHeader(startDate))
					g:Show()
				else
					g = GRA:CreateGrid(headerFrame, gra.size.grid_dates, color..GRA:FormatDateHeader(startDate), nil)
					g:GetFontString():ClearAllPoints()
					g:GetFontString():SetPoint("BOTTOM", 0, 1)
				end
				dateGrids[#dateGrids+1] = g
				-- store date(string "20170330"), use it for _G[GRA_R_Roster]["playerName"]["details"]["date"]
				dateGrids[#dateGrids]["date"] = startDate
				if #dateGrids == 1 then -- first
					-- dateGrids[#dateGrids]:SetPoint("LEFT", lastColumn, "RIGHT", -1, 0)
				else
					dateGrids[#dateGrids]:SetPoint("LEFT", dateGrids[#dateGrids-1], "RIGHT", -1, 0)
				end
				color = "|cffFFFFFF"
			end
			startDate = GRA:NextDate(startDate)
		end
	end
end

function GRA:SetColumns()
	if GRA:Getn(_G[GRA_R_Roster]) == 0 then return end
	
	-- set point left, align left
	LPP:PixelPerfectPoint(gra.mainFrame)
	-- re-set mainFrame width
	-- local width = GRA:Round(dateGrids[#dateGrids]:GetRight() - nameText:GetLeft() + 16)
	-- local width2 = 75+(45*3)-3+16+(#dateGrids*30)-#dateGrids
	-- print(width2)
	-- newWidth = 16 + 75 + (#dateGrids * 30) - #dateGrids
	newWidth = 16 + gra.size.grid_name + (#dateGrids * gra.size.grid_dates) - #dateGrids
	if #loaded > 15 then -- space for scroll bar
		newWidth = newWidth + 7
	end

	local lastColumn = nameText

	if GRA_Variables["columns"]["AR_30"] then
		ar30Text:SetPoint("LEFT", lastColumn, "RIGHT", -1, 0)
		ar30Text:Show()
		newWidth = newWidth + gra.size.grid_others - 1
		lastColumn = ar30Text
	else
		ar30Text:Hide()
	end

	if GRA_Variables["columns"]["AR_60"] then
		ar60Text:SetPoint("LEFT", lastColumn, "RIGHT", -1, 0)
		ar60Text:Show()
		newWidth = newWidth + gra.size.grid_others - 1
		lastColumn = ar60Text
	else
		ar60Text:Hide()
	end

	if GRA_Variables["columns"]["AR_90"] then
		ar90Text:SetPoint("LEFT", lastColumn, "RIGHT", -1, 0)
		ar90Text:Show()
		newWidth = newWidth + gra.size.grid_others - 1
		lastColumn = ar90Text
	else
		ar90Text:Hide()
	end

	if GRA_Variables["columns"]["AR_Season"] then
		seasonText:SetPoint("LEFT", lastColumn, "RIGHT", -1, 0)
		seasonText:Show()
		newWidth = newWidth + gra.size.grid_others - 1
		lastColumn = seasonText
	else
		seasonText:Hide()
	end

	if GRA_Variables["columns"]["AR_Lifetime"] then
		arLifetimeText:SetPoint("LEFT", lastColumn, "RIGHT", -1, 0)
		arLifetimeText:Show()
		newWidth = newWidth + gra.size.grid_others - 1
		lastColumn = arLifetimeText
	else
		arLifetimeText:Hide()
	end

	if GRA_Variables["columns"]["Sit_Out"] then
		sitOutText:SetPoint("LEFT", lastColumn, "RIGHT", -1, 0)
		sitOutText:Show()
		newWidth = newWidth + gra.size.grid_others - 1
		lastColumn = sitOutText
	else
		sitOutText:Hide()
	end

	-- row SetColumns
	for _, row in pairs(loaded) do
		row:SetColumns()
	end

	if dateGrids[1] then
		dateGrids[1]:SetPoint("BOTTOMLEFT", lastColumn, "BOTTOMRIGHT", -1, 0)
	end
	-- set width
	if attendanceFrame:IsVisible() then gra.mainFrame:SetWidth(newWidth) end
end

-----------------------------------------
-- sheet data function
-----------------------------------------
-----------------------------------------
-- attendance rate function
-----------------------------------------
ShowAR = function()
	-- GRA:Debug("|cff1E90FFShow attendance rate")
	for _, row in pairs(loaded) do
		local att30 = _G[GRA_R_Roster][row.name]["att30"] or {0, 0, 0, 0, 0}
		local att60 = _G[GRA_R_Roster][row.name]["att60"] or {0, 0, 0, 0, 0}
		local att90 = _G[GRA_R_Roster][row.name]["att90"] or {0, 0, 0, 0, 0}
		local attLifetime = _G[GRA_R_Roster][row.name]["attLifetime"] or {0, 0, 0, 0, 0, 0}
		local attSeason = _G[GRA_R_Roster][row.name]["attSeason"] or {0, 0, 0, 0, 0}
		
		-- attendance count
		row.att30 = att30[1]
		row.att60 = att60[1]
		row.att90 = att90[1]
		row.attLifetime = attLifetime[1]
		row.attSeason = attSeason[1]
		row.sitOut = attLifetime[6]

		-- attendance rate
		row.ar30 = tonumber(format("%.1f", att30[5]))
		row.ar60 = tonumber(format("%.1f", att60[5]))
		row.ar90 = tonumber(format("%.1f", att90[5]))
		row.arLifetime = tonumber(format("%.1f", attLifetime[5]))
		row.arSeason = tonumber(format("%.1f", attSeason[5]))
		row.sitOutRate = attLifetime[6] == 0 and 0 or tonumber(format("%.1f", attLifetime[6] / attLifetime[1] * 100))

		row.ar30Grid:SetText(row.ar30 .. "%")
		row.ar60Grid:SetText(row.ar60 .. "%")
		row.ar90Grid:SetText(row.ar90 .. "%")
		row.arLifetimeGrid:SetText(row.arLifetime .. "%")
		row.seasonGrid:SetText(row.arSeason .. "%")
		row.sitOutGrid:SetText(row.sitOutRate .. "%" )
		
	end

	-- a recalculation keeps the scroll position (REVIEW.md M22)
	keepScroll = true
	SortSheet(GRA_Variables["sortKey"])
	keepScroll = false
end

local calcARProgressFrame
local function ShowCalcARProgressFrame()
	if not calcARProgressFrame then
		calcARProgressFrame = CreateFrame("Frame", nil, attendanceFrame.scrollFrame, "BackdropTemplate")
		GRA:StylizeFrame(calcARProgressFrame, {.1, .1, .1, .95}, {0, 0, 0, 0})
		calcARProgressFrame:SetSize(156, 18)
		calcARProgressFrame:SetPoint("BOTTOMLEFT", attendanceFrame.scrollFrame, 1, 1)
		calcARProgressFrame:Hide()

		-- fade-in effect
		calcARProgressFrame.fadeIn = calcARProgressFrame:CreateAnimationGroup()
		local fadeInAlpha = calcARProgressFrame.fadeIn:CreateAnimation("Alpha")
		fadeInAlpha:SetFromAlpha(0)
		fadeInAlpha:SetToAlpha(1)
		fadeInAlpha:SetDuration(.3)

		-- fade-out effect
		calcARProgressFrame.fadeOut = calcARProgressFrame:CreateAnimationGroup()
		local fadeOutAlpha = calcARProgressFrame.fadeOut:CreateAnimation("Alpha")
		fadeOutAlpha:SetFromAlpha(1)
		fadeOutAlpha:SetToAlpha(0)
		fadeOutAlpha:SetDuration(.3)
		fadeOutAlpha:SetStartDelay(3)

		calcARProgressFrame.fadeIn:SetScript("OnPlay", function()
			calcARProgressFrame.fadeOut:Stop() -- if hiding
			calcARProgressFrame:Show()
		end)

		calcARProgressFrame.fadeOut:SetScript("OnFinished", function()
			calcARProgressFrame:Hide()
		end)

		calcARProgressFrame.bar = GRA:CreateProgressBar(calcARProgressFrame, 155, 2, 0, function()
			calcARProgressFrame.fadeOut:Play()
		end)
		calcARProgressFrame.bar:SetPoint("BOTTOMLEFT")

		calcARProgressFrame.text = calcARProgressFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_PIXEL")
		calcARProgressFrame.text:SetJustifyH("RIGHT")
		calcARProgressFrame.text:SetJustifyV("MIDDLE")
		calcARProgressFrame.text:SetPoint("BOTTOMLEFT", calcARProgressFrame.bar, "TOPLEFT", 2, 2)
		calcARProgressFrame.text:SetText(L["Updating attendance rate..."])

		function calcARProgressFrame:SetValue(value)
			calcARProgressFrame.bar:SetValue(value)
		end
	end

	calcARProgressFrame.bar:Reset()
	calcARProgressFrame.fadeIn:Play()
end

-- refreshes that wait until the sheet is shown again (REVIEW.md M18):
-- dirtyDates: set of dates whose grids need a refresh; ratesDirty: attendance rates need CalcAR
local dirtyDates, ratesDirty = {}, false

-- admin only, calculate AR
CalcAR = function()
	if GRA:Getn(_G[GRA_R_RaidLogs]) == 0 then return end
	
	if gra.isAdmin == nil then -- wait for GRA_PERMISSION
		GRA:RegisterEvent("GRA_PERMISSION", "CalcAR_CheckPermission", function()
			CalcAR()
		end)
		return
	elseif gra.isAdmin == false then -- not admin
		return
	end
	
	ShowCalcARProgressFrame()
	GRA:CalcAtendanceRateAndLoots(nil, nil, calcARProgressFrame.bar, true)
	ratesDirty = false
	
	ShowAR()
end

-----------------------------------------
-- sheet tooltips
-----------------------------------------
-- Rows are pooled and their tooltip scripts are set once (REVIEW.md M22). The scripts read the
-- member shown in the row (row.name) and the data stored on the grid when they run.
local function HideTooltip()
	GRA_Tooltip:Hide()
end

local function AddPresentAbsentLines(t)
	if t[3] and t[3] ~= 0 then
		GRA_Tooltip:AddDoubleLine(L["Present"] .. ": ", "|cff00ff00" .. t[1] .. " |cffffff00(" .. t[3] .. ")")
	else
		GRA_Tooltip:AddDoubleLine(L["Present"] .. ": ", "|cff00ff00" .. t[1])
	end
	if t[4] and t[4] ~= 0 then
		GRA_Tooltip:AddDoubleLine(L["Absent"] .. ": ", "|cffff0000" .. t[2] .. " |cffff00ff(" .. t[4] .. ")")
	else
		GRA_Tooltip:AddDoubleLine(L["Absent"] .. ": ", "|cffff0000" .. t[2])
	end
end

-- attendance rate grids: grid.tipKey = roster field ("att30", "attLifetime", ...)
local function RateGridOnEnter(grid)
	local row = grid:GetParent()
	local member = row.name and _G[GRA_R_Roster][row.name]
	if not member then return end
	local t = member[grid.tipKey] or {0, 0, 0, 0, 0, 0}
	GRA_Tooltip:SetOwner(grid, "ANCHOR_NONE")
	GRA_Tooltip:SetPoint("BOTTOMRIGHT", grid, "BOTTOMLEFT", 1, 0)
	GRA_Tooltip:AddLine(GRA:GetClassColoredName(row.name))
	if grid == row.sitOutGrid then
		GRA_Tooltip:AddDoubleLine(L["Sit Out"] .. ": ", "|cff00e6ff" .. (t[6] or 0))
		GRA_Tooltip:AddDoubleLine(L["Present"] .. ": ", "|cff00ff00" .. t[1])
	else
		if grid == row.seasonGrid then
			local start = GRA:GetSeasonStart()
			if start then
				GRA_Tooltip:AddLine("|cff999999" .. L["Season"] .. " " .. GRA:GetCurrentSeasonID() .. ", " .. L["since"] .. " " .. GRA:FormatSeasonDate(start))
			else
				GRA_Tooltip:AddLine("|cff999999" .. L["Season not known yet."])
			end
		end
		AddPresentAbsentLines(t)
	end
	GRA_Tooltip:Show()
end

local DateGridOnDoubleClick -- below

-- date grids: UpdateGrid stores g.tipDate, tipName, tipAtt, tipJoin, tipLeave, tipAlts
-- the date of a sheet column (also for cells without a raid log, which carry no tooltip data)
local function CellDate(g)
	return g.tipDate or (g.index and dateGrids[g.index] and dateGrids[g.index].date)
end

-- an admin may create a log for today or a past day by double-clicking an empty cell
local function CanCreateLog(d)
	return gra.isAdmin and d and d <= GRA:Date()
end

-- empty cell: say why there is nothing to open, and what a double-click does
local function EmptyCellTooltip(g)
	local d = CellDate(g)
	if not d then return end
	GRA_Tooltip:SetOwner(g, "ANCHOR_NONE")
	GRA_Tooltip:SetPoint("BOTTOMRIGHT", g, "BOTTOMLEFT", 1, 0)
	GRA_Tooltip:AddLine(GRA:FormatDate(d))
	GRA_Tooltip:AddLine(L["No raid log on this day."], 1, 1, 1)
	if CanCreateLog(d) then
		GRA_Tooltip:AddLine(gra.colors.chartreuse.s .. L["Double-click to create one."])
	elseif d > GRA:Date() then
		GRA_Tooltip:AddLine(gra.colors.grey.s .. L["This day is still ahead."])
	end
	GRA_Tooltip:Show()
end

local function DateGridOnEnter(g)
	local d, name = g.tipDate, g.tipName
	if not d or not _G[GRA_R_RaidLogs][d] then
		EmptyCellTooltip(g)
		return
	end
	local attendances = _G[GRA_R_RaidLogs][d]["attendances"]
	GRA_Tooltip:SetOwner(g, "ANCHOR_NONE")
	GRA_Tooltip:SetPoint("BOTTOMRIGHT", g, "BOTTOMLEFT", 1, 0)
	GRA_Tooltip:SetPoint("RIGHT", g, "LEFT", 1, 0)
	GRA_Tooltip:SetPoint("BOTTOM", g:GetParent(), 0, 0)
	GRA_Tooltip:AddLine(GRA:GetClassColoredName(name))

	-- join time
	if g.tipAtt == "PRESENT" or g.tipAtt == "PARTIAL" then
		GRA_Tooltip:AddLine(GRA:SecondsToTime(g.tipJoin) .. " - " .. (GRA:SecondsToTime(g.tipLeave)))
	end

	-- note
	if attendances[name] and attendances[name][2] then
		GRA_Tooltip:AddLine("|cffFFFFFF" .. attendances[name][2], nil, nil, nil, true)
	end
	local alts = g.tipAlts and g:GetParent().alts
	if alts then
		for altName in pairs(alts) do
			if attendances[altName] and attendances[altName][2] then
				GRA_Tooltip:AddLine("|cffFFFFFF" .. attendances[altName][2] .. " (" .. GRA:GetClassColoredName(altName) .. "|cffffffff)", nil, nil, nil, true)
			end
		end
	end
	GRA_Tooltip:Show()
end

-- double-click a date cell: open that day's raid log at the member (an alt's line: that alt;
-- a main who did not attend while one of their alts did: that alt)
DateGridOnDoubleClick = function(g, altName)
	local d, name = g.tipDate, g.tipName
	if not d or not _G[GRA_R_RaidLogs][d] then
		-- no raid log on this day: admins may create one (today or earlier), then it opens at the member
		local cellDate = CellDate(g)
		if not CanCreateLog(cellDate) then
			EmptyCellTooltip(g) -- the tooltip says why nothing can be opened
			return
		end
		HideTooltip()
		local member = altName or g:GetParent().name
		local confirm = GRA:CreateConfirmPopup(attendanceFrame, 220,
			L["No raid log on %s."]:format(GRA:FormatDate(cellDate)) .. "\n" .. L["Create one and open it?"],
			function()
				if GRA:CreateRaidLog(cellDate) or _G[GRA_R_RaidLogs][cellDate] then
					GRA:ShowRaidLog(cellDate, member)
				end
			end, true)
		confirm:SetPoint("CENTER")
		return
	end
	HideTooltip()
	if altName then
		name = altName
	else
		local attendances = _G[GRA_R_RaidLogs][d]["attendances"]
		if not (attendances[name] and attendances[name][3]) and gra.mainAlt[name] then
			local alts = {}
			for _, alt in pairs(gra.mainAlt[name]) do
				if attendances[alt] and attendances[alt][3] then table.insert(alts, alt) end
			end
			table.sort(alts)
			if alts[1] then name = alts[1] end
		end
	end
	GRA:ShowRaidLog(d, name)
end

local rateTipKeys = {
	ar30Grid = "att30", ar60Grid = "att60", ar90Grid = "att90",
	seasonGrid = "attSeason", arLifetimeGrid = "attLifetime", sitOutGrid = "attLifetime",
}

-- once per row, when the pool creates it
local function SetupRowScripts(row)
	for key, tipKey in pairs(rateTipKeys) do
		row[key].tipKey = tipKey
		row[key]:HookScript("OnEnter", RateGridOnEnter)
		row[key]:HookScript("OnLeave", HideTooltip)
	end
	row.onDateGridEnter = DateGridOnEnter
	row.onDateGridLeave = HideTooltip
	row.onDateGridDoubleClick = DateGridOnDoubleClick
end

-----------------------------------------
-- sheet grid function
-----------------------------------------
local function UpdateGrid(g, d, name, altGs)
	g:SetText("")

	local att, joinTime, leaveTime, _, isSitOut = GRA:GetMainAltAttendance(d, name)
	if altGs then
		-- main's attendance status
		if _G[GRA_R_RaidLogs][d]["attendances"][name] then -- main is not IGNORED
			if not _G[GRA_R_RaidLogs][d]["attendances"][name][3] then -- main did not attend
				if att ~= "ABSENT" and att ~= "ONLEAVE" then -- an alt attended
					g:SetAttendance("IGNORED")
				else
					g:SetAttendance(att)
				end
			else  -- main attended
				g:SetAttendance(att)
				-- sit out mark
				g:ShowSitOutMark(isSitOut)
			end
		else
			g:SetAttendance("IGNORED")
		end

		-- update altGs
		for altName, altG in pairs(altGs) do
			altG:SetText("")

			if _G[GRA_R_RaidLogs][d]["attendances"][altName] then
				if _G[GRA_R_RaidLogs][d]["attendances"][altName][3] then -- alt has attendance
					altG:SetAttendance(att)
					-- sit out mark
					altG:ShowSitOutMark(isSitOut)
				elseif not _G[GRA_R_RaidLogs][d]["attendances"][name] then -- alt is ABSENT/ONLEAVE and main is IGNORED
					altG:SetAttendance(att)
				end
				if _G[GRA_R_RaidLogs][d]["attendances"][altName][2] then
					altG:ShowNoteMark(true)
				end
			else
				altG:SetAttendance("IGNORED")
			end
		end
	else
		g:SetAttendance(att)
		-- sit out mark
		g:ShowSitOutMark(isSitOut)
	end

	-- mark
	if _G[GRA_R_RaidLogs][d]["attendances"][name] and _G[GRA_R_RaidLogs][d]["attendances"][name][2] then
		g:ShowNoteMark(true)
	end

	-- tooltip data, shown by DateGridOnEnter
	g.tipDate, g.tipName, g.tipAtt, g.tipJoin, g.tipLeave = d, name, att, joinTime, leaveTime
	g.tipAlts = altGs and true or nil
end

local function LoadRowDetails(row)
	for k, g in pairs(row.dateGrids) do
		local d = dateGrids[k].date
		
		if _G[GRA_R_RaidLogs][d] then
			if row.alts then
				local altGs = {}
				for altName, altTable in pairs(row.alts) do
					altGs[altName] = altTable.dateGrids[k]
				end
				UpdateGrid(g, d, row.name, altGs)
			else
				UpdateGrid(g, d, row.name)
			end
		end
	end
end

-- update grids after awarding ep or crediting ep or changing attendance
local function RefreshSheetByDate(d)
	local index
	-- get index
	for k, g in pairs(dateGrids) do
		if g.date == d then
			index = k
			break
		end
	end

	-- date not shown
	if not index then return end

	-- empty grids and remove tooltips
	for _, row in pairs(loaded) do
		local g = row.dateGrids[index]
		g:SetAttendance(nil)
		g:SetText("")
		g:ShowNoteMark(false)
		g:ShowSitOutMark(false)
		g.tipDate = nil -- no tooltip until UpdateGrid (the scripts are set once, REVIEW.md M22)

		if row.alts then
			for _, alts in pairs(row.alts) do
				alts.dateGrids[index]:SetAttendance(nil)
				alts.dateGrids[index]:SetText("")
				alts.dateGrids[index]:ShowNoteMark(false)
				alts.dateGrids[index]:ShowSitOutMark(false)
			end
		end
	end

	-- if no logs exist, deleted
	if not _G[GRA_R_RaidLogs][d] then return end

	for _, row in pairs(loaded) do
		if row.alts then
			local altGs = {}
			for altName, altTable in pairs(row.alts) do
				altGs[altName] = altTable.dateGrids[index]
			end
			UpdateGrid(row.dateGrids[index], d, row.name, altGs)
		else
			UpdateGrid(row.dateGrids[index], d, row.name)
		end
	end
end

local function RefreshSheetByDates(dates)
	for _, d in pairs(dates) do
		RefreshSheetByDate(d)
	end
end

GRA:RegisterEvent("GRA_ENTRY", "AttendanceSheet_DetailsRefresh", RefreshSheetByDate)
GRA:RegisterEvent("GRA_ENTRY_MODIFY", "AttendanceSheet_DetailsRefresh", RefreshSheetByDate)
GRA:RegisterEvent("GRA_ENTRY_UNDO", "AttendanceSheet_DetailsRefresh", RefreshSheetByDate)

-- raid logs (attendance) changed
local refreshTimer
GRA:RegisterEvent("GRA_RAIDLOGS", "AttendanceSheet_DetailsRefresh", function(d)
	if attendanceFrame:IsVisible() then
		-- update ONCE EVERY 1S!!!
		if refreshTimer then
			refreshTimer:Cancel()
			refreshTimer = nil
		end

		refreshTimer = C_Timer.NewTimer(1, function()
			RefreshSheetByDate(d)
			CalcAR()
			refreshTimer = nil
		end)
	else
		dirtyDates[d] = true
		ratesDirty = true
	end
end)

local function AttendanceSheet_DetailsRefreshByDates(dates)
	if attendanceFrame:IsVisible() then
		RefreshSheetByDates(dates)
		CalcAR()
	else
		-- don't modify the event argument (REVIEW.md M17)
		for _, d in pairs(dates) do
			dirtyDates[d] = true
		end
		ratesDirty = true
	end
end

-- raid logs deleted
GRA:RegisterEvent("GRA_LOGS_DEL", "AttendanceSheet_DetailsRefresh", AttendanceSheet_DetailsRefreshByDates)

-- raid logs archived
GRA:RegisterEvent("GRA_LOGS_ACV", "AttendanceSheet_DetailsRefresh", AttendanceSheet_DetailsRefreshByDates)

-- raid hours changed (RaidLogsEditFrame/AttendanceEditor)
-- the editors recalculate the saved statuses (GRA:UpdateAttendanceStatus) before they fire this event
GRA:RegisterEvent("GRA_RH_UPDATE", "AttendanceSheet_RaidHoursUpdate", function(d)
	GRA:Debug("|cff66CD00GRA_RH_UPDATE:|r " .. d)
	RefreshSheetByDate(d)
	if attendanceFrame:IsVisible() then
		CalcAR()
	else
		ratesDirty = true
	end
end)

-- raid logs received (REVIEW.md H7): the roster may have changed in the same share, so rebuild the
-- rows instead of refreshing the old ones (a removed member used to error in ShowAR), then recalculate
-- the rates from the logs (logs no longer bring the sender's roster with its rates)
GRA:RegisterEvent("GRA_LOGS_DONE", "AttendanceFrame_LogsReceived", function(count, dates)
	GRA:UpdateMainAlt()
	GRA:ShowAttendanceSheet()
	if attendanceFrame:IsVisible() then
		CalcAR()
	else
		ratesDirty = true
	end
end)

GRA:RegisterEvent("GRA_MAINALT", "AttendanceFrame_MainAltChanged", function()
	CalcAR()
end)

-- attendance rate calculation method changed
GRA:RegisterEvent("GRA_ARCM", "AttendanceFrame_ARCMChanged", function()
	if attendanceFrame:IsVisible() then
		CalcAR()
	else
		ratesDirty = true
	end
end)

-----------------------------------------
-- load sheet (create row)
-----------------------------------------
-- rows are pooled (REVIEW.md M22): scrollFrame:Reset() puts them back, rowPool:Acquire() reuses them
local rowPool = attendanceFrame.scrollFrame:CreatePool(function(content)
	local row = GRA:CreateRow(content, attendanceFrame.scrollFrame:GetWidth())
	SetupRowScripts(row)
	return row
end, function(row)
	row:ClearAlts()
	row.name, row.class = nil, nil
end)

local function OpenMemberAttendance(row)
	GRA:ShowMemberAttendance(row.name)
end

local function LoadSheet()
	GRA:UpdateMainAlt()
	local showFormer = GRA_Variables["showFormerMembers"]
	-- process mains and alts
	for pName, pTable in pairs(_G[GRA_R_Roster]) do
		if not pTable["altOf"] and (showFormer or not pTable["left"]) then
			local row = rowPool:Acquire()
			row:SetWidth(attendanceFrame.scrollFrame:GetWidth())
			row:SetMain(pName, OpenMemberAttendance)
			row.name = pName -- sort key
			row.class = pTable["class"] -- sort key
			
			-- disabled in minimal mode
			row:SetDateGridCount(GRA_Variables["minimalMode"] and 0 or #dateGrids)
			
			-- load alts
			MarkNameGrid(row.nameGrid, pName)
			if gra.mainAlt[pName] then
				for _, altName in pairs(gra.mainAlt[pName]) do
					if showFormer or not _G[GRA_R_Roster][altName]["left"] then
						row:AddAlt(altName)
						MarkNameGrid(row.alts[altName].nameGrid, altName)
					end
				end
			end

			-- disabled in minimal mode
			if not GRA_Variables["minimalMode"] then
				LoadRowDetails(row)
			end
			
			table.insert(loaded, row)
			attendanceFrame.scrollFrame:SetWidgetAutoWidth(row)
			-- attendanceFrame.loaded = attendanceFrame.loaded + 1
		end
	end
end

local function HideAll()
	wipe(loaded)

	statusFrame:Hide()
	headerFrame:Hide()
	for i = 1, #dateGrids do
		dateGrids[i]:ClearAllPoints()
		dateGrids[i]:Hide()
		dateGrids[i].date = nil
		table.insert(headerGridsFree, dateGrids[i])
	end
	wipe(dateGrids)

	-- attendanceFrame.loaded = 0
	attendanceFrame.scrollFrame:Reset() -- rows go back to rowPool
end

function GRA:ShowAttendanceSheet()
	-- keep the scroll position when the sheet is rebuilt (roster change, Refresh, filter)
	local scroll = attendanceFrame.scrollFrame:GetVerticalScroll()
	HideAll()

	if GRA:Getn(_G[GRA_R_Roster]) ~= 0 then
		GRA:Debug("|cff1E90FFShowAttendanceSheet|r")
		
		if not GRA_Variables["minimalMode"] then CreateDateHeader() end
		LoadSheet()
		-- after sheet row loaded set columns and WIDTH!!!
		GRA:SetColumns()
		-- load attendance rate and sort
		ShowAR()

		headerFrame:Show()
		statusFrame:Show()

		UpdateMemberInfo()
		UpdateFormerSwitch()
		attendanceFrame.scrollFrame:SetScrollClamped(scroll)

		if attendanceFrame.scrollFrame.mask then attendanceFrame.scrollFrame.mask:Hide() end
	else
		-- print("No member!")
		GRA:CreateMask(attendanceFrame.scrollFrame, L["No member"], {1, -1, -1, 1})
	end

	-- schedule changed (mainFrame's width changed) may cause frame not pixel perfect, fix it!
	LPP:PixelPerfectPoint(gra.mainFrame)
end

local function EnableMiniMode(f)
	if f then
		legendFrame:Hide()
		datePicker:Hide()
		startDateLabel:Hide()
		refreshBtn:ClearAllPoints()
		refreshBtn:SetPoint("BOTTOMRIGHT", gra.mainFrame, -62, 5)

	else
		-- reset frame width
		gra.mainFrame:SetWidth(gra.size.mainFrame[1])

		legendFrame:Show()
		datePicker:Show()
		startDateLabel:Show()
		refreshBtn:ClearAllPoints()
		refreshBtn:SetPoint("BOTTOMRIGHT", 0, 1)

	end
end

GRA:RegisterEvent("GRA_MINI", "AttendanceFrame_MiniMode", function(enabled)
	-- events are synchronous: GRA:IsAdmin fires GRA_MINI before it saves the new mode,
	-- and ShowAttendanceSheet reads the saved mode
	GRA_Variables["minimalMode"] = enabled and true or false
	EnableMiniMode(enabled)
	GRA:ShowAttendanceSheet()
end)

GRA:RegisterEvent("GRA_ROSTER", "AttendanceFrame_RosterUpdate", function()
	GRA:ShowAttendanceSheet()
end)

-- guild check result changed (Utils.lua): update the marks on the loaded rows
GRA:RegisterEvent("GRA_GUILDCHECK", "AttendanceFrame_GuildCheck", function()
	for _, row in pairs(loaded) do
		MarkNameGrid(row.nameGrid, row.name)
		if row.alts then
			for altName, alt in pairs(row.alts) do
				MarkNameGrid(alt.nameGrid, altName)
			end
		end
	end
end)

function GRA:RecalcAttendanceRates()
	GRA:ShowAttendanceSheet()
	if gra.isAdmin then CalcAR() end
end

-- new season or edited start date: admins recalculate the rates
GRA:RegisterEvent("GRA_SEASON", "AttendanceFrame_SeasonUpdate", function()
	-- the default start date follows the season (it is only known a few seconds after login)
	if not manualStartDate and #loaded ~= 0 and attendanceFrame:IsVisible() then
		datePicker:SetDate(GRA:GetSheetStartDate())
		GRA:ShowAttendanceSheet()
	end
	if gra.isAdmin then CalcAR() end
end)

-----------------------------------------
-- script
-----------------------------------------
attendanceFrame:SetScript("OnShow", function()
	EnableMiniMode(GRA_Variables["minimalMode"])
	LPP:PixelPerfectPoint(gra.mainFrame)
	if newWidth then gra.mainFrame:SetWidth(newWidth) end

	--[=[ class filter
	for class,checked in pairs(GRA_Variables["classFilter"]) do
		classFilterCBs[class]:SetChecked(checked)
		-- print(class .. (checked and "√" or "×"))
	end
	refreshCB_ALL()
	]=]

	datePicker:SetDate(GRA:GetSheetStartDate())
	
	if next(dirtyDates) then
		for d in pairs(dirtyDates) do
			RefreshSheetByDate(d)
		end
		wipe(dirtyDates)
		ratesDirty = true
	end
	if ratesDirty and #loaded ~= 0 then
		CalcAR()
	end

	if #loaded ~= 0 then -- already loaded
		return
	end

	GRA:ShowAttendanceSheet()
	-- admin calc attendance rate
	CalcAR()
end)

attendanceFrame:SetScript("OnHide", function()
	legendFrame:Hide()
end)

if GRA:Debug() then
	-- GRA:StylizeFrame(attendanceFrame, {.5, 0, 0, 0})
	-- GRA:StylizeFrame(headerFrame, {0, .7, 0, .1}, {0, 0, 0, 0})
	-- GRA:StylizeFrame(statusFrame, {1, 0, 0, .1}, {0, 0, 0, 0})
end

-----------------------------------------
-- resize
-----------------------------------------
function attendanceFrame:Resize()
	attendanceFrame:ClearAllPoints()
	attendanceFrame:SetPoint("TOPLEFT", gra.mainFrame, 8, gra.size.attendanceFrame[1])
	attendanceFrame:SetPoint("TOPRIGHT", gra.mainFrame, -8, gra.size.attendanceFrame[1])
	attendanceFrame:SetHeight(gra.size.attendanceFrame[2])
	-- header
	nameText:SetSize(gra.size.grid_name, gra.size.height)
	ar30Text:SetSize(gra.size.grid_others, gra.size.height)
	ar60Text:SetSize(gra.size.grid_others, gra.size.height)
	ar90Text:SetSize(gra.size.grid_others, gra.size.height)
	arLifetimeText:SetSize(gra.size.grid_others, gra.size.height)
	seasonText:SetSize(gra.size.grid_others, gra.size.height)
	sitOutText:SetSize(gra.size.grid_others, gra.size.height)
	-- scroll
	attendanceFrame.scrollFrame:SetScrollStep(gra.size.height-1)
	attendanceFrame.scrollFrame:Resize(-gra.size.height-5, gra.size.height)
	-- button
	refreshBtn:SetSize(unpack(gra.size.button_refresh))
	datePicker:SetSize(unpack(gra.size.button_datePicker))
	datePicker:Resize(gra.size.button_datePicker_outter[1], gra.size.button_datePicker_outter[2], gra.size.button_datePicker_inner[1], gra.size.button_datePicker_inner[2])
end
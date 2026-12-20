local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

local lastFrame = nil

-----------------------------------------
-- main frame
-----------------------------------------
gra.mainFrame = GRA:CreateMovableFrame("Guild Raid Attendance", "GRA_MainFrame", gra.size.mainFrame[1], gra.size.mainFrame[2], "GRA_FONT_TITLE")

-----------------------------------------
-- Guild Message of the Day
-----------------------------------------
-- guildMOTDScroll : scroll effect (SetHorizontalScroll(scroll) @ OnUpdate)
--		└ content : scroll child
--			└ text : the guild message of the day (get scroll range from string width)
--				└ animation : fade-in effect
		
local guildMOTDScroll = CreateFrame("ScrollFrame", nil, gra.mainFrame)
guildMOTDScroll:Hide() -- hide by default
guildMOTDScroll:SetPoint("TOPLEFT", 8, -5)
guildMOTDScroll:SetPoint("BOTTOMRIGHT", gra.mainFrame, "TOPRIGHT", -8, -25)
gra.mainFrame.guildMOTDScroll = guildMOTDScroll

guildMOTDScroll.content = CreateFrame("Frame", nil, guildMOTDScroll)
guildMOTDScroll.content:SetSize(100, 20)
guildMOTDScroll:SetScrollChild(guildMOTDScroll.content)

guildMOTDScroll.content.text = guildMOTDScroll.content:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT")
guildMOTDScroll.content.text:SetWordWrap(false)
guildMOTDScroll.content.text:SetPoint("LEFT")

-- alpha changing animation
local fadeIn = guildMOTDScroll.content.text:CreateAnimationGroup()
local alpha = fadeIn:CreateAnimation("Alpha")
alpha:SetFromAlpha(0)
alpha:SetToAlpha(1)
alpha:SetDuration(.5)

local elapsedTime, delay, scroll, maxHScrollRange, doScroll -- delay: delay before scroll (include time for alpha changing), 5 by default
local MOTD = ""
-- init guildMOTDScroll
guildMOTDScroll:SetScript("OnShow", function()
	if MOTD == "" then -- if empty, hide
		guildMOTDScroll:Hide()
		return
	end
	
	guildMOTDScroll.content.text:SetText("|cff40ff40" .. string.format(GUILD_MOTD_TEMPLATE, MOTD) .. "|r")
	-- init
	fadeIn:Play()
	guildMOTDScroll:SetHorizontalScroll(0)
	elapsedTime, delay, scroll = 0, 0, 0
	maxHScrollRange = guildMOTDScroll.content.text:GetStringWidth() + 30 -- 30*0.05 = 1.5s delay to next round
	if guildMOTDScroll.content.text:GetStringWidth() <= guildMOTDScroll:GetWidth() then
		doScroll = false 
	else
		doScroll = true
	end
end)

guildMOTDScroll:SetScript("OnUpdate", function(self, elapsed)
	elapsedTime = elapsedTime + elapsed
	delay = delay + elapsed
	if elapsedTime >= 0.025 then
		if doScroll and delay >= 5 then	-- when the text opacity is full
			if scroll >= maxHScrollRange then	-- prepare for next round
				scroll = 0 
				delay = 0
				fadeIn:Play()
			end
			guildMOTDScroll:SetHorizontalScroll(scroll)
			-- print(guildMOTDScroll:GetHorizontalScroll() .. "/" .. maxHScrollRange)
			scroll = scroll + .5
		end
		elapsedTime = elapsedTime - 0.025
	end
end)

-----------------------------------------
-- button
-----------------------------------------
local configBtn = GRA:CreateButton(gra.mainFrame, L["Config"], "red", {55, 20}, "GRA_FONT_SMALL")
configBtn:SetPoint("BOTTOMRIGHT", -8, 5)
configBtn:SetScript("OnClick", function()
	gra.importFrame:Hide()
	gra.rosterEditorFrame:Hide()
	gra.appearanceFrame:Hide()
	if gra.configFrame:IsShown() then
		gra.configFrame:Hide()
	else
		gra.configFrame:Show()
	end
end)

local buttons = {}
local function HighlightButton(button)
	for n, b in pairs(buttons) do
		if n == button then
			b:SetBackdropBorderColor(.5, 1, 0, 1)
		else
			b:SetBackdropBorderColor(0, 0, 0, 1)
		end
	end
end

buttons["attendanceSheetBtn"] = GRA:CreateButton(gra.mainFrame, L["Attendance Sheet"], "red", {100, 20}, "GRA_FONT_SMALL")
buttons["attendanceSheetBtn"]:SetPoint("BOTTOMLEFT", 8, 5)
buttons["attendanceSheetBtn"]:SetScript("OnClick", function()
	HighlightButton("attendanceSheetBtn")
	lastFrame = gra.attendanceFrame
	gra.attendanceFrame:Show()
	gra.calenderFrame:Hide()
	gra.raidLogsFrame:Hide()
	gra.archivedLogsFrame:Hide()
end)

buttons["raidLogsBtn"] = GRA:CreateButton(gra.mainFrame, L["Raid Logs"], "red", {100, 20}, "GRA_FONT_SMALL")
buttons["raidLogsBtn"]:SetPoint("LEFT", buttons["attendanceSheetBtn"], "RIGHT", 5, 0)
buttons["raidLogsBtn"]:SetScript("OnClick", function()
	HighlightButton("raidLogsBtn")
	lastFrame = gra.raidLogsFrame
	gra.attendanceFrame:Hide()
	gra.calenderFrame:Hide()
	gra.raidLogsFrame:Show()
	gra.archivedLogsFrame:Hide()
end)

-- switch to the Raid Logs tab (used by a double-click on the sheet)
function GRA:ShowRaidLogsTab()
	if not gra.mainFrame:IsShown() then gra.mainFrame:Show() end
	buttons["raidLogsBtn"]:Click()
end

buttons["archivedLogsBtn"] = GRA:CreateButton(gra.mainFrame, L["Archived Logs"], "red", {100, 20}, "GRA_FONT_SMALL")
buttons["archivedLogsBtn"]:SetPoint("LEFT", buttons["raidLogsBtn"], "RIGHT", 5, 0)
buttons["archivedLogsBtn"]:SetScript("OnClick", function()
	HighlightButton("archivedLogsBtn")
	lastFrame = gra.archivedLogsFrame
	gra.attendanceFrame:Hide()
	gra.calenderFrame:Hide()
	gra.raidLogsFrame:Hide()
	gra.archivedLogsFrame:Show()
end)

-- buttons["calenderBtn"] = GRA:CreateButton(gra.mainFrame, L["Calender"], "red", {100, 20}, "GRA_FONT_SMALL")
-- buttons["calenderBtn"]:SetPoint("LEFT", buttons["raidLogsBtn"], "RIGHT", 5, 0)
-- buttons["calenderBtn"]:SetScript("OnClick", function()
-- 	HighlightButton("calenderBtn")
-- 	lastFrame = gra.calenderFrame
-- 	gra.attendanceFrame:Hide()
-- 	gra.raidLogsFrame:Hide()
-- 	gra.calenderFrame:Show()
-- end)

-----------------------------------------
-- top buttons
-----------------------------------------
-- track button, change text and color OnClick
local trackBtn = GRA:CreateButton(gra.mainFrame.header, "TRACK", nil, {60, 22}, "GRA_FONT_PIXEL")
trackBtn:SetPoint("LEFT", gra.mainFrame.header)
gra.mainFrame.header.trackBtn = trackBtn -- the Blizzard style places it (Widgets/Style.lua)
trackBtn:SetScript("OnClick", function()
	if gra.isTracking then
		GRA:StopTracking()
	else
		GRA:StartTracking()
	end
end)
trackBtn:Hide()

GRA:RegisterEvent("GRA_TRACK",  "Main_TrackStatus", function(raidDate)
	if raidDate then
		trackBtn:GetFontString():SetText("TRACKING...")
		trackBtn:SetBackdropColor(.5, 1, 0, .5)
		trackBtn:SetScript("OnEnter", function(self) self:SetBackdropColor(.5, 1, 0, .7) end)
		trackBtn:SetScript("OnLeave", function(self) self:SetBackdropColor(.5, 1, 0, .5) end)
	else
		trackBtn:GetFontString():SetText("TRACK")
		trackBtn:SetBackdropColor(.1, .1, .1, .7)
		trackBtn:SetScript("OnEnter", function(self) self:SetBackdropColor(.5, 1, 0, .6) end)
		trackBtn:SetScript("OnLeave", function(self) self:SetBackdropColor(.1, .1, .1, .7) end)
	end
end)

GRA:RegisterEvent("GRA_PERMISSION", "MainFrame_CheckPermissions", function(isAdmin)
	if isAdmin then
		trackBtn:Show()
	end
end)

-----------------------------------------
-- window size (retail fix-up)
-----------------------------------------
-- GRA_A_Variables["frameSize"]: height (shared by all views), raidLogs and archivedLogs (widths),
-- sheetColumns (date columns of the attendance sheet, which sets its own width from them); nil = default.
-- A view registers gra.resizeViews[key] = {frame, minWidth(), maxWidth() (optional, nil = screen),
-- onResized(width), onReset()}.
-- A view that is not registered (calendar) keeps its width.
gra.resizeViews = {}

function GRA:GetFrameSize(key)
	return GRA_A_Variables["frameSize"] and GRA_A_Variables["frameSize"][key]
end

function GRA:SetFrameSize(key, value)
	if type(GRA_A_Variables["frameSize"]) ~= "table" then GRA_A_Variables["frameSize"] = {} end
	GRA_A_Variables["frameSize"][key] = value
end

-- the narrowest main window that fits its bottom buttons (view buttons on the left, Config on the right)
function GRA:GetMainButtonsWidth()
	local w = 8 + configBtn:GetWidth() + 8
	if buttons["attendanceSheetBtn"]:IsShown() then
		w = w + buttons["attendanceSheetBtn"]:GetWidth() + 5 + buttons["raidLogsBtn"]:GetWidth() + 5
			+ buttons["archivedLogsBtn"]:GetWidth() + 10
	end
	return math.ceil(w)
end

local function VisibleView()
	for _, v in pairs(gra.resizeViews) do
		if v.frame:IsShown() then return v end
	end
end

local function ApplyHeight()
	gra.mainFrame:SetHeight(GRA:GetFrameSize("height") or gra.size.mainFrame[2])
end

function GRA:ResetFrameSize()
	GRA_A_Variables["frameSize"] = {}
	ApplyHeight()
	for _, v in pairs(gra.resizeViews) do
		if v.frame:IsShown() then v.onReset() end
	end
end

GRA:CreateResizeGrip(gra.mainFrame, function()
	local v = VisibleView()
	local w = gra.mainFrame:GetWidth()
	if v then return v.minWidth(), gra.size.mainFrame[2], v.maxWidth and v.maxWidth() end
	return w, gra.size.mainFrame[2], w
end, function(width, height)
	GRA:SetFrameSize("height", height > gra.size.mainFrame[2] and height or nil)
	local v = VisibleView()
	if v then v.onResized(width) end
end, GRA.ResetFrameSize, function(width)
	local v = VisibleView()
	if v and v.onSizing then v.onSizing(width) end
end)

-- after a scale change: a window that no longer fits the screen gets its default size, centred
function GRA:FitMainFrameToScreen()
	local f = gra.mainFrame
	local ratio = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
	if f:GetWidth() <= UIParent:GetWidth() * ratio and f:GetHeight() <= UIParent:GetHeight() * ratio then return end
	GRA:ResetFrameSize()
	f:ClearAllPoints()
	f:SetPoint("CENTER")
end

-----------------------------------------
-- script
-----------------------------------------
local function EnableMiniMode(f)
	if f then
		buttons["attendanceSheetBtn"]:Hide()
		buttons["raidLogsBtn"]:Hide()
		buttons["archivedLogsBtn"]:Hide()
		buttons["attendanceSheetBtn"]:Click()
	else
		buttons["attendanceSheetBtn"]:Show()
		buttons["raidLogsBtn"]:Show()
		buttons["archivedLogsBtn"]:Show()
	end
end

GRA:RegisterEvent("GRA_MINI", "MiniMode", function(enabled)
	EnableMiniMode(enabled)
end)

gra.mainFrame:SetScript("OnShow", function(self)
	GRA:UpdateFont()
	ApplyHeight()
	EnableMiniMode(GRA_Variables["minimalMode"])
	LPP:PixelPerfectPoint(gra.mainFrame)

	if not IsInGuild() then
		GRA:CreateMask(gra.mainFrame, GRA_FORCE_ENGLISH and "You are not in a guild." or ERR_GUILD_PLAYER_NOT_IN_GUILD, {1, -1, -1, 1})
		return
	end

	if lastFrame then
		lastFrame:Show()
	else
		HighlightButton("attendanceSheetBtn")
		gra.attendanceFrame:Show()
	end
end)

-- OnHide: 
gra.mainFrame:SetScript("OnHide", function()
	
end)

local trial, count = nil, 0

-- retail fix-up (M7): the GUILD_MOTD payload is secret during chat messaging lockdown
-- (SecretInChatMessagingLockdown). A secret value is never stored, compared or concatenated:
-- it is skipped, and C_GuildInfo.GetMOTD() is read again (guarded the same way) once the lockdown is over.
local RESTRICTION_STATE = Enum and Enum.AddOnRestrictionState or {Inactive = 0}
local motdRetry

-- current MOTD as a plain string, or nil while it can't be read
local function ReadMOTD()
	if not (C_GuildInfo and C_GuildInfo.GetMOTD) then return end
	local ok, motd = pcall(C_GuildInfo.GetMOTD)
	if not ok or GRA:IsSecret(motd) or type(motd) ~= "string" then return end
	return motd
end

local function SetMOTD(motd)
	MOTD = motd
	-- re-show, whether motd == "" or not (judgement in guildMOTDScroll_OnShow)
	guildMOTDScroll:Hide()
	guildMOTDScroll:Show()
end

local function StopWaitingForMOTD()
	if motdRetry then
		motdRetry:Cancel()
		motdRetry = nil
	end
	guildMOTDScroll:UnregisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
end

local function InChatLockdown()
	if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
		local ok, restricted = pcall(C_ChatInfo.InChatMessagingLockdown)
		return ok and restricted and true or false
	end
	return false
end

-- true when the MOTD could be read (not during the lockdown: it might still be the old text there)
local function TryReadMOTD()
	if InChatLockdown() then return false end
	local motd = ReadMOTD()
	if not motd then return false end
	StopWaitingForMOTD()
	SetMOTD(motd)
	return true
end

-- the new MOTD arrived as a secret value: read it again after the lockdown
-- (ADDON_RESTRICTION_STATE_CHANGED), with a timer as a safety net
local function WaitForMOTD()
	if TryReadMOTD() then return end
	if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid("ADDON_RESTRICTION_STATE_CHANGED") then
		guildMOTDScroll:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
	end
	if not motdRetry then
		motdRetry = C_Timer.NewTicker(15, function()
			TryReadMOTD()
		end, 40) -- up to 10 minutes
	end
end

-- Get MOTD
guildMOTDScroll:RegisterEvent("PLAYER_ENTERING_WORLD")
guildMOTDScroll:SetScript("OnEvent", function(self, event, arg, arg2)
	if event == "PLAYER_ENTERING_WORLD" then -- after login (in world)
		guildMOTDScroll:UnregisterEvent("PLAYER_ENTERING_WORLD")
		if IsInGuild() then
			guildMOTDScroll:RegisterEvent("GUILD_ROSTER_UPDATE")
			guildMOTDScroll:RegisterEvent("GUILD_MOTD")
		end
	elseif event == "GUILD_ROSTER_UPDATE" then
		local motd = ReadMOTD() or ""
		GRA:Debug("|cff66CD00GUILD_ROSTER_UPDATE:|r " .. (motd=="" and "MOTD empty" or "MOTD non-empty"))
		if motd ~= "" then	-- ALWAYS can get MOTD (RIGHT AFTER LOGIN), but NOT sure after RELOAD
			MOTD = motd
			guildMOTDScroll:Show() -- get non-empty motd, show it
			guildMOTDScroll:UnregisterEvent("GUILD_ROSTER_UPDATE") -- already get non-empty motd, using GUILD_MOTD instead
			-- if trial then -- stop timer
			-- 	trial:Cancel()
			-- 	GRA:Debug("motd_trial cancelled")
			-- end
		-- elseif not trial then -- get empty motd (maybe not the true motd, try 10 more times)
		-- 	trial = C_Timer.NewTicker(10, function()
		-- 		securecall("GuildRoster") -- try again
		-- 		count = count + 1
		-- 		GRA:Debug("motd_trial: " .. count)
		-- 		-- trial._remainingIterations
		-- 	end, 10)
		-- else
		-- 	if count == 10 then
		-- 		-- tried 10 times, still get empty motd, then MOTD = ""
		-- 		guildMOTDScroll:UnregisterEvent("GUILD_ROSTER_UPDATE")
		-- 		MOTD = ""
		-- 		GRA:Debug("motd_trial ends, MOTD = \"\"")
		-- 	end
		end
	elseif event == "GUILD_MOTD" then
		guildMOTDScroll:UnregisterEvent("GUILD_ROSTER_UPDATE") -- got motd, GUILD_ROSTER_UPDATE is no longer need
		-- if trial then -- stop timer
		-- 	trial:Cancel()
		-- 	trial = nil
		-- 	GRA:Debug("trial:Cancel()")
		-- end
		
		if GRA:IsSecret(arg) or type(arg) ~= "string" then
			GRA:Debug("|cff66CD00GUILD_MOTD:|r secret, read again after the lockdown")
			WaitForMOTD()
			return
		end
		StopWaitingForMOTD()
		GRA:Debug("|cff66CD00GUILD_MOTD:|r " .. arg)
		SetMOTD(arg)
	elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then
		if arg2 == RESTRICTION_STATE.Inactive then
			C_Timer.After(1, TryReadMOTD)
		end
	end
end)

-----------------------------------------
-- resize
-----------------------------------------
function gra.mainFrame:Resize()
	gra.mainFrame:SetSize(unpack(gra.size.mainFrame))
	gra.mainFrame.header:SetHeight(gra.size.height+2)
	gra.mainFrame.header.closeBtn:SetSize(unpack(gra.size.button_close))
	for _, b in pairs(buttons) do
		b:SetSize(unpack(gra.size.button_main))
	end
	configBtn:SetSize(unpack(gra.size.button_main))
	trackBtn:SetSize(unpack(gra.size.button_track))
end
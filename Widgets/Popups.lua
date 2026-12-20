local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

-----------------------------------------
-- popup anchor
-----------------------------------------
local popupsAnchor = CreateFrame("Frame", "GRA_PopupsAnchor", nil, "BackdropTemplate")
gra.popupsAnchor = popupsAnchor
GRA:StylizeFrame(popupsAnchor, {.1, .1, .1, .5}, {0, 0, 0, .5})
popupsAnchor:SetSize(200, 300)
popupsAnchor:Hide()
popupsAnchor:SetPoint("LEFT", 20, 0)
popupsAnchor:EnableMouse(true)
popupsAnchor:SetMovable(true)
popupsAnchor:SetUserPlaced(true)
popupsAnchor:SetClampedToScreen(true)
popupsAnchor:RegisterForDrag("LeftButton")
LPP:PixelPerfectScale(popupsAnchor)
popupsAnchor:SetScript("OnDragStart", function() popupsAnchor:StartMoving() end)
popupsAnchor:SetScript("OnDragStop", function() popupsAnchor:StopMovingOrSizing() end)
popupsAnchor:RegisterEvent("VARIABLES_LOADED")
popupsAnchor:SetScript("OnEvent", function()
	LPP:PixelPerfectPoint(popupsAnchor)
end)

popupsAnchor.text = popupsAnchor:CreateFontString(nil, "OVERLAY", "GRA_FONT_TITLE")
popupsAnchor.text:SetPoint("TOPLEFT")
popupsAnchor.text:SetText("GRA Popups Anchor")

function GRA:ShowHidePopupsAnchor()
	if popupsAnchor:IsShown() then
		popupsAnchor:Hide()
		LPP:PixelPerfectPoint(popupsAnchor)
	else
		popupsAnchor:Show()
	end
end

-----------------------------------------
-- popup
-----------------------------------------
local popups = {}
-- TODO: animation slide
-- show popups (up to newest 5)
local function ShowPopups()
	for i = 1, (#popups > 5 and 5 or #popups) do
		popups[i]:ClearAllPoints()
		if i == 1 then
			-- popups[i]:SetPoint("LEFT", UIParent, 10, 0)
			popups[i]:SetPoint("TOPLEFT", popupsAnchor, 0, -30)
		else
			popups[i]:SetPoint("TOP", popups[i - 1], "BOTTOM", 0, -5)
		end
		popups[i]:Show()
	end
end

-- create popup
function GRA:CreatePopup(text)
	local frame = CreateFrame("Frame", nil, nil, "BackdropTemplate")
	GRA:StylizeFrame(frame, {.1, .1, .1, .95}, nil, {11, -11, -11, 11})
	frame:SetSize(200, 25)
	frame:EnableMouse(true)
	frame:SetFrameStrata("DIALOG")
	frame:SetScale(GRA:GetScale())
	frame:Hide()
	table.insert(popups, frame)
	frame.posInTable = #popups

	local str = frame:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT")
	str:SetWordWrap(false)
	str:SetSpacing(3)
	str:SetJustifyH("CENTER")
	str:SetText(text)
	str:SetPoint("LEFT", 5, 0)
	str:SetPoint("RIGHT", -5, 0)

	frame:SetScript("OnHide", function()
		table.remove(popups, frame.posInTable)
		for i = frame.posInTable, #popups do
			popups[i].posInTable = popups[i].posInTable - 1
		end
		C_Timer.After(.2, function() ShowPopups() end)
	end)

	-- fade-in effect
	frame.fadeIn = frame:CreateAnimationGroup()
	local fadeInAlpha = frame.fadeIn:CreateAnimation("Alpha")
	fadeInAlpha:SetFromAlpha(0)
	fadeInAlpha:SetToAlpha(1)
	fadeInAlpha:SetDuration(.3)
	
	-- auto hide in 7
	frame.fadeIn:SetScript("OnFinished", function()
		C_Timer.After(7, function() frame.fadeOut:Play() end)
	end)

	-- fade-out effect
	frame.fadeOut = frame:CreateAnimationGroup()
	local fadeOutAlpha = frame.fadeOut:CreateAnimation("Alpha")
	fadeOutAlpha:SetFromAlpha(1)
	fadeOutAlpha:SetToAlpha(0)
	fadeOutAlpha:SetDuration(.3)

	frame.fadeOut:SetScript("OnFinished", function()
		frame:Hide()
	end)

	frame:SetScript("OnShow", function()
		frame.fadeIn:Play()
	end)
	
	ShowPopups()
end


function GRA:CreatePopupWithButton(text, onAccept, onDecline)
	-- GRA:Debug("|cff87CEEBGRA:CreatePopup: |r" .. text)
	local frame = CreateFrame("Frame", nil, nil, "BackdropTemplate")
	GRA:StylizeFrame(frame, {.1, .1, .1, .95}, nil, {11, -11, -11, 11})
	frame:SetSize(200, 50)
	frame:EnableMouse(true)
	frame:SetFrameStrata("DIALOG")
	frame:SetScale(GRA:GetScale())
	frame:Hide()
	table.insert(popups, frame)
	frame.posInTable = #popups
	
	local str = frame:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT")
	str:SetWordWrap(true)
	str:SetSpacing(3)
	str:SetJustifyH("CENTER")
	str:SetText(text)
	str:SetPoint("TOPLEFT", 5, -5)
	str:SetPoint("BOTTOMRIGHT", -5, 20)
	
	-- yes
	local button1 = GRA:CreateButton(frame, L["Yes"], "green", {35, 15}, "GRA_FONT_SMALL")
	button1:SetPoint("BOTTOMRIGHT", -34, 0)
	button1:SetScript("OnClick", function()
		if onAccept then onAccept() end
		frame.fadeOut:Play()
	end)
	
	-- no
	local button2 = GRA:CreateButton(frame, L["No"], "red", {35, 15}, "GRA_FONT_SMALL")
	button2:SetPoint("LEFT", button1, "RIGHT", -1, 0)
	button2:SetScript("OnClick", function()
		if onDecline then onDecline() end
		frame.fadeOut:Play()
	end)

	frame:SetScript("OnHide", function()
		table.remove(popups, frame.posInTable)
		for i = frame.posInTable, #popups do
			popups[i].posInTable = popups[i].posInTable - 1
		end
		C_Timer.After(.2, function() ShowPopups() end)
	end)

	-- fade-in effect
	frame.fadeIn = frame:CreateAnimationGroup()
	local fadeInAlpha = frame.fadeIn:CreateAnimation("Alpha")
	fadeInAlpha:SetFromAlpha(0)
	fadeInAlpha:SetToAlpha(1)
	fadeInAlpha:SetDuration(.3)

	-- fade-out effect
	frame.fadeOut = frame:CreateAnimationGroup()
	local fadeOutAlpha = frame.fadeOut:CreateAnimation("Alpha")
	fadeOutAlpha:SetFromAlpha(1)
	fadeOutAlpha:SetToAlpha(0)
	fadeOutAlpha:SetDuration(.3)

	frame.fadeOut:SetScript("OnFinished", function()
		frame:Hide()
	end)

	frame:SetScript("OnShow", function()
		frame.fadeIn:Play()
	end)
	
	ShowPopups()
end

-- popup altert (without "yes"/"no" button)
-- function GRA:CreatePopupAlert()

-- end

-----------------------------------------
-- data transfer popup
-----------------------------------------
-- retail fix-up (REVIEW.md low items "Permissions and comms"): a close button, a timeout and a failed state,
-- so a transfer that stops (sender left, chat lockdown, dropped chunk) no longer leaves the popup up forever.
--   frame:SetValue(done)                 progress; restarts the timeout
--   frame:SetTimeout(seconds, onTimeout) no progress for that long: show "timed out", call onTimeout
--   frame:SetFailed(reason)              red bar and the reason; hides itself after a while
--   frame:SetText(text)
-- onHide(closedByUser) is called when the popup goes away.
function GRA:CreateDataTransferPopup(text, total, onHide)
	if not total then total = 0 end

	local frame = CreateFrame("Frame", nil, nil, "BackdropTemplate")
	GRA:StylizeFrame(frame, {.1, .1, .1, .95}, nil, {11, -11, -11, 11})
	frame:SetSize(200, 50)
	frame:EnableMouse(true)
	frame:SetFrameStrata("DIALOG")
	frame:SetScale(GRA:GetScale())
	frame:Hide()
	table.insert(popups, frame)
	frame.posInTable = #popups

	local str = frame:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT")
	str:SetWordWrap(true)
	str:SetSpacing(3)
	str:SetJustifyH("CENTER")
	str:SetText(text)
	str:SetPoint("TOPLEFT", 5, -5)
	str:SetPoint("BOTTOMRIGHT", -18, 20)

	local closedByUser
	local closeBtn = GRA:CreateButton(frame, "×", "red", {14, 14}, "GRA_FONT_BUTTON")
	closeBtn:SetPoint("TOPRIGHT", -2, -2)
	closeBtn:SetScript("OnClick", function()
		closedByUser = true
		frame:Hide()
	end)

	local bar = CreateFrame("StatusBar", nil, frame, "BackdropTemplate")
	Mixin(bar, SmoothStatusBarMixin) -- smooth progress: bar:SetSmoothedValue(v)
	bar.tex = bar:CreateTexture()
	bar.tex:SetColorTexture(.5, 1, 0, .8)
	GRA:RegisterStyled("accentTexture", bar.tex, .8)
	bar:SetStatusBarTexture(bar.tex)
	bar:GetStatusBarTexture():SetHorizTile(false)
	bar:SetMinMaxValues(0, total)
	bar:SetValue(0)
	bar:SetHeight(5)
	bar:SetPoint("BOTTOMLEFT", frame, 5, 5)
	bar:SetPoint("BOTTOMRIGHT", frame, -5, 5)

	-- REVIEW: in 9.0, edgeSize = -1 will case a thicker outline
	local border = CreateFrame("Frame", nil, bar, "BackdropTemplate")
	bar.border = border
	border:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8x8", edgeSize=1})
	border:SetBackdropBorderColor(0, 0, 0, 1)
	border:SetPoint("TOPLEFT", -1, 1)
	border:SetPoint("BOTTOMRIGHT", 1, -1)

	bar:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8"})
	bar:SetBackdropColor(.07, .07, .07, .9)

	bar.text = bar:CreateFontString(nil, "OVERLAY", "GRA_FONT_PIXEL")
	bar.text:SetJustifyH("RIGHT")
	bar.text:SetJustifyV("MIDDLE")
	bar.text:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 2)

	local timeoutTimer, timeoutSeconds, onTimeout
	local function StopTimeout()
		if timeoutTimer then timeoutTimer:Cancel() end
		timeoutTimer = nil
	end

	local fading
	local function FadeOutIn(seconds)
		if fading then return end
		fading = true
		C_Timer.After(seconds, function()
			if frame:IsShown() then frame.fadeOut:Play() end
		end)
	end

	bar:SetScript("OnValueChanged", function(self, value)
		-- update text
		bar.text:SetText(math.floor(value) .. "/" .. total)
		-- hide self on finished (5s delayed)
		if total > 0 and bar:GetValue() >= total then
			FadeOutIn(5)
		end
	end)

	local function RestartTimeout()
		StopTimeout()
		if not timeoutSeconds or frame.finished or frame.failed then return end
		timeoutTimer = C_Timer.NewTimer(timeoutSeconds, function()
			timeoutTimer = nil
			if frame.finished or frame.failed then return end
			frame:SetFailed(L["Timed out: no data for %d seconds."]:format(timeoutSeconds))
			if onTimeout then onTimeout() end
		end)
	end

	function frame:SetText(t)
		text = t
		str:SetText(t)
	end

	function frame:SetTotal(t)
		total = t or 0
		bar:SetMinMaxSmoothedValue(0, total)
	end

	function frame:SetValue(value)
		if frame.failed then return end
		if total > 0 and value >= total then
			frame.finished = true
			StopTimeout()
		else
			RestartTimeout()
		end
		bar:SetSmoothedValue(value)
	end

	function frame:SetTimeout(seconds, func)
		timeoutSeconds, onTimeout = seconds, func
		RestartTimeout()
	end

	function frame:SetFailed(reason)
		if frame.failed then return end
		frame.failed = true
		StopTimeout()
		bar.tex:SetColorTexture(1, .2, .2, .8)
		frame:SetHeight(65)
		str:SetText(text .. "\n|cffff4040" .. (reason or L["Transfer failed."]) .. "|r")
		FadeOutIn(15)
	end

	-- test
	function frame:Test(testMode)
		if testMode then
			local increase = true
			frame:SetScript("OnUpdate", function()
				local newValue
				if increase then
					newValue = bar:GetValue()+1
				else
					newValue = bar:GetValue()-1
				end

				if newValue >= total then
					newValue = total
					increase = false
				elseif newValue <= 0 then
					newValue = 0
					increase = true
				end
				bar:SetValue(newValue)
			end)
		else
			frame:SetScript("OnUpdate", nil)
		end
	end

	frame:SetScript("OnHide", function()
		StopTimeout()
		table.remove(popups, frame.posInTable)
		for i = frame.posInTable, #popups do
			popups[i].posInTable = popups[i].posInTable - 1
		end
		C_Timer.After(.2, function() ShowPopups() end)
		if onHide then
			local func = onHide
			onHide = nil -- once
			func(closedByUser)
		end
	end)

	-- fade-in effect
	frame.fadeIn = frame:CreateAnimationGroup()
	local fadeInAlpha = frame.fadeIn:CreateAnimation("Alpha")
	fadeInAlpha:SetFromAlpha(0)
	fadeInAlpha:SetToAlpha(1)
	fadeInAlpha:SetDuration(.3)

	-- fade-out effect
	frame.fadeOut = frame:CreateAnimationGroup()
	local fadeOutAlpha = frame.fadeOut:CreateAnimation("Alpha")
	fadeOutAlpha:SetFromAlpha(1)
	fadeOutAlpha:SetToAlpha(0)
	fadeOutAlpha:SetDuration(.3)

	frame.fadeOut:SetScript("OnFinished", function()
		frame:Hide()
	end)

	frame:SetScript("OnShow", function()
		frame.fadeIn:Play()
	end)
	
	ShowPopups()

	return frame
end

-----------------------------------------
-- data transfer popup (sender-side)
-----------------------------------------
--[===[
local sendPopups, sendPopupsIndex = {}, {}
local function ShowSendPopups()
	for k, n in pairs(sendPopupsIndex) do
		sendPopups[n]:ClearAllPoints()
		if k % 14 == 1 then
			sendPopups[n]:SetPoint("TOPRIGHT", gra.mainFrame, "TOPLEFT", - 82 * math.modf(k / 14) - 2, 21)
		else
			sendPopups[n]:SetPoint("TOP", sendPopups[sendPopupsIndex[k - 1]], "BOTTOM", 0, -2)
		end
		-- validate
		if not sendPopups[n]:IsShown() then
			sendPopups[n]:Show()
			sendPopups[n].fadeIn:Play()
		end
	end
end

function GRA:CheckSendFinished()
	if #sendPopupsIndex == 0 then
		return true
	else
		return false
	end
end

function GRA:CreateDataTransferSendPopup(name, total, onHide)
	if sendPopups[name] then return sendPopups[name] end -- exists

	if not total then total = 0 end

	local frame = CreateFrame("Frame", nil, gra.mainFrame)
	GRA:StylizeFrame(frame, {.1, .1, .1, .95}, nil, {11, -11, -11, 11})
	frame:SetSize(80, 29)
	frame:EnableMouse(true)
	frame:SetFrameStrata("DIALOG")
	frame:Hide()
	LPP:PixelPerfectScale(frame)
	table.insert(sendPopupsIndex, name)
	frame.posInTable = #sendPopupsIndex
	sendPopups[name] = frame

	local str = frame:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT")
	str:SetWordWrap(true)
	str:SetSpacing(3)
	str:SetJustifyH("CENTER")
	str:SetText(GRA:GetClassColoredName(name, select(2, UnitClass(name))))
	str:SetPoint("TOPLEFT", 5, -5)
	str:SetPoint("TOPRIGHT", -5, -5)

	local bar = CreateFrame("StatusBar", nil, frame)
	Mixin(bar, SmoothStatusBarMixin)
	bar.tex = bar:CreateTexture()
	bar.tex:SetColorTexture(.5, 1, 0, .8)
	GRA:RegisterStyled("accentTexture", bar.tex, .8)
	bar:SetStatusBarTexture(bar.tex)
	bar:GetStatusBarTexture():SetHorizTile(false)
	bar:SetMinMaxValues(0, total)
	bar:SetValue(0)
	bar:SetHeight(3)
	bar:SetPoint("BOTTOMLEFT", frame, 5, 5)
	bar:SetPoint("BOTTOMRIGHT", frame, -5, 5)
	bar:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = -1})
	bar:SetBackdropColor(.07, .07, .07, .9)
	bar:SetBackdropBorderColor(0, 0, 0, 1)

	bar:SetScript("OnValueChanged", function()
		if bar:GetValue() == total then
			C_Timer.After(5, function()
        		frame.fadeOut:Play()
			end)
		end
	end)

	function frame:SetValue(value)
		bar:SetSmoothedValue(value)
	end

	-- test
	function frame:Test(testMode)
		if testMode then
			local increase = true
			frame:SetScript("OnUpdate", function()
				local newValue
				if increase then
					newValue = bar:GetValue()+1
				else
					newValue = bar:GetValue()-1
				end

				if newValue >= total then
					newValue = total
					increase = false
				elseif newValue <= 0 then
					newValue = 0
					increase = true
				end
				bar:SetValue(newValue)
			end)
		else
			frame:SetScript("OnUpdate", nil)
		end
	end

		-- fade-in effect
	frame.fadeIn = frame:CreateAnimationGroup()
	local fadeInAlpha = frame.fadeIn:CreateAnimation("Alpha")
	fadeInAlpha:SetFromAlpha(0)
	fadeInAlpha:SetToAlpha(1)
	fadeInAlpha:SetDuration(.3)

	-- frame.fadeIn:SetScript("OnFinished", function()
	-- 	frame:Show()
	-- end)

	-- fade-out effect
	frame.fadeOut = frame:CreateAnimationGroup()
	local fadeOutAlpha = frame.fadeOut:CreateAnimation("Alpha")
	fadeOutAlpha:SetFromAlpha(1)
	fadeOutAlpha:SetToAlpha(0)
	fadeOutAlpha:SetDuration(.3)

	frame.fadeOut:SetScript("OnFinished", function()
		frame:Hide()

		table.remove(sendPopupsIndex, frame.posInTable)
		sendPopups = GRA:RemoveElementsByKeys(sendPopups, {name})
		for i = frame.posInTable, #sendPopupsIndex do
			sendPopups[sendPopupsIndex[i]].posInTable = sendPopups[sendPopupsIndex[i]].posInTable - 1
		end
		C_Timer.After(.2, function() ShowSendPopups() end)
		if onHide then onHide() end
	end)

	-- frame:SetScript("OnHide", function()
	-- end)

	-- frame:SetScript("OnShow", function()
	-- 	frame.fadeIn:Play()
	-- end)

	ShowSendPopups()

	return frame
end
]===]

-----------------------------------------
-- static popup dialog
-- retail fix-up (REVIEW.md M21): there is one shared frame, but requests are queued. A new question
-- waits until the open one is answered instead of silently replacing it ("Receive data" arriving
-- while "Track This Raid" is open used to discard the track question).
--
-- GRA:CreateStaticPopup(title, text, onAccept, onDecline, options)
-- options (optional table):
--   key        a request with the same key replaces the one queued or on screen (no duplicate questions)
--   width      popup width (default 220)
--   checkboxes {{text = "...", detail = "...", checked = true, disabled = false}, ...}
--              shown under the text; reset for every request
-- onAccept(checked) and onDecline(checked) get {true/false, ...}, one entry per checkbox.
-----------------------------------------
local staticQueue = {}
local staticCurrent -- request on screen
local ShowStaticRequest

local function CreateStaticPopupFrame()
	local popup = CreateFrame("Frame", "GRA_StaticPopup", nil, "BackdropTemplate")
	gra.staticPopup = popup
	popup:Hide()
	GRA:StylizeFrame(popup, {.1, .1, .1, .95}, nil, {10, -10, -10, 10})
	popup:SetSize(220, 100)
	popup:SetPoint("CENTER", 0, 100)
	popup:SetFrameStrata("DIALOG")
	popup:SetFrameLevel(20)
	popup:SetToplevel(true)
	popup:SetScale(GRA:GetScale())
	popup:EnableMouse(true)

	popup.titleFS = popup:CreateFontString(nil, "OVERLAY", "GRA_FONT_NORMAL")
	popup.titleFS:SetJustifyH("LEFT")
	popup.titleFS:SetPoint("TOPLEFT", 10, -5)
	popup.titleFS:SetPoint("TOPRIGHT", -50, -5)

	-- "+2" when more questions are waiting
	popup.queueFS = popup:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	popup.queueFS:SetJustifyH("RIGHT")
	popup.queueFS:SetPoint("TOPRIGHT", -10, -7)
	popup.queueFS:SetTextColor(.6, .6, .6)

	popup.sep = popup:CreateTexture()
	popup.sep:SetHeight(1)
	popup.sep:SetColorTexture(.5, 1, 0, .7)
	GRA:RegisterStyled("accentTexture", popup.sep, .7)
	popup.sep:SetPoint("TOPLEFT", 5, -20)
	popup.sep:SetPoint("TOPRIGHT", -5, -20)

	local shadow = popup:CreateTexture()
	shadow:SetHeight(1)
	shadow:SetColorTexture(0, 0, 0, 1)
	shadow:SetPoint("TOPLEFT", popup.sep, 1, -1)
	shadow:SetPoint("TOPRIGHT", popup.sep, 1, -1)

	popup.textFS = popup:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	popup.textFS:SetWordWrap(true)
	popup.textFS:SetSpacing(3)
	popup.textFS:SetJustifyH("LEFT")
	popup.textFS:SetJustifyV("MIDDLE")
	popup.textFS:SetPoint("TOPLEFT", 10, -30)
	popup.textFS:SetPoint("TOPRIGHT", -10, -30)

	popup.checkRows = {}

	-- no
	popup.button2 = GRA:CreateButton(popup, L["No"], "red", {45, 18}, "GRA_FONT_SMALL")
	popup.button2:SetPoint("BOTTOMRIGHT")

	-- yes
	popup.button1 = GRA:CreateButton(popup, L["Yes"], "green", {45, 18}, "GRA_FONT_SMALL")
	popup.button1:SetPoint("RIGHT", popup.button2, "LEFT", 1, 0)

	-- the text wraps only once the frame is laid out: measure for a moment after each request
	popup.UpdateHeight = function()
		local h = 30 + popup.textFS:GetStringHeight()
		for _, row in ipairs(popup.checkRows) do
			if row.cb:IsShown() then
				h = h + 8 + 16
				if row.detail:IsShown() then h = h + 2 + row.detail:GetStringHeight() end
			end
		end
		h = GRA:Round(h + 30)
		popup:SetHeight(h > 100 and h or 100)
	end

	popup:SetScript("OnShow", function()
		LPP:PixelPerfectPoint(popup)
	end)

	popup:SetScript("OnHide", function()
		popup:SetScript("OnUpdate", nil)
		staticCurrent = nil
		-- next question (a moment later, so a click doesn't fall through to it)
		C_Timer.After(.2, function()
			if staticCurrent or popup:IsShown() then return end
			local nextRequest = table.remove(staticQueue, 1)
			if nextRequest then ShowStaticRequest(nextRequest) end
		end)
	end)

	return popup
end

local function GetCheckRow(popup, i)
	local row = popup.checkRows[i]
	if not row then
		row = {}
		row.cb = GRA:CreateCheckButton(popup, "", nil, nil, "GRA_FONT_SMALL")
		row.detail = popup:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
		row.detail:SetWordWrap(true)
		row.detail:SetSpacing(2)
		row.detail:SetJustifyH("LEFT")
		row.detail:SetTextColor(.7, .7, .7)
		row.detail:SetPoint("TOPLEFT", row.cb, "BOTTOMLEFT", 18, -2)
		row.detail:SetPoint("RIGHT", popup, -10, 0)
		popup.checkRows[i] = row
	end
	return row
end

local function GetChecked(popup)
	local checked = {}
	for i, row in ipairs(popup.checkRows) do
		if not row.cb:IsShown() then break end
		checked[i] = (row.cb:IsEnabled() and row.cb:GetChecked()) and true or false
	end
	return checked
end

local function UpdateQueueHint(popup)
	popup.queueFS:SetText(#staticQueue > 0 and ("+" .. #staticQueue) or "")
end

ShowStaticRequest = function(req)
	local popup = gra.staticPopup or CreateStaticPopupFrame()
	staticCurrent = req
	local options = req.options

	popup:SetWidth(options.width or 220)
	popup.titleFS:SetText(req.title)
	popup.textFS:SetText(req.text)
	UpdateQueueHint(popup)

	-- checkboxes: reset every row, then fill the ones this request uses
	for _, row in ipairs(popup.checkRows) do
		row.cb:Hide()
		row.detail:Hide()
	end
	local last = popup.textFS
	for i, opt in ipairs(options.checkboxes or {}) do
		local row = GetCheckRow(popup, i)
		row.cb:ClearAllPoints()
		if last == popup.textFS then
			row.cb:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -8)
		else
			row.cb:SetPoint("TOPLEFT", last, "BOTTOMLEFT", -18, -8)
		end
		row.cb.label:SetText(opt.text or "")
		row.cb:SetHitRectInsets(0, -row.cb.label:GetStringWidth(), 0, 0)
		row.cb:SetEnabled(not opt.disabled)
		row.cb:SetChecked(not opt.disabled and opt.checked and true or false)
		if opt.disabled then
			row.cb.label:SetTextColor(.5, .5, .5)
		else
			row.cb.label:SetTextColor(1, 1, 1)
		end
		row.cb:Show()
		-- the detail line is always shown (empty when there is none): the next row anchors to it
		row.detail:SetText(opt.detail or "")
		row.detail:Show()
		last = row.detail
	end

	popup:SetScript("OnUpdate", popup.UpdateHeight)
	C_Timer.After(.2, function()
		if staticCurrent == req then popup:SetScript("OnUpdate", nil) popup.UpdateHeight() end
	end)

	popup.button1:SetScript("OnClick", function()
		local checked = GetChecked(popup)
		popup:Hide()
		if req.onAccept then req.onAccept(checked) end
	end)

	popup.button2:SetScript("OnClick", function()
		local checked = GetChecked(popup)
		popup:Hide()
		if req.onDecline then req.onDecline(checked) end
	end)

	popup:Show()
end

function GRA:CreateStaticPopup(title, text, onAccept, onDecline, options)
	local req = {title = title, text = text, onAccept = onAccept, onDecline = onDecline, options = options or {}}
	local key = req.options.key

	if key then
		-- the same question again: replace it, don't ask twice
		if staticCurrent and staticCurrent.options.key == key then
			ShowStaticRequest(req)
			return
		end
		for i, q in ipairs(staticQueue) do
			if q.options.key == key then
				staticQueue[i] = req
				return
			end
		end
	end

	if staticCurrent then
		table.insert(staticQueue, req)
		UpdateQueueHint(gra.staticPopup)
		return
	end

	ShowStaticRequest(req)
end

-----------------------------------------
-- create popup (delete/edit/... confirm) with mask
-----------------------------------------
-- onCancel (optional): called when "No" is clicked (not when the popup is just hidden)
function GRA:CreateConfirmPopup(parent, width, text, onAccept, mask, onCancel)
	if not parent.confirmPopup then -- not init
		parent.confirmPopup = CreateFrame("Frame", nil, parent, "BackdropTemplate")
		parent.confirmPopup:SetSize(width, 100)
		GRA:StylizeFrame(parent.confirmPopup, {.05, .05, .05, .95}, {0, .7, 1, .7})
		parent.confirmPopup:SetFrameStrata("DIALOG")
		parent.confirmPopup:SetFrameLevel(2)
		parent.confirmPopup:Hide()
		
		parent.confirmPopup:SetScript("OnHide", function()
			parent.confirmPopup:Hide()
			-- hide mask
			if mask and parent.mask then parent.mask:Hide() end
			-- hide check button if exists, reset height
			-- if parent.confirmPopup.cb then
			-- 	parent.confirmPopup.cb:ClearAllPoints()
			-- 	parent.confirmPopup.cb:Hide()
			-- 	parent.confirmPopup:SetHeight(50)
			-- end
		end)

		parent.confirmPopup:SetScript("OnShow", function ()
			C_Timer.After(.2, function()
				parent.confirmPopup:SetScript("OnUpdate", nil)
			end)
		end)
		
		parent.confirmPopup.text = parent.confirmPopup:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
		parent.confirmPopup.text:SetWordWrap(true)
		parent.confirmPopup.text:SetSpacing(3)
		parent.confirmPopup.text:SetJustifyH("CENTER")
		parent.confirmPopup.text:SetPoint("TOPLEFT", 5, -8)
		parent.confirmPopup.text:SetPoint("TOPRIGHT", -5, -8)

		-- yes
		parent.confirmPopup.button1 = GRA:CreateButton(parent.confirmPopup, L["Yes"], "green", {35, 15}, "GRA_FONT_SMALL")
		-- button1:SetPoint("BOTTOMRIGHT", -45, 0)
		parent.confirmPopup.button1:SetPoint("BOTTOMRIGHT", -34, 0)
		parent.confirmPopup.button1:SetBackdropBorderColor(0, .7, 1, .7)
		-- no
		parent.confirmPopup.button2 = GRA:CreateButton(parent.confirmPopup, L["No"], "red", {35, 15}, "GRA_FONT_SMALL")
		parent.confirmPopup.button2:SetPoint("LEFT", parent.confirmPopup.button1, "RIGHT", -1, 0)
		parent.confirmPopup.button2:SetBackdropBorderColor(0, .7, 1, .7)
		
		-- TODO: add check button on confirmPopup
		--[[
		function parent.confirmPopup:SetCheckButton(label, onClick)
			if not parent.confirmPopup.cb then -- create
				parent.confirmPopup.cb = GRA:CreateCheckButton(parent.confirmPopup, label, {r=.7, g=.7, b=.7}, onClick, "GRA_FONT_SMALL")
			else -- reuse
				parent.confirmPopup.cb.label:SetText(label)
				parent.confirmPopup.cb.onClick = onClick
			end
			
			-- space for check button
			parent.confirmPopup:SetHeight(70)
			parent.confirmPopup.cb:SetPoint("TOPLEFT", parent.confirmPopup, GRA:Round((width-(parent.confirmPopup.cb.label:GetStringWidth()+32))/2), -25)
			parent.confirmPopup.cb:SetChecked(false)
			parent.confirmPopup.cb:Show()
		end
		]]
	end

	if mask then -- show mask?
		GRA:CreateMask(parent)
	end

	parent.confirmPopup.button1:SetScript("OnClick", function()
		if onAccept then onAccept() end
		-- hide mask
		if mask and parent.mask then parent.mask:Hide() end
		parent.confirmPopup:Hide()
	end)

	parent.confirmPopup.button2:SetScript("OnClick", function()
		if onCancel then onCancel() end
		-- hide mask
		if mask and parent.mask then parent.mask:Hide() end
		parent.confirmPopup:Hide()
	end)
	
	parent.confirmPopup:SetWidth(width)
	parent.confirmPopup.text:SetText(text)

	-- update height
	parent.confirmPopup:SetScript("OnUpdate", function(self, elapsed)
		local newHeight = parent.confirmPopup.text:GetStringHeight() + 30
		parent.confirmPopup:SetHeight(newHeight)
	end)

	parent.confirmPopup:ClearAllPoints() -- prepare for SetPoint()
	parent.confirmPopup:Show()

	return parent.confirmPopup
end

-----------------------------------------
-- create popup with two custom buttons
-----------------------------------------
function GRA:CreateCustomPopup(parent, width, text, buttons, mask)
	if not parent.customPopup then -- not init
		parent.customPopup = CreateFrame("Frame", nil, parent, "BackdropTemplate")
		parent.customPopup:SetSize(width, 100)
		GRA:StylizeFrame(parent.customPopup, {.05, .05, .05, .95}, {0, .7, 1, .7})
		parent.customPopup:SetFrameStrata("DIALOG")
		parent.customPopup:SetFrameLevel(2)
		parent.customPopup:Hide()
		
		parent.customPopup:SetScript("OnHide", function()
			parent.customPopup:Hide()
			-- hide mask
			if mask and parent.mask then parent.mask:Hide() end
		end)

		parent.customPopup:SetScript("OnShow", function ()
			C_Timer.After(.2, function()
				parent.customPopup:SetScript("OnUpdate", nil)
			end)
		end)
		
		parent.customPopup.text = parent.customPopup:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
		parent.customPopup.text:SetWordWrap(true)
		parent.customPopup.text:SetSpacing(3)
		parent.customPopup.text:SetJustifyH("CENTER")
		parent.customPopup.text:SetPoint("TOPLEFT", 5, -8)
		parent.customPopup.text:SetPoint("TOPRIGHT", -5, -8)

		-- button1
		parent.customPopup.button1 = GRA:CreateButton(parent.customPopup, buttons[1].text, "green", {width/2, 15}, "GRA_FONT_SMALL")
		parent.customPopup.button1:SetPoint("BOTTOMLEFT")
		parent.customPopup.button1:SetBackdropBorderColor(0, .7, 1, .7)
		-- button2
		parent.customPopup.button2 = GRA:CreateButton(parent.customPopup, buttons[2].text, "red", {35, 15}, "GRA_FONT_SMALL")
		parent.customPopup.button2:SetPoint("LEFT", parent.customPopup.button1, "RIGHT", -1, 0)
		parent.customPopup.button2:SetPoint("RIGHT")
		parent.customPopup.button2:SetBackdropBorderColor(0, .7, 1, .7)
	end

	if mask then -- show mask?
		GRA:CreateMask(parent)
	end

	parent.customPopup.button1:SetText(buttons[1].text)
	parent.customPopup.button1:SetScript("OnClick", function()
		buttons[1].onClick()
		-- hide mask
		if mask and parent.mask then parent.mask:Hide() end
		parent.customPopup:Hide()
	end)
	
	parent.customPopup.button2:SetText(buttons[2].text)
	parent.customPopup.button2:SetScript("OnClick", function()
		buttons[2].onClick()
		-- hide mask
		if mask and parent.mask then parent.mask:Hide() end
		parent.customPopup:Hide()
	end)
	
	parent.customPopup:SetWidth(width)
	parent.customPopup.text:SetText(text)

	-- update height
	parent.customPopup:SetScript("OnUpdate", function(self, elapsed)
		local newHeight = parent.customPopup.text:GetStringHeight() + 30
		parent.customPopup:SetHeight(newHeight)
	end)

	parent.customPopup:ClearAllPoints() -- prepare for SetPoint()
	parent.customPopup:Show()
	
	return parent.customPopup
end

-----------------------------------------
-- popup selector
-----------------------------------------
function GRA:CreatePopupSelector(parent, width, items, orientation)
	if not gra.popupSelector then
		gra.popupSelector = CreateFrame("Frame", "GRA_PopupSelector", nil, "BackdropTemplate")
		GRA:StylizeFrame(gra.popupSelector)
		gra.popupSelector:SetFrameStrata("DIALOG")

		gra.popupSelector:SetScript("OnHide", function(self)
			self:Hide()
		end)
	end

	-- buttons are kept per text, color and width and reused (REVIEW.md M22)
	if not gra.popupSelector.buttons then gra.popupSelector.buttons = {} end
	for _, b in pairs(gra.popupSelector.buttons) do
		b:ClearAllPoints()
		b:Hide()
		b.item = nil
	end

	local last
	for _, item in pairs(items) do
		local key = item.text .. "\001" .. tostring(item.color) .. "\001" .. width
		local b = gra.popupSelector.buttons[key]
		if not b then
			b = GRA:CreateButton(gra.popupSelector, item.text, item.color, {width, 20})
			b:SetPushedTextOffset(0, 0)
			b:SetScript("OnClick", function(self)
				if self.item then self.item.onClick() end
				gra.popupSelector:Hide()
			end)
			gra.popupSelector.buttons[key] = b
		end
		b.item = item
		b:Show()
		if last then
			if orientation == "VERTICAL" then
				b:SetPoint("TOP", last, "BOTTOM", 0, 1)
			else
				b:SetPoint("LEFT", last, "RIGHT", -1, 0)
			end
		else
			if orientation == "VERTICAL" then
				b:SetPoint("TOP")
			else
				b:SetPoint("LEFT")
			end
		end
		last = b
	end

	if orientation == "VERTICAL" then
		gra.popupSelector:SetSize(width, #items * 19 + 1)
	else
		gra.popupSelector:SetSize(#items * (width-1) + 1, 20)
	end
	gra.popupSelector:ClearAllPoints()
	gra.popupSelector:SetParent(parent)
	gra.popupSelector:Show()

	return gra.popupSelector
end

-----------------------------------------
-- popup edit box
-----------------------------------------
function GRA:CreatePopupEditBox(parent, width, height, onClick)
	if not gra.popupEditBox then
		gra.popupEditBox = CreateFrame("Frame", "GRA_PopupEditBox", nil, "BackdropTemplate")
		gra.popupEditBox:SetSize(width, height)
		GRA:StylizeFrame(gra.popupEditBox, {.1, .1, .1, .9}, {.5, 1, 0, .7})
		
		gra.popupEditBox:SetScript("OnHide", function(self)
			self:Hide() -- hide self when parent hides
		end)

		local eb = CreateFrame("EditBox", nil, gra.popupEditBox, "BackdropTemplate")
		gra.popupEditBox.editBox = eb
		eb:SetFontObject("GRA_FONT_TEXT")
		eb:SetMultiLine(false)
		eb:SetMaxLetters(0)
		eb:SetHeight(height-2)
		eb:SetTextInsets(5, 5, 0, 0)
		GRA:StylizeFrame(eb, {.1, .1, .1, .9})
		
		local cancelBtn = GRA:CreateButton(gra.popupEditBox, "×", "red", {height-2, height-2}, "GRA_FONT_BUTTON")
		gra.popupEditBox.cancelBtn = cancelBtn
		cancelBtn:SetPoint("RIGHT", -1, 0)
		cancelBtn:SetScript("OnClick", function()
			-- PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
			eb:SetText("")
			gra.popupEditBox:Hide()
		end)

		-- retail fix-up: the "√" glyph is missing from the font (showed as a box), use the game's checkmark
		local acceptBtn = GRA:CreateButton(gra.popupEditBox, "", "green", {height-2, height-2}, "GRA_FONT_SMALL")
		gra.popupEditBox.acceptBtn = acceptBtn
		local check = acceptBtn:CreateTexture(nil, "OVERLAY")
		check:SetAtlas("common-icon-checkmark")
		check:SetPoint("CENTER")
		check:SetSize(height-8, height-8)
		acceptBtn:SetPoint("RIGHT", cancelBtn, "LEFT", 1, 0)

		eb:SetPoint("TOPLEFT", 1, -1)
		eb:SetPoint("BOTTOMRIGHT", acceptBtn, "BOTTOMLEFT", 1, 0)
		
		eb:SetScript("OnEscapePressed", function()
			eb:SetText("")
			gra.popupEditBox:Hide()
		end)
		
		eb:SetScript("OnEnterPressed", function()
			acceptBtn:Click("LeftButton", true) -- click acceptBtn
		end)

		function gra.popupEditBox:SetText(text)
			eb:SetText(text)
		end
	end
	
	gra.popupEditBox.acceptBtn:SetScript("OnClick", function()
		-- PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
		-- GRA:Debug("editbox: " .. gra.popupEditBox.editBox:GetText())
		if onClick then onClick(string.trim(gra.popupEditBox.editBox:GetText())) end
		gra.popupEditBox:Hide()
		gra.popupEditBox.editBox:SetText("")
	end)
	
	-- set parent(for hiding) & size
	gra.popupEditBox:ClearAllPoints()
	gra.popupEditBox:SetParent(parent)
	gra.popupEditBox:SetSize(width, height)
	gra.popupEditBox:Show()
	
	gra.popupEditBox:SetFrameStrata("DIALOG")
	return gra.popupEditBox
end

local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

-----------------------------------------
-- skin
-----------------------------------------
function GRA:StylizeFrame(frame, color, border, shadowOffset)
	if not color or type(color) ~= "table" then
		color = {.1, .1, .1, .9}
	end
	
	if not border or type(border) ~= "table" then
		border = {0, 0, 0, 1}
	end

	frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1})
    frame:SetBackdropColor(unpack(color))
	frame:SetBackdropBorderColor(unpack(border))

	if shadowOffset then -- frame shadow
		local shadow = CreateFrame("Frame", nil, frame, "BackdropTemplate")
		shadow:SetBackdrop({edgeFile = "Interface\\Addons\\GuildRaidAttendance\\Media\\shadow.tga", edgeSize = 15})
		shadow:SetBackdropBorderColor(0, 0, 0, .5)
		shadow:SetPoint("TOP", 0, shadowOffset[1])
		shadow:SetPoint("BOTTOM", 0, shadowOffset[2])
		shadow:SetPoint("LEFT", shadowOffset[3], 0)
		shadow:SetPoint("RIGHT", shadowOffset[4], 0)
		shadow:SetFrameStrata("LOW")
		frame.graShadow = shadow
	end
	GRA:RegisterStyled(shadowOffset and "popup" or "panel", frame)
end

-----------------------------------------
-- frame
-----------------------------------------
function GRA:CreateFrame(title, name, parent, width, height)
	local f = CreateFrame("Frame", name, parent, "BackdropTemplate")
	f:Hide()
	GRA:StylizeFrame(f, nil, nil, {32, -11, -11, 11})
	f:EnableMouse(true)
	f:SetSize(width, height)
	-- side panels of the main window keep its height when it is resized
	if parent and parent == gra.mainFrame then
		parent:HookScript("OnSizeChanged", function(_, _, h) f:SetHeight(h) end)
	end

	f.header = CreateFrame("Frame", nil, f, "BackdropTemplate")
	f.header:EnableMouse(true)
	GRA:StylizeFrame(f.header, {.1, .1, .1, 1})
	f.header:SetPoint("TOPLEFT", f, 0, 21)
	f.header:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, -1)

	f.header.text = f.header:CreateFontString(nil, "OVERLAY", "GRA_FONT_NORMAL")
	f.header.text:SetText(title)
	f.header.text:SetPoint("CENTER", f.header)

	f.header.closeBtn = GRA:CreateButton(f.header, "×", "red", {16, 16}, "GRA_FONT_BUTTON")
	f.header.closeBtn:SetPoint("RIGHT", f.header, -4, 0)
	f.header.closeBtn:SetScript("OnClick", function() f:Hide() end)

	GRA:RegisterStyled("window", f)
	return f
end

function GRA:CreateMovableFrame(title, name, width, height, font, frameStrata, frameLevel)
	local f = CreateFrame("Frame", name, nil, "BackdropTemplate")
	f:EnableMouse(true)
	-- f:SetResizable(false)
	f:SetMovable(true)
	f:SetUserPlaced(true)
	f:SetFrameStrata(frameStrata or "HIGH")
	f:SetFrameLevel(frameLevel or 1)
	f:SetClampedToScreen(true)
	f:SetSize(width, height)
	f:SetPoint("CENTER")
	f:Hide()
	LPP:PixelPerfectScale(f)
	GRA:StylizeFrame(f, nil, nil, {31, -10, -10, 10})
	if name then table.insert(UISpecialFrames, name) end -- Escape closes the window (retail fix-up)
	
	-- header
	local header = CreateFrame("Frame", nil, f, "BackdropTemplate")
	f.header = header
	header:EnableMouse(true)
	header:SetClampedToScreen(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", function() f:StartMoving() end)
	header:SetScript("OnDragStop", function() f:StopMovingOrSizing() LPP:PixelPerfectPoint(f) end)
	header:SetPoint("LEFT")
	header:SetPoint("RIGHT")
	header:SetPoint("BOTTOM", f, "TOP", 0, -1)
	header:SetHeight(22)
	-- header:SetPoint("TOPLEFT", f, 0, 21)
	-- header:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, -1)
	GRA:StylizeFrame(header, {.1, .1, .1, 1})
	
	header.text = header:CreateFontString(nil, "OVERLAY", font or "GRA_FONT_NORMAL")
	header.text:SetText(title)
	header.text:SetPoint("CENTER", header)
	
	header.closeBtn = GRA:CreateButton(header, "×", "red", {16, 16}, "GRA_FONT_BUTTON")
	header.closeBtn:SetPoint("RIGHT", header, -4, 0)
	header.closeBtn:SetScript("OnClick", function() f:Hide() end)

	GRA:RegisterStyled("window", f)
	return f
end

-----------------------------------------
-- change frame size with animation
-----------------------------------------
function GRA:ChangeSizeWithAnimation(frame, targetWidth, targetHeight, startFunc, endFunc, noRepoint)
    if startFunc then startFunc() end
	
	local currentHeight = frame:GetHeight()
	local currentWidth = frame:GetWidth()
	targetWidth = targetWidth or currentWidth
	targetHeight = targetHeight or currentHeight

	local diffH = (targetHeight - currentHeight) / 6
	local diffW = (targetWidth - currentWidth) / 6
	
	local animationTimer
	animationTimer = C_Timer.NewTicker(.025, function()
		if diffW ~= 0 then
			if diffW > 0 then
				currentWidth = math.min(currentWidth + diffW, targetWidth)
			else
				currentWidth = math.max(currentWidth + diffW, targetWidth)
			end
			frame:SetWidth(currentWidth)
		end

		if diffH ~= 0 then
			if diffH > 0 then
				currentHeight = math.min(currentHeight + diffH, targetHeight)
			else
				currentHeight = math.max(currentHeight + diffH, targetHeight)
			end
			frame:SetHeight(currentHeight)
		end

        if currentWidth == targetWidth and currentHeight == targetHeight then
            animationTimer:Cancel()
            animationTimer = nil
			if endFunc then endFunc() end
			if not noRepoint then LPP:PixelPerfectPoint(frame) end -- already point to another frame
        end
    end)
end

-----------------------------------------
-- SetTooltip
-----------------------------------------
local function SetTooltip(widget, anchor, x, y, ...)
	local tooltips = {...}

	widget.ShowTooltip = function()
		GRA_Tooltip:SetOwner(widget, anchor or "ANCHOR_TOP", x or 0, y or 0)
		GRA_Tooltip:AddLine(tooltips[1])
		for i = 2, #tooltips do
			GRA_Tooltip:AddLine("|cffffffff" .. tooltips[i])
		end
		GRA_Tooltip:Show()
	end

	widget.HideTooltip = function()
		GRA_Tooltip:Hide()
	end

	if #tooltips ~= 0 then
		widget:HookScript("OnEnter", function(self)
			self.ShowTooltip()
		end)
		widget:HookScript("OnLeave", function(self)
			self.HideTooltip()
		end)
	end
end

-----------------------------------------
-- editbox 2017-06-21 10:19:33
-----------------------------------------
function GRA:CreateEditBox(parent, width, height, isNumeric, font)
	if not font then font = "GRA_FONT_TEXT" end

	local eb = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
	GRA:StylizeFrame(eb, {.1, .1, .1, .9})
	eb:SetFontObject(font)
	eb:SetMultiLine(false)
	eb:SetMaxLetters(0)
	eb:SetJustifyH("LEFT")
	eb:SetJustifyV("MIDDLE")
	eb:SetWidth(width or 0)
	eb:SetHeight(height or 0)
	eb:SetTextInsets(5, 5, 0, 0)
	eb:SetAutoFocus(false)
	eb:SetNumeric(isNumeric)
	eb:SetScript("OnEscapePressed", function() eb:ClearFocus() end)
	eb:SetScript("OnEnterPressed", function() eb:ClearFocus() end)
	eb:SetScript("OnEditFocusGained", function() eb:HighlightText() end)
	eb:SetScript("OnEditFocusLost", function() eb:HighlightText(0, 0) end)
	eb:SetScript("OnDisable", function() eb:SetTextColor(.7, .7, .7, 1) end)
	eb:SetScript("OnEnable", function() eb:SetTextColor(1, 1, 1, 1) end)

	return eb
end

-----------------------------------------
-- button
-----------------------------------------
function GRA:CreateButton(parent, text, buttonColor, size, font, noBorder, ...)
	if not font then font = "GRA_FONT_SMALL" end

	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	if parent then b:SetFrameLevel(parent:GetFrameLevel()+1) end
	b:SetText(text)
	b:SetSize(unpack(size))
	
	local color, hoverColor
	if buttonColor == "red" then
		color = {.6, .1, .1, .6}
		hoverColor = {.6, .1, .1, 1}
	elseif buttonColor == "red-hover" then
		color = {.1, .1, .1, 1}
		hoverColor = {.6, .1, .1, 1}
	elseif buttonColor == "green" then
		color = {.1, .6, .1, .6}
		hoverColor = {.1, .6, .1, 1}
	elseif buttonColor == "green-hover" then
		color = {.1, .1, .1, 1}
		hoverColor = {.1, .6, .1, 1}
	elseif buttonColor == "cyan" then
		color = {0, .9, .9, .6}
		hoverColor = {0, .9, .9, 1}
	elseif buttonColor == "blue" then
		color = {0, .5, .8, .6}
		hoverColor = {0, .5, .8, 1}
	elseif buttonColor == "blue-hover" then
		color = {.1, .1, .1, 1}
		hoverColor = {0, .5, .8, 1}
	elseif buttonColor == "yellow" then
		color = {.7, .7, 0, .6}
		hoverColor = {.7, .7, 0, 1}
	elseif buttonColor == "yellow-hover" then
		color = {.1, .1, .1, 1}
		hoverColor = {.7, .7, 0, 1}
	elseif buttonColor == "chartreuse" then
		color = {.5, 1, 0, .6}
		hoverColor = {.5, 1, 0, .8}
	elseif buttonColor == "magenta" then
		color = {.6, .1, .6, .6}
		hoverColor = {.6, .1, .6, 1}
	elseif buttonColor == "transparent" then -- drop down item
		color = {0, 0, 0, 0}
		hoverColor = {.5, 1, 0, .7}
	elseif buttonColor == "transparent-white" then -- drop down item
		color = {0, 0, 0, 0}
		hoverColor = {.4, .4, .4, .7}
	elseif buttonColor == "transparent-light" then -- list button
		color = {0, 0, 0, 0}
		hoverColor = {.5, 1, 0, .5}
	elseif buttonColor == "Credit" then
		color = {.1, .6, .95, .4}
		hoverColor = {.1, .6, .95, .65}
	elseif buttonColor == "Award" then
		color = {.1, .95, .2, .4}
		hoverColor = {.1, .95, .2, .65}
	elseif buttonColor == "Penalize" then
		color = {.95, .17, .2, .4}
		hoverColor = {.95, .17, .2, .65}
	elseif buttonColor == "none" then
		color = {0, 0, 0, 0}
	else
		color = {.1, .1, .1, .7}
		hoverColor = {.5, 1, 0, .6}
	end

	-- keep color & hoverColor
	b.color = color
	b.hoverColor = hoverColor

	local s = b:GetFontString()
	if s then
		s:SetWordWrap(false)
		-- s:SetWidth(size[1])
		s:SetPoint("LEFT")
		s:SetPoint("RIGHT")
	end
	
	if noBorder then
		b:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8"})
	else
		b:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = {left=1,top=1,right=1,bottom=1}})
	end
	
	if buttonColor and string.find(buttonColor, "transparent") then -- drop down item
		-- b:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8"})
		if s then
			s:SetJustifyH("LEFT")
			s:SetPoint("LEFT", 5, 0)
			s:SetPoint("RIGHT", -5, 0)
		end
		b:SetBackdropBorderColor(1, 1, 1, 0)
		b:SetPushedTextOffset(0, 0)
	else
    	b:SetBackdropBorderColor(0, 0, 0, 1)
		b:SetPushedTextOffset(0, -1)
	end


	b:SetBackdropColor(unpack(color)) 
	b:SetDisabledFontObject("GRA_FONT_SMALL_DISABLED")
    b:SetNormalFontObject(font)
	b:SetHighlightFontObject(font)
	
	if buttonColor ~= "none" then
		b:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(hoverColor)) end)
		b:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(color)) end)
	end
	
	-- click sound
	b:SetScript("PostClick", function() PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON) end)

	SetTooltip(b, "ANCHOR_TOP", 0, 1, ...)

	GRA:RegisterStyled("button", b, buttonColor, size and size[1], size and size[2])
	return b
end

-----------------------------------------
-- button group
-----------------------------------------
function GRA:CreateButtonGroup(func, ...)
	local buttons = {...}
	local function HighlightButton(name)
		for _, b in ipairs(buttons) do
			if name == b.name then
				b:SetBackdropColor(unpack(b.hoverColor))
				b:SetScript("OnEnter", function()
					if b.ShowTooltip then b.ShowTooltip() end
				end)
				b:SetScript("OnLeave", function()
					if b.HideTooltip then b.HideTooltip() end
				end)
			else
				b:SetBackdropColor(unpack(b.color))
				b:SetScript("OnEnter", function() 
					if b.ShowTooltip then b.ShowTooltip() end
					b:SetBackdropColor(unpack(b.hoverColor))
				end)
				b:SetScript("OnLeave", function() 
					if b.HideTooltip then b.HideTooltip() end
					b:SetBackdropColor(unpack(b.color))
				end)
			end
		end
	end
	buttons.HighlightButton = HighlightButton

	for _, b in ipairs(buttons) do
		b.name = b:GetText()
		b:SetScript("OnClick", function()
			HighlightButton(b.name)
			func(b.name)
		end)
	end

	return buttons
end

-----------------------------------------
-- square item button
-----------------------------------------
function GRA:CreateIconButton(parent, width, height, texture)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = {left=1,top=1,right=1,bottom=1}})
    b:SetBackdropBorderColor(0, 0, 0, 1)
	b:SetSize(width, height)

    b.tex = b:CreateTexture()
    b.tex:SetTexCoord(.08, .92, .08, .92)
    b.tex:SetSize(width - 2, height - 2)
    b.tex:SetPoint("CENTER")
	if texture then
		b.tex:SetTexture(texture)
	end
	
	function b:SetIcon(texture)
		b.tex:SetTexture(texture)
	end
	
	return b
end

-----------------------------------------
-- check button
-----------------------------------------
function GRA:CreateCheckButton(parent, label, color, onClick, font, ...)
	-- InterfaceOptionsCheckButtonTemplate --> FrameXML\InterfaceOptionsPanels.xml line 19
	-- OptionsBaseCheckButtonTemplate -->  FrameXML\OptionsPanelTemplates.xml line 10
	
	local cb = CreateFrame("CheckButton", nil, parent)
	cb.onClick = onClick
	cb:SetScript("OnClick", function(self)
		PlaySound(self:GetChecked() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
		if cb.onClick then cb.onClick(self:GetChecked() and true or false, self) end
	end)
	
	if font then
		cb.label = cb:CreateFontString(nil, "ARTWORK", font)
	else
		cb.label = cb:CreateFontString(nil, "ARTWORK", "GRA_FONT_TEXT")
	end
	cb.label:SetText(label)
	cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
	if color then
		cb.label:SetTextColor(color.r, color.g, color.b)
	end
	
	cb:SetSize(16, 16)
	cb:SetHitRectInsets(0, -cb.label:GetStringWidth(), 0, 0)
	
	cb:SetNormalTexture([[Interface\AddOns\GuildRaidAttendance\Media\CheckBox\CheckBox-Normal-16x16]])
	-- cb:SetPushedTexture()
	cb:SetHighlightTexture([[Interface\AddOns\GuildRaidAttendance\Media\CheckBox\CheckBox-Highlight-16x16]], "ADD")
	cb:SetCheckedTexture([[Interface\AddOns\GuildRaidAttendance\Media\CheckBox\CheckBox-Checked-16x16]])
	cb:SetDisabledCheckedTexture([[Interface\AddOns\GuildRaidAttendance\Media\CheckBox\CheckBox-DisabledChecked-16x16]])
	
	SetTooltip(cb, "ANCHOR_TOPLEFT", 0, 0, ...)

	GRA:RegisterStyled("checkbox", cb)
	return cb
end

-----------------------------------------
-- slider 2017-06-12 10:37:48
-----------------------------------------
-- Interface\FrameXML\OptionsPanelTemplates.xml, line 76, OptionsSliderTemplate
function GRA:CreateSlider(parent, unit, low, high, length, step, onValueChangedFn, afterValueChangedFn, orientation)
    if not step then step = 1 end
	if not orientation then orientation = "HORIZONTAL" end
    local slider = CreateFrame("Slider", nil, parent, "BackdropTemplate")
	GRA:StylizeFrame(slider)
    slider:SetMinMaxValues(low, high)
	slider:SetValue(low)
    slider:SetValueStep(step)
	slider:SetObeyStepOnDrag(true)
	slider:SetOrientation(orientation)

	if unit and orientation == "HORIZONTAL" then
		slider.text = slider:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
		slider.text:SetText(slider:GetValue() .. " " .. unit)
		slider.text:SetPoint("LEFT", slider, "RIGHT", 5, 0)
	end

	if orientation == "VERTICAL" then
		slider:SetSize(6, length)
		slider:SetThumbTexture([[Interface\AddOns\GuildRaidAttendance\Media\ThumbTextureV]])
	else
		slider:SetSize(length, 6)
		slider:SetThumbTexture([[Interface\AddOns\GuildRaidAttendance\Media\ThumbTextureH]])
	end
	
    -- if tooltip then slider.tooltipText = tooltip end

    slider:SetScript("OnValueChanged", function(self, value)
		if unit and orientation == "HORIZONTAL" then slider.text:SetText(value .. " " .. unit) end
        if onValueChangedFn then onValueChangedFn(value) end
	end)
	
	slider:SetScript("OnMouseUp", function(self, button)
		if afterValueChangedFn then afterValueChangedFn(slider:GetValue()) end
	end)
	
	return slider
end

-----------------------------------------
-- progress bar
-----------------------------------------
function GRA:CreateProgressBar(frame, width, height, maxValue, func, showText, texture, color)
	local bar = CreateFrame("StatusBar", nil, frame, "BackdropTemplate")

	if not color then color = {.5, 1, 0, .8} end
	if not texture then
		bar:SetStatusBarTexture(bar:CreateTexture())
		bar:GetStatusBarTexture():SetColorTexture(unpack(color))
	else
		bar:SetStatusBarTexture(texture)
		bar:SetStatusBarColor(unpack(color))
	end
	
	bar:GetStatusBarTexture():SetHorizTile(false)

	-- REVIEW: in 9.0, edgeSize = -1 will case a thicker outline
	local border = CreateFrame("Frame", nil, bar, "BackdropTemplate")
	bar.border = border
	border:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8x8", edgeSize=1})
	border:SetBackdropBorderColor(0, 0, 0, 1)
	border:SetPoint("TOPLEFT", -1, 1)
	border:SetPoint("BOTTOMRIGHT", 1, -1)

	bar:SetWidth(width)
	bar:SetHeight(height)
	bar:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8x8"})
	bar:SetBackdropColor(.07, .07, .07, .9)

	if showText then
		bar.text = bar:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
		bar.text:SetJustifyH("CENTER")
		bar.text:SetJustifyV("MIDDLE")
		bar.text:SetPoint("CENTER")
		bar.text:SetText("0%")
	end

	-- smooth progress: Blizzard's SmoothStatusBarMixin (replaces LibSmoothStatusBar-1.0).
	-- Progress goes through bar:SetSmoothedValue(v); bar:SetValue(v) jumps straight there.
	Mixin(bar, SmoothStatusBarMixin)
	bar:SetMinMaxSmoothedValue(0, maxValue)
	bar:SetValue(0)

	function bar:SetMaxValue(m)
		maxValue = m
		bar:SetMinMaxSmoothedValue(0, m)
	end
	
	function bar:Reset()
		bar:ResetSmoothedValue(0) -- drop a pending target, back to 0 at once
	end

	bar:SetScript("OnValueChanged", function(self, value)
		if showText then
			bar.text:SetText(format("%d%%", value / maxValue * 100))
		end
		
		if value == maxValue then
			if func then func() end
		end
	end)

	-- bar:SetScript("OnHide", function()
	-- 	bar:SetValue(0)
	-- end)

	return bar
end

-----------------------------------------
-- raid hours editbox
-----------------------------------------
function GRA:CreateRaidHoursEditBox(parent, rstFunc, retFunc)
	local raidStartTimeEditBox = GRA:CreateEditBox(parent, 49, 20, false, "GRA_FONT_SMALL")
	raidStartTimeEditBox:SetJustifyH("CENTER")

	local raidEndTimeEditBox = GRA:CreateEditBox(parent, 49, 20, false, "GRA_FONT_SMALL")
	raidEndTimeEditBox:SetJustifyH("CENTER")
	
	local rstConfirmBtn = GRA:CreateButton(raidStartTimeEditBox, L["OK"], "blue", {20, 20}, "GRA_FONT_SMALL")
	rstConfirmBtn:SetPoint("LEFT", raidStartTimeEditBox, "RIGHT", -1, 0)
	rstConfirmBtn:Hide()
	rstConfirmBtn:SetScript("OnClick", function()
		local h, m = string.split(":", raidStartTimeEditBox:GetText())
		local startTime = string.format("%02d", h) .. ":" .. string.format("%02d", m)
		raidStartTimeEditBox:SetText(startTime)
		
		if rstFunc then rstFunc(startTime) end

		raidStartTimeEditBox:ClearFocus()
		rstConfirmBtn:Hide()
	end)
	
	-- rst validation
	raidStartTimeEditBox:SetScript("OnTextChanged", function(self, userInput)
		if not userInput then return end
		-- check time validity
		local h, m = string.split(":", raidStartTimeEditBox:GetText())
		h, m = tonumber(h), tonumber(m)
		if h and m and h >= 0 and h <= 23 and m >= 0 and m <= 59 then
			rstConfirmBtn:Show()
			raidStartTimeEditBox:SetBackdropBorderColor(0, 0, 0, 1)
		else
			rstConfirmBtn:Hide()
			raidStartTimeEditBox:SetBackdropBorderColor(1, 0, 0, 1)
		end
	end)
	
	-- if has tooltip
	raidStartTimeEditBox:SetScript("OnLeave", function() GRA_Tooltip:Hide() end)
	
	-- next OnShow, its data MUST be valid
	raidStartTimeEditBox:SetScript("OnHide", function()
		rstConfirmBtn:Hide()
		raidStartTimeEditBox:SetBackdropBorderColor(0, 0, 0, 1)
	end)
	
	local retConfirmBtn = GRA:CreateButton(raidEndTimeEditBox, L["OK"], "blue", {20, 20}, "GRA_FONT_SMALL")
	retConfirmBtn:SetPoint("LEFT", raidEndTimeEditBox, "RIGHT", -1, 0)
	retConfirmBtn:Hide()
	retConfirmBtn:SetScript("OnClick", function()
		local h, m = string.split(":", raidEndTimeEditBox:GetText())
		local endTime = string.format("%02d", h) .. ":" .. string.format("%02d", m)
		raidEndTimeEditBox:SetText(endTime)
	
		if retFunc then retFunc(endTime) end
		
		raidEndTimeEditBox:ClearFocus()
		retConfirmBtn:Hide()
	end)
	
	-- ret validation
	raidEndTimeEditBox:SetScript("OnTextChanged", function(self, userInput)
		if not userInput then return end
		-- check time validity
		local h, m = string.split(":", raidEndTimeEditBox:GetText())
		h, m = tonumber(h), tonumber(m)
		if h and m and h >= 0 and h <= 23 and m >= 0 and m <= 59 then
			retConfirmBtn:Show()
			raidEndTimeEditBox:SetBackdropBorderColor(0, 0, 0, 1)
		else
			retConfirmBtn:Hide()
			raidEndTimeEditBox:SetBackdropBorderColor(1, 0, 0, 1)
		end
	end)
	
	-- if has tooltip
	raidEndTimeEditBox:SetScript("OnLeave", function() GRA_Tooltip:Hide() end)
	
	-- next OnShow, its data MUST be valid
	raidEndTimeEditBox:SetScript("OnHide", function()
		retConfirmBtn:Hide()
		raidEndTimeEditBox:SetBackdropBorderColor(0, 0, 0, 1)
	end)

	return raidStartTimeEditBox, raidEndTimeEditBox, rstConfirmBtn, retConfirmBtn
end

-----------------------------------------
-- Attendance Bar (MemberAttendanceFrame)
-----------------------------------------
-- member attendance bar; the member attendance frame pools them and refills one with bar:SetData (REVIEW.md M22)
function GRA:CreateAttendanceBar(frame, width, raidDate, attendance, attendanceRate, joinTime, leaveTime, startTime, endTime, isSitOut, note)
	local baseBar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	baseBar:SetSize(width, 20)
	baseBar.raidDate = baseBar:CreateFontString(nil, "OVERLAY", "GRA_FONT_GRID")
	baseBar.raidDate:SetPoint("LEFT", 5, 0)
	GRA:StylizeFrame(baseBar, {.7, .7, .7, .1})
	
	local bottomBar = CreateFrame("Frame", nil, baseBar, "BackdropTemplate")
	bottomBar:SetHeight(20)
	bottomBar:SetPoint("LEFT", 120, 0)
	bottomBar:SetPoint("RIGHT", -40, 0)
	bottomBar.startTime = baseBar:CreateFontString(nil, "OVERLAY", "GRA_FONT_GRID")
	bottomBar.startTime:SetPoint("RIGHT", bottomBar, "LEFT", -5, 0)
	bottomBar.startTime:SetTextColor(.7, .7, .7, 1)
	bottomBar.endTime = baseBar:CreateFontString(nil, "OVERLAY", "GRA_FONT_GRID")
	bottomBar.endTime:SetPoint("LEFT", bottomBar, "RIGHT", 5, 0)
	bottomBar.endTime:SetTextColor(.7, .7, .7, 1)
	GRA:StylizeFrame(bottomBar, {.5, .5, .5, .1})

	local topBar = CreateFrame("Frame", nil, bottomBar, "BackdropTemplate")
	topBar:SetHeight(20)
	topBar.ar = topBar:CreateFontString(nil, "OVERLAY", "GRA_FONT_GRID") -- TODO: 中文
	topBar.ar:SetPoint("CENTER")
	-- topBar.joinTime = topBar:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	-- topBar.joinTime:SetPoint("LEFT", 5, 0)
	-- topBar.leaveTime = topBar:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	-- topBar.leaveTime:SetPoint("RIGHT", -5, 0)

	-- tooltip
	bottomBar:SetScript("OnEnter", function()
		if baseBar.joinTime then
			GRA_Tooltip:SetOwner(bottomBar, "ANCHOR_TOP", 0, -1)
			GRA_Tooltip:AddLine(L["Attendance Detail"])
			GRA_Tooltip:AddLine("|cffFFFFFF" .. GRA:SecondsToTime(baseBar.joinTime) .. " - " .. GRA:SecondsToTime(baseBar.leaveTime))
			if baseBar.note then GRA_Tooltip:AddLine("|cffFFFFFF" .. baseBar.note) end
			GRA_Tooltip:Show()
		end

		topBar:SetBackdropColor(topBar.r, topBar.g, topBar.b, .45)
		bottomBar:SetBackdropColor(.5, .5, .5, .25)
	end)
	bottomBar:SetScript("OnLeave", function()
		GRA_Tooltip:Hide()
		topBar:SetBackdropColor(topBar.r, topBar.g, topBar.b, topBar.a)
		bottomBar:SetBackdropColor(.5, .5, .5, .1)
	end)

	function baseBar:SetData(rd, att, rate, jt, lt, st, et, iSO, nt)
		baseBar.joinTime, baseBar.leaveTime, baseBar.startTime, baseBar.endTime, baseBar.note = jt, lt, st, et, nt

		local weekday, weekdayN = GRA:DateToWeekday(rd, true)
		baseBar.raidDate:SetText(GRA:FormatDate(rd) .. ((weekdayN == gra.RAID_LOCKOUTS_RESET) and (" " .. gra.colors.firebrick.s) or " ") .. weekday)

		-- set text
		bottomBar.startTime:SetText(GRA:SecondsToTime(st))
		bottomBar.endTime:SetText(GRA:SecondsToTime(et))

		if jt then
			topBar.ar:SetText(tonumber(format("%.1f", rate * 100)) .. "%")
		elseif att == "ONLEAVE" then
			topBar.ar:SetText(nt)
		else
			topBar.ar:SetText("")
		end

		-- color
		if iSO then
			GRA:StylizeFrame(topBar, {0, .6, 1, .2})
		elseif att == "PRESENT" then
			GRA:StylizeFrame(topBar, {0, 1, 0, .2})
		elseif att == "PARTIAL" then
			GRA:StylizeFrame(topBar, {1, 1, 0, .2})
		elseif att == "ONLEAVE" then
			GRA:StylizeFrame(topBar, {1, 0, 1, .2})
		elseif att == "ABSENT" then
			GRA:StylizeFrame(topBar, {1, 0, 0, .2})
		else
			GRA:StylizeFrame(topBar, {0, 0, 0, 0}, {0, 0, 0, 0})
		end

		topBar.r, topBar.g, topBar.b, topBar.a = topBar:GetBackdropColor()
		baseBar:Refresh()
	end

	function baseBar:Refresh()
		local jt, lt, st, et = baseBar.joinTime, baseBar.leaveTime, baseBar.startTime, baseBar.endTime
		topBar:ClearAllPoints()
		topBar.ar:ClearAllPoints()
		topBar.ar:SetPoint("CENTER")
		if jt then
			local duration = et - st
			local p = bottomBar:GetWidth() / duration
			if jt > st then
				topBar:SetPoint("LEFT", floor((jt - st) * p + .5), 0)
			else
				topBar:SetPoint("LEFT")
			end

			if lt < st then -- leave BEFORE start
				topBar:SetPoint("RIGHT", bottomBar, "LEFT")
				topBar.ar:ClearAllPoints()
				topBar.ar:SetPoint("LEFT", 5, 0)
			elseif lt < et then -- normal PARTIAL
				topBar:SetPoint("RIGHT", floor((lt - et) * p + .5), 0)
			else
				topBar:SetPoint("RIGHT")
			end
		else
			topBar:SetPoint("LEFT")
			topBar:SetPoint("RIGHT")
		end
	end

	baseBar:SetScript("OnSizeChanged", function()
		baseBar:Refresh()
	end)

	if raidDate then
		baseBar:SetData(raidDate, attendance, attendanceRate, joinTime, leaveTime, startTime, endTime, isSitOut, note)
	end

	return baseBar
end

-----------------------------------------
-- Date Picker
-----------------------------------------
function GRA:CreateDatePicker(parent, width, height, onDateChanged, color)
	local datePicker = GRA:CreateButton(parent, "Date Picker", color, {width, height}, "GRA_FONT_GRID")
	
	local yearSet, monthSet, daySet, year, month, numDays, firstWeekday
	
	function datePicker:SetDate(d)
		local t, tbl = GRA:DateToSeconds(d)
		datePicker:SetText(GRA:FormatDate(t))
		numDays, firstWeekday = GRA:GetAbsMonthInfo(tbl.month, tbl.year)
		yearSet, monthSet, daySet = tbl.year, tbl.month, tbl.day
		year = yearSet
		month = monthSet
	end

	function datePicker:GetDate()
		return yearSet..string.format("%02d", monthSet)..string.format("%02d", daySet)
	end

	-- self init
	datePicker:SetDate(GRA:Date())

	local calendar = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	calendar:Hide()
	calendar:EnableMouse(true)
	calendar:SetSize(190, 155)
	calendar:SetFrameStrata("DIALOG")
	calendar:SetPoint("BOTTOM", datePicker, "TOP", 0, 1)
	GRA:StylizeFrame(calendar)

	-- year month selector
	local pMonth = GRA:CreateButton(calendar, "<", nil, {28, 20}, "GRA_FONT_GRID")
	local dateFS = calendar:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	local nMonth = GRA:CreateButton(calendar, ">", nil, {28, 20}, "GRA_FONT_GRID")
	pMonth:SetPoint("TOPLEFT")
	nMonth:SetPoint("TOPRIGHT")
	dateFS:SetPoint("LEFT", pMonth, "RIGHT")
	dateFS:SetPoint("RIGHT", nMonth, "LEFT")

	-- header
	local last = nil
	local headers = {}
	for i = 1, 7 do
		local w = {L["Sun"], L["Mon"], L["Tue"], L["Wed"], L["Thu"], L["Fri"], L["Sat"]}
		local s = calendar:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
		table.insert(headers, s)
		s:SetText(w[i])
		s:SetWidth(28)

		if last then
			s:SetPoint("LEFT", last, "RIGHT", -1, 0)
		else
			s:SetPoint("TOPLEFT", 0, -25)
		end
		last = s
	end

	local dateBtns = {}
	for i = 1, 42 do
		dateBtns[i] = GRA:CreateButton(calendar, "", nil, {28, 20}, "GRA_FONT_GRID")
		dateBtns[i]:SetScript("OnClick", function(self)
			calendar:Hide()
			-- date string 20170728
			local d = year..string.format("%02d", month)..string.format("%02d", self:GetText())
			-- set selected (highlight)
			datePicker:SetDate(d)
			if onDateChanged then onDateChanged(d) end
		end)

		if i == 1 then
			dateBtns[i]:SetPoint("TOPLEFT", 0, -40)
		elseif i % 7 == 1 then
			-- local y = -(math.modf(i / 7) * 19) - 40
			-- dateBtns[i]:SetPoint("TOPLEFT", 0, y)
			dateBtns[i]:SetPoint("TOP", dateBtns[i - 7], "BOTTOM", 0, 1)
		else
			dateBtns[i]:SetPoint("LEFT", dateBtns[i - 1], "RIGHT", -1, 0)
		end
	end

	local function FillCalendar()
		dateFS:SetText(GRA:GetMonthNames(false, GRA_FORCE_ENGLISH)[month] .. ", " .. year)

		local d = 1
		for i = 1, 42 do
			if i < firstWeekday or i >= firstWeekday + numDays then
				dateBtns[i]:SetEnabled(false)
				dateBtns[i]:SetText("")
			else
				dateBtns[i]:SetEnabled(true)
				dateBtns[i]:SetText(d)

				if yearSet == year and monthSet == month and daySet == d then -- highlight selected
					dateBtns[i]:GetFontString():SetTextColor(unpack(gra.colors.firebrick.tf))
				elseif _G[GRA_R_RaidLogs][year..string.format("%02d", month)..string.format("%02d", d)] then -- highlight days with logs
					dateBtns[i]:GetFontString():SetTextColor(unpack(gra.colors.yellow.tf))
				else
					dateBtns[i]:GetFontString():SetTextColor(1, 1, 1)
				end
				d = d + 1
			end
		end

		-- update header color (raid day)
		for i, header in pairs(headers) do
			if GRA:TContains(_G[GRA_R_Config]["raidInfo"]["days"], i) then
				header:SetTextColor(unpack(gra.colors.firebrick.tf))
			else
				header:SetTextColor(1, 1, 1)
			end
		end
	end

	calendar:SetScript("OnShow", function()
		FillCalendar()
	end)

	-- previous month
	pMonth:SetScript("OnClick", function()
		month = month - 1
		if month == 0 then
			year = year - 1
			month = 12
		end
		numDays, firstWeekday = GRA:GetAbsMonthInfo(month, year)
		FillCalendar()
	end)

	-- next month
	nMonth:SetScript("OnClick", function()
		month = month + 1
		if month == 13 then
			year = year + 1
			month = 1
		end
		numDays, firstWeekday = GRA:GetAbsMonthInfo(month, year)
		FillCalendar()
	end)

	datePicker:SetScript("OnClick", function()
		if calendar:IsVisible() then
			calendar:Hide()
		else
			calendar:Show()
		end
	end)

	datePicker:SetScript("OnHide", function() calendar:Hide() end)

	function datePicker:Resize(cWidth, cHeight, bWidth, bHeight)
		calendar:SetSize(cWidth, cHeight)
		pMonth:SetSize(bWidth, bHeight)
		nMonth:SetSize(bWidth, bHeight)
		headers[1]:SetPoint("TOPLEFT", 0, -25-(gra.size.height-20))
		for _, s in pairs(headers) do
			s:SetWidth(bWidth)
		end
		for _, b in pairs(dateBtns) do
			b:SetSize(bWidth, bHeight)
		end
		dateBtns[1]:SetPoint("TOPLEFT", 0, -40-(gra.size.height-20))
	end

	return datePicker
end

-----------------------------------------
-- attendance sheet frame 2017-07-28 11:48:11
-----------------------------------------
function GRA:CreateGrid(frame, width, text, color, highlight, ...)
	local grid = CreateFrame("Button", nil, frame, "BackdropTemplate")
	grid:SetSize(width, gra.size.height)
	grid:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = {left=1,top=1,right=1,bottom=1}})
	if color then
		grid:SetBackdropColor(unpack(color))
	else
		grid:SetBackdropColor(0, 0, 0, 0)
	end
	grid:SetBackdropBorderColor(0, 0, 0, 0)

	grid:SetText(text)
	grid:GetFontString():SetWidth(width)
	if not string.find(text, "\n") then
		grid:GetFontString():SetWordWrap(false)
	end
	grid:SetPushedTextOffset(0, 0)
	grid:SetNormalFontObject("GRA_FONT_SMALL")

	-- save current color
	grid.bColor = {grid:GetBackdropColor()}

	function grid:Highlight()
		grid:SetBackdropColor(grid.bColor[1], grid.bColor[2], grid.bColor[3], .6)
		if frame:GetObjectType() == "Button" then frame:Highlight() end
	end
		
	function grid:Unhighlight()
		grid:SetBackdropColor(unpack(grid.bColor))
		if frame:GetObjectType() == "Button" then frame:Unhighlight() end
	end

	if highlight then -- highlight onMouseOver
		grid:SetScript("OnEnter", function() grid:Highlight() end)
		grid:SetScript("OnLeave", function() grid:Unhighlight() end)
	end

	if frame:GetObjectType() == "Button" then -- used for row highlight
		grid:SetFrameLevel(6)
		-- grid:HookScript("OnEnter", function() frame:Highlight() end)
		-- grid:HookScript("OnLeave", function() frame:Unhighlight() end)

		function grid:SetAttendance(att)
			if att == nil then
				grid:SetBackdropColor(.7, .7, .7, .1)
			elseif att == "IGNORED" then
				grid:SetBackdropColor(.7, .7, .7, .1)
				-- local tex = grid:CreateTexture()
				-- tex:SetColorTexture(0, 0, 0, 1)
				-- tex:SetSize(10, 1)
				-- tex:SetPoint("CENTER")
			elseif att == "PRESENT" then
				grid:SetBackdropColor(0, 1, 0, .2)
			elseif att == "PARTIAL" then
				grid:SetBackdropColor(1, 1, 0, .2)
			elseif att == "ABSENT" then
				grid:SetBackdropColor(1, 0, 0, .2)
			else  -- on leave
				grid:SetBackdropColor(1, 0, 1, .2)
			end

			-- save current color
			grid.bColor = {grid:GetBackdropColor()}
		end

		grid.noteMark = grid:CreateTexture()
		grid.noteMark:SetTexture([[Interface\AddOns\GuildRaidAttendance\Media\mark]])
		grid.noteMark:SetAlpha(.7)
		grid.noteMark:SetPoint("TOPRIGHT")
		grid.noteMark:Hide()
		function grid:ShowNoteMark(s)
			if s then
				grid.noteMark:Show()
			else
				grid.noteMark:Hide()
			end
		end

		grid.sitOutMark = grid:CreateTexture()
		grid.sitOutMark:SetTexture([[Interface\AddOns\GuildRaidAttendance\Media\sitOut]])
		grid.sitOutMark:SetAlpha(.7)
		grid.sitOutMark:SetPoint("BOTTOMLEFT")
		grid.sitOutMark:Hide()
		function grid:ShowSitOutMark(s)
			if s then
				grid.sitOutMark:Show()
			else
				grid.sitOutMark:Hide()
			end
		end
	end

	-- grid.onEnter = grid:GetScript("OnEnter")
	-- grid.onLeave = grid:GetScript("OnLeave")

	SetTooltip(grid, "ANCHOR_TOPLEFT", 0, 0, ...)

	return grid
end

-- A date cell of the attendance sheet (retail fix-up): one colour texture, no border, no text, marks made
-- when first shown. A wide sheet has thousands of cells, and with a 9-piece backdrop each the game stopped
-- drawing the scroll frame. The grid lines are drawn once per column by the sheet (Attendance.lua) and
-- once per row by the row's border and alt lines. Same methods as the grids of GRA:CreateGrid.
function GRA:CreateDateCell(row)
	local grid = CreateFrame("Button", nil, row)
	grid:SetSize(gra.size.grid_dates, gra.size.height)
	grid:SetFrameLevel(6)
	grid.bg = grid:CreateTexture(nil, "BACKGROUND")
	grid.bg:SetPoint("TOPLEFT", 1, -1)
	grid.bg:SetPoint("BOTTOMRIGHT", -1, 1)

	function grid:SetBackdropColor(r, g, b, a)
		grid.bg:SetColorTexture(r, g, b, a or 1)
		grid.color = {r, g, b, a or 1}
	end
	function grid:GetBackdropColor() return unpack(grid.color) end
	function grid:SetBackdropBorderColor() end
	function grid:SetText() end -- cells show colours and marks only

	local ATT_COLORS = {
		IGNORED = {.7, .7, .7, .1}, PRESENT = {0, 1, 0, .2}, PARTIAL = {1, 1, 0, .2},
		ABSENT = {1, 0, 0, .2}, ONLEAVE = {1, 0, 1, .2},
	}
	function grid:SetAttendance(att)
		local c = att == nil and ATT_COLORS.IGNORED or ATT_COLORS[att] or ATT_COLORS.ONLEAVE
		grid:SetBackdropColor(c[1], c[2], c[3], c[4])
		grid.bColor = {c[1], c[2], c[3], c[4]}
	end
	grid:SetAttendance(nil)

	function grid:Highlight()
		grid:SetBackdropColor(grid.bColor[1], grid.bColor[2], grid.bColor[3], .6)
		row:Highlight()
	end
	function grid:Unhighlight()
		grid:SetBackdropColor(unpack(grid.bColor))
		row:Unhighlight()
	end

	local function Mark(key, file, point)
		if not grid[key] then
			grid[key] = grid:CreateTexture(nil, "ARTWORK")
			grid[key]:SetTexture(file)
			grid[key]:SetAlpha(.7)
			grid[key]:SetPoint(point)
		end
		return grid[key]
	end
	function grid:ShowNoteMark(s)
		if s then Mark("noteMark", [[Interface\AddOns\GuildRaidAttendance\Media\mark]], "TOPRIGHT"):Show()
		elseif grid.noteMark then grid.noteMark:Hide() end
	end
	function grid:ShowSitOutMark(s)
		if s then Mark("sitOutMark", [[Interface\AddOns\GuildRaidAttendance\Media\sitOut]], "BOTTOMLEFT"):Show()
		elseif grid.sitOutMark then grid.sitOutMark:Hide() end
	end

	return grid
end

-- The sheet keeps its rows in a pool (REVIEW.md M22): a row is refilled with row:SetMain,
-- row:SetDateGridCount and row:AddAlt instead of being created again. Date grids and alt lines are
-- created on demand and kept when the row is reused. Scripts are set once; the sheet stores the
-- tooltip data on the grids and sets row.onDateGridEnter/onDateGridLeave(grid) once per row.
function GRA:CreateRow(frame, width, mainName, onDoubleClick)
	local row = CreateFrame("Button", nil, frame, "BackdropTemplate")
	row:SetFrameLevel(5)
	row:SetSize(width, gra.size.height)
	row:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = {left=1,top=1,right=1,bottom=1}})
	row:SetBackdropColor(0, 0, 0, 0) 
    row:SetBackdropBorderColor(0, 0, 0, 1)
	
	function row:Highlight()
		row:SetBackdropColor(.5, .5, .5, .1)
	end

	function row:Unhighlight()
		row:SetBackdropColor(0, 0, 0, 0)
	end

	row.nameGrid = GRA:CreateGrid(row, gra.size.grid_name, " ", {.7,.7,.7,.1})
	row.nameGrid:SetBackdropBorderColor(0, 0, 0, 1)
	row.nameGrid:GetFontString():ClearAllPoints()
	row.nameGrid:GetFontString():SetPoint("LEFT", 20, 0)
	row.nameGrid:SetNormalFontObject("GRA_FONT_TEXT")
	row.nameGrid:SetPoint("TOPLEFT")
	row.nameGrid:SetScript("OnEnter", row.Highlight)
	row.nameGrid:SetScript("OnLeave", row.Unhighlight)
	row.nameGrid:SetScript("OnDoubleClick", function(self, button)
		if button == "LeftButton" and row.onDoubleClick then
			row.onDoubleClick(row)
		end
	end)

	row.primaryRole = GRA:CreateButton(row.nameGrid, "", "none", {16, 16})
	row.primaryRole:SetAlpha(.7)
	row.primaryRole:SetPoint("LEFT", 2, 0)
	row.primaryRole:SetScript("OnEnter", row.Highlight)
	row.primaryRole:SetScript("OnLeave", row.Unhighlight)

	-- ar 30
	row.ar30Grid = GRA:CreateGrid(row, gra.size.grid_others, " ", {.7,.7,.7,.1}, true)
	row.ar30Grid:SetBackdropBorderColor(0, 0, 0, 1)
	row.ar30Grid:SetNormalFontObject("GRA_FONT_GRID")

	-- ar 60
	row.ar60Grid = GRA:CreateGrid(row, gra.size.grid_others, " ", {.7,.7,.7,.1}, true)
	row.ar60Grid:SetBackdropBorderColor(0, 0, 0, 1)
	row.ar60Grid:SetNormalFontObject("GRA_FONT_GRID")

	-- ar 90
	row.ar90Grid = GRA:CreateGrid(row, gra.size.grid_others, " ", {.7,.7,.7,.1}, true)
	row.ar90Grid:SetBackdropBorderColor(0, 0, 0, 1)
	row.ar90Grid:SetNormalFontObject("GRA_FONT_GRID")

	-- ar season (retail fix-up)
	row.seasonGrid = GRA:CreateGrid(row, gra.size.grid_others, " ", {.7,.7,.7,.1}, true)
	row.seasonGrid:SetBackdropBorderColor(0, 0, 0, 1)
	row.seasonGrid:SetNormalFontObject("GRA_FONT_GRID")

	-- ar lifetime
	row.arLifetimeGrid = GRA:CreateGrid(row, gra.size.grid_others, " ", {.7,.7,.7,.1}, true)
	row.arLifetimeGrid:SetBackdropBorderColor(0, 0, 0, 1)
	row.arLifetimeGrid:SetNormalFontObject("GRA_FONT_GRID")

	-- sitOut lifetime
	row.sitOutGrid = GRA:CreateGrid(row, gra.size.grid_others, " ", {.7,.7,.7,.1}, true)
	row.sitOutGrid:SetBackdropBorderColor(0, 0, 0, 1)
	row.sitOutGrid:SetNormalFontObject("GRA_FONT_GRID")

	local rateGrids = {row.ar30Grid, row.ar60Grid, row.ar90Grid, row.arLifetimeGrid, row.seasonGrid, row.sitOutGrid}

	-- columns: AR(30d) AR(60d) AR(90d) AR(lifetime) SR
	local lastColumn
	function row:SetColumns()
		lastColumn = row.nameGrid
		if GRA_Variables["columns"]["AR_30"] then
			row.ar30Grid:SetPoint("TOPLEFT", lastColumn, "TOPRIGHT", -1, 0)
			row.ar30Grid:Show()
			lastColumn = row.ar30Grid
		else
			row.ar30Grid:Hide()
		end

		if GRA_Variables["columns"]["AR_60"] then
			row.ar60Grid:SetPoint("TOPLEFT", lastColumn, "TOPRIGHT", -1, 0)
			row.ar60Grid:Show()
			lastColumn = row.ar60Grid
		else
			row.ar60Grid:Hide()
		end

		if GRA_Variables["columns"]["AR_90"] then
			row.ar90Grid:SetPoint("TOPLEFT", lastColumn, "TOPRIGHT", -1, 0)
			row.ar90Grid:Show()
			lastColumn = row.ar90Grid
		else
			row.ar90Grid:Hide()
		end

		if GRA_Variables["columns"]["AR_Season"] then
			row.seasonGrid:SetPoint("TOPLEFT", lastColumn, "TOPRIGHT", -1, 0)
			row.seasonGrid:Show()
			lastColumn = row.seasonGrid
		else
			row.seasonGrid:Hide()
		end

		if GRA_Variables["columns"]["AR_Lifetime"] then
			row.arLifetimeGrid:SetPoint("TOPLEFT", lastColumn, "TOPRIGHT", -1, 0)
			row.arLifetimeGrid:Show()
			lastColumn = row.arLifetimeGrid
		else
			row.arLifetimeGrid:Hide()
		end

		if GRA_Variables["columns"]["Sit_Out"] then
			row.sitOutGrid:SetPoint("TOPLEFT", lastColumn, "TOPRIGHT", -1, 0)
			row.sitOutGrid:Show()
			lastColumn = row.sitOutGrid
		else
			row.sitOutGrid:Hide()
		end

		if row.dateGrids[1] then -- dateGrids created
			row.dateGrids[1]:ClearAllPoints()
			row.dateGrids[1]:SetPoint("TOPLEFT", lastColumn, "TOPRIGHT", -1, 0)
		end
	end

	-- row.dateGrids: the date grids in use (1..n); row.allDateGrids: all, kept for reuse
	row.dateGrids, row.allDateGrids = {}, {}
	row:SetColumns()

	-- a main date grid also highlights the same column of the alts
	local function DateGridOnEnter(grid)
		grid:Highlight()
		if row.alts then
			for _, alt in pairs(row.alts) do
				if alt.dateGrids[grid.index] then alt.dateGrids[grid.index]:Highlight() end
			end
		end
		if row.onDateGridEnter then row.onDateGridEnter(grid) end
	end

	local function DateGridOnLeave(grid)
		grid:Unhighlight()
		if row.alts then
			for _, alt in pairs(row.alts) do
				if alt.dateGrids[grid.index] then alt.dateGrids[grid.index]:Unhighlight() end
			end
		end
		if row.onDateGridLeave then row.onDateGridLeave(grid) end
	end

	-- an alt's date grid acts like the main's grid of the same column
	local function AltDateGridOnEnter(grid)
		local mainGrid = row.dateGrids[grid.index]
		if mainGrid then DateGridOnEnter(mainGrid) end
	end

	local function AltDateGridOnLeave(grid)
		local mainGrid = row.dateGrids[grid.index]
		if mainGrid then DateGridOnLeave(mainGrid) end
	end

	-- double-click: the sheet opens the raid log of that day (row.onDateGridDoubleClick(mainGrid, altName))
	local function DateGridOnDoubleClick(grid)
		if row.onDateGridDoubleClick then row.onDateGridDoubleClick(grid, nil) end
	end
	local function AltDateGridOnDoubleClick(grid)
		local mainGrid = row.dateGrids[grid.index]
		if mainGrid and row.onDateGridDoubleClick then row.onDateGridDoubleClick(mainGrid, grid.altName) end
	end

	-- empty a reused date grid (tipDate: tooltip data of the sheet)
	local function ResetDateGrid(grid)
		grid:SetAttendance(nil)
		grid:SetText(" ")
		grid:ShowNoteMark(false)
		grid:ShowSitOutMark(false)
		grid.tipDate = nil
	end

	local function NewDateGrid(index, onEnter, onLeave, onDoubleClick)
		local grid = GRA:CreateDateCell(row)
		grid.index = index
		grid:SetScript("OnEnter", onEnter)
		grid:SetScript("OnLeave", onLeave)
		if onDoubleClick then grid:SetScript("OnDoubleClick", onDoubleClick) end
		return grid
	end

	-- show n date grids (0 in minimal mode); call it before AddAlt
	function row:SetDateGridCount(n)
		wipe(row.dateGrids)
		for i = 1, n do
			local grid = row.allDateGrids[i]
			if not grid then
				grid = NewDateGrid(i, DateGridOnEnter, DateGridOnLeave, DateGridOnDoubleClick)
				if i > 1 then
					grid:SetPoint("LEFT", row.allDateGrids[i-1], "RIGHT", -1, 0)
				end
				row.allDateGrids[i] = grid
			else
				ResetDateGrid(grid)
			end
			if i == 1 then
				grid:ClearAllPoints()
				grid:SetPoint("TOPLEFT", lastColumn, "TOPRIGHT", -1, 0)
			end
			grid:Show()
			row.dateGrids[i] = grid
		end
		for i = n + 1, #row.allDateGrids do
			row.allDateGrids[i]:Hide()
		end
	end
	
	row:SetScript("OnEnter", function(self) self:SetBackdropColor(.5, .5, .5, .1) end)
	row:SetScript("OnLeave", function(self) self:SetBackdropColor(0, 0, 0, 0) end)

	-- alt lines, kept in altFree when the row is cleared
	local altFree = {}
	local function CreateAlt()
		local alt = {dateGrids = {}, allDateGrids = {}}
		alt.nameGrid = GRA:CreateGrid(row, gra.size.grid_name, " ", {.7,.7,.7,.1})
		alt.nameGrid:SetBackdropBorderColor(0, 0, 0, 1)
		alt.nameGrid:GetFontString():ClearAllPoints()
		alt.nameGrid:GetFontString():SetPoint("LEFT", 27, 0) -- alts indented (retail fix-up)
		alt.nameGrid:GetFontString():SetPoint("RIGHT", -2, 0)
		alt.nameGrid:GetFontString():SetWordWrap(false)
		local altMark = alt.nameGrid:CreateTexture(nil, "ARTWORK")
		altMark:SetColorTexture(.6, .6, .6, .8)
		altMark:SetSize(2, gra.size.height - 8)
		altMark:SetPoint("LEFT", 4, 0)
		alt.nameGrid:SetNormalFontObject("GRA_FONT_TEXT")
		alt.nameGrid:SetScript("OnEnter", row.Highlight)
		alt.nameGrid:SetScript("OnLeave", row.Unhighlight)

		alt.primaryRole = GRA:CreateButton(alt.nameGrid, "", "none", {16, 16})
		alt.primaryRole:SetAlpha(.5)
		alt.primaryRole:SetPoint("LEFT", 9, 0)
		alt.primaryRole:SetScript("OnEnter", row.Highlight)
		alt.primaryRole:SetScript("OnLeave", row.Unhighlight)
		-- the line above the alt's date cells (date cells have no borders of their own)
		alt.line = row:CreateTexture(nil, "BORDER")
		alt.line:SetColorTexture(0, 0, 0, 1)
		alt.line:SetHeight(1)
		return alt
	end

	local function SetRowHeight(height)
		row:SetHeight(height)
		for _, g in ipairs(rateGrids) do
			g:SetHeight(height)
		end
	end

	function row:AddAlt(altName)
		if not row.alts then row.alts = {} end
		local alt = table.remove(altFree) or CreateAlt()
		row.alts[altName] = alt

		local altsNum = GRA:Getn(row.alts)
		local offset = - altsNum * gra.size.height + altsNum
		SetRowHeight((altsNum + 1) * gra.size.height - altsNum)
		
		-- nameGrid
		alt.nameGrid:SetText(GRA:GetClassColoredName(altName))
		alt.nameGrid:ClearAllPoints()
		alt.nameGrid:SetPoint("TOP", row.nameGrid, 0, offset)
		alt.nameGrid:Show()

		-- primaryRole
		GRA:SetRoleIcon(alt.primaryRole, _G[GRA_R_Roster][altName]["role"])

		-- dateGrids
		wipe(alt.dateGrids)
		for i = 1, #row.dateGrids do
			local grid = alt.allDateGrids[i]
			if not grid then
				grid = NewDateGrid(i, AltDateGridOnEnter, AltDateGridOnLeave, AltDateGridOnDoubleClick)
				if i > 1 then
					grid:SetPoint("LEFT", alt.allDateGrids[i-1], "RIGHT", -1, 0)
				end
				alt.allDateGrids[i] = grid
			else
				ResetDateGrid(grid)
			end
			if i == 1 then
				grid:ClearAllPoints()
				grid:SetPoint("TOP", row.dateGrids[1], "TOP", 0, offset)
			end
			grid.altName = altName
			grid:Show()
			alt.dateGrids[i] = grid
		end
		for i = #row.dateGrids + 1, #alt.allDateGrids do
			alt.allDateGrids[i]:Hide()
		end
		alt.line:ClearAllPoints()
		if alt.dateGrids[1] then
			alt.line:SetPoint("TOPLEFT", alt.dateGrids[1], "TOPLEFT")
			alt.line:SetPoint("TOPRIGHT", alt.dateGrids[#alt.dateGrids], "TOPRIGHT")
			alt.line:Show()
		else
			alt.line:Hide()
		end
	end

	-- remove all alt lines (the row is reused for another member)
	function row:ClearAlts()
		if row.alts then
			for _, alt in pairs(row.alts) do
				alt.nameGrid:Hide()
				alt.line:Hide()
				for _, g in ipairs(alt.allDateGrids) do
					g:Hide()
				end
				table.insert(altFree, alt)
			end
			row.alts = nil
		end
		SetRowHeight(gra.size.height)
	end

	-- show another member in this row; onDoubleClick(row) on a double-click on the name
	function row:SetMain(name, func)
		row.nameGrid:SetText(GRA:GetClassColoredName(name))
		GRA:SetRoleIcon(row.primaryRole, _G[GRA_R_Roster][name]["role"])
		row.onDoubleClick = func
	end
	if mainName then row:SetMain(mainName, onDoubleClick) end

	return row
end

-----------------------------------------
-- raid logs frame
-----------------------------------------
function GRA:CreateListButton(parent, text, color, size, font)
	local b = GRA:CreateButton(parent, text, color, size, font)
	b:SetPushedTextOffset(0, 0)
	b.isSelected = false

	function b:Select()
		b:SetBackdropColor(unpack(b.hoverColor))
		b:SetScript("OnEnter", function() end)
		b:SetScript("OnLeave", function() end)
		b.isSelected = true
	end

	function b:Deselect()
		b:SetBackdropColor(unpack(b.color))
		b:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(b.hoverColor)) end)
		b:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(b.color)) end)
		b.isSelected = false
	end

	b:SetScript("OnClick", function()
		if not IsShiftKeyDown() and not IsControlKeyDown() then
			b:Select()
		end
	end)

	return b
end

-- the attendance editor pools these rows (REVIEW.md M22): refill one with row:SetName and row:SetRowInfo
function GRA:CreateRow_AttendanceEditor(parent, width, name, attendance, note, joinTime, leaveTime, isSitOut)
	local row = CreateFrame("Button", nil, parent, "BackdropTemplate")
	row:SetFrameLevel(5)
	row:SetSize(width, 20)
	row:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = {left=1,top=1,right=1,bottom=1}})
	row:SetBackdropColor(0, 0, 0, 0) 
    row:SetBackdropBorderColor(0, 0, 0, 1)
	
	row.nameGrid = GRA:CreateGrid(row, gra.size.grid_name - 15, " ", {.7,.7,.7,.1})
	row.nameGrid:SetBackdropBorderColor(0, 0, 0, .35)
	row.nameGrid:GetFontString():ClearAllPoints()
	row.nameGrid:GetFontString():SetPoint("LEFT", 5, 0)
	row.nameGrid:SetNormalFontObject("GRA_FONT_TEXT")
	row.nameGrid:SetPoint("LEFT")

	row.attendanceGrid = GRA:CreateGrid(row, 60, " ", {.7,.7,.7,.1})
	row.attendanceGrid:SetBackdropBorderColor(0, 0, 0, 1)
	row.attendanceGrid:SetPoint("LEFT", row.nameGrid, "RIGHT", -1, 0)
	row.attendanceGrid:SetScript("OnEnter", function() row:SetBackdropColor(.5, .5, .5, .1) end)
	row.attendanceGrid:SetScript("OnLeave", function() row:SetBackdropColor(0, 0, 0, 0) end)
	
	row.joinTimeEditBox = GRA:CreateEditBox(row, 60, 20)
	row.joinTimeEditBox:SetJustifyH("CENTER")
	GRA:StylizeFrame(row.joinTimeEditBox, {.7,.7,.7,.1})
	row.joinTimeEditBox:SetPoint("LEFT", row.attendanceGrid, "RIGHT", -1, 0)
	row.joinTimeEditBox:SetScript("OnEnter", function() row:SetBackdropColor(.5, .5, .5, .1) end)
	row.joinTimeEditBox:SetScript("OnLeave", function() row:SetBackdropColor(0, 0, 0, 0) end)
	row.joinTimeEditBox:Hide()

	row.leaveTimeEditBox = GRA:CreateEditBox(row, 60, 20)
	row.leaveTimeEditBox:SetJustifyH("CENTER")
	GRA:StylizeFrame(row.leaveTimeEditBox, {.7,.7,.7,.1})
	row.leaveTimeEditBox:SetPoint("LEFT", row.joinTimeEditBox, "RIGHT", -1, 0)
	row.leaveTimeEditBox:SetScript("OnEnter", function() row:SetBackdropColor(.5, .5, .5, .1) end)
	row.leaveTimeEditBox:SetScript("OnLeave", function() row:SetBackdropColor(0, 0, 0, 0) end)
	row.leaveTimeEditBox:Hide()

	row.noteEditBox = GRA:CreateEditBox(row, 100, 20)
	GRA:StylizeFrame(row.noteEditBox, {.7,.7,.7,.1})
	row.noteEditBox:SetPoint("LEFT", row.attendanceGrid, "RIGHT", -1, 0)
	row.noteEditBox:SetPoint("RIGHT")
	row.noteEditBox:SetScript("OnEnter", function() row:SetBackdropColor(.5, .5, .5, .1) end)
	row.noteEditBox:SetScript("OnLeave", function() row:SetBackdropColor(0, 0, 0, 0) end)

	function row:SetTimeGridVisible(v)
		if v then
			row.joinTimeEditBox:Show()
			row.joinTimeEditBox:SetTextColor(1, 1, 1, 1)
			row.leaveTimeEditBox:Show()
			row.leaveTimeEditBox:SetTextColor(1, 1, 1, 1)
			row.noteEditBox:SetPoint("LEFT", row.leaveTimeEditBox, "RIGHT", -1, 0)
		else
			row.joinTimeEditBox:Hide()
			row.leaveTimeEditBox:Hide()
			row.noteEditBox:SetPoint("LEFT", row.attendanceGrid, "RIGHT", -1, 0)
		end
	end

	-- label for a present row: "Late" / "Left early" (yellow) by the same rule as the saved status
	-- (GRA:CheckAttendanceStatus, late grace included), otherwise "Present". row.GetRaidTimes is set by the
	-- attendance editor and returns the raid start and end in seconds for the day shown.
	function row:GetPresentLabel()
		local fs = row.attendanceGrid:GetFontString()
		if row.isSitOut then
			fs:SetTextColor(0, .9, 1, 1)
			return L["Sit Out"]
		end
		local startTime, endTime
		if row.GetRaidTimes then startTime, endTime = row.GetRaidTimes() end
		local jt, lt = row.joinTime, row.leaveTime
		if jt and startTime and jt > startTime + GRA:GetLateGrace() * 60 then
			fs:SetTextColor(1, .82, 0, 1)
			return L["Late"]
		elseif lt and endTime and lt < endTime then
			fs:SetTextColor(1, .82, 0, 1)
			return L["Left early"]
		end
		fs:SetTextColor(0, 1, 0, 1)
		return L["Present"]
	end

	-- refresh the label after the times or the raid hours changed (present rows only)
	function row:UpdateStatusLabel()
		if row.attendance == "PRESENT" then
			row.attendanceGrid:SetText(row:GetPresentLabel())
		end
	end

	function row:SetRowInfo(att, nt, jt, lt, iSO)
		local attendanceText
		row.attendance = att -- sort key
		row.joinTime = jt
		row.leaveTime = lt
		row.note = nt
		row.isSitOut = iSO

		if att == "PRESENT" or att == "PARTIAL" then
			row.attendance = "PRESENT"
			attendanceText = row:GetPresentLabel()
		elseif att == "ABSENT" then
			attendanceText = L["Absent"]
			row.attendanceGrid:GetFontString():SetTextColor(1, 0, 0, 1)
		elseif att == "ONLEAVE" then
			attendanceText = L["On Leave"]
			row.attendanceGrid:GetFontString():SetTextColor(1, 0, 1, 1)
		else -- ignored
			attendanceText = L["Ignored"]
			row.attendanceGrid:GetFontString():SetTextColor(.7, .7, .7, 1)
		end
		row.attendanceGrid:SetText(attendanceText)
		
		row.noteEditBox:SetText(nt or "")
		if nt == "" then row.note = nil end

		if jt then
			row:SetTimeGridVisible(true)
			row.joinTimeEditBox:SetText(GRA:SecondsToTime(jt))
			row.leaveTimeEditBox:SetText(GRA:SecondsToTime(lt))
		else
			row:SetTimeGridVisible(false)
		end
		
		if att == "IGNORED" then
			row.noteEditBox:SetEnabled(false)
		else
			if not _G[GRA_R_Roster][row.name]["altOf"] then
				row.noteEditBox:SetEnabled(true)
			else
				row.noteEditBox:SetEnabled(false)
				row.noteEditBox:SetText(L["Not available for alts"])
			end
		end
		-- let the first letter be first
		row.noteEditBox:SetCursorPosition(0)
	end
	function row:SetName(n)
		row.name = n
		row.nameGrid:SetText(GRA:GetClassColoredName(n))
	end

	if name then
		row:SetName(name)
		row:SetRowInfo(attendance, note, joinTime, leaveTime, isSitOut)
	end

	function row:SetChanged(changed)
		if changed then
			GRA:StylizeFrame(row.nameGrid, {1, .3, .3, .2})
			GRA:StylizeFrame(row.attendanceGrid, {1, .3, .3, .2})
			GRA:StylizeFrame(row.joinTimeEditBox, {1, .3, .3, .2})
			GRA:StylizeFrame(row.leaveTimeEditBox, {1, .3, .3, .2})
			GRA:StylizeFrame(row.noteEditBox, {1, .3, .3, .2})
		else
			GRA:StylizeFrame(row.nameGrid, {.7,.7,.7,.1})
			GRA:StylizeFrame(row.attendanceGrid, {.7,.7,.7,.1})
			GRA:StylizeFrame(row.joinTimeEditBox, {.7,.7,.7,.1})
			GRA:StylizeFrame(row.leaveTimeEditBox, {.7,.7,.7,.1})
			GRA:StylizeFrame(row.noteEditBox, {.7,.7,.7,.1})
		end
	end

	return row
end

-----------------------------------------
-- boss
-----------------------------------------
function GRA:CreateBossButton(parent, bossTable, font)
	if not font then font = "GRA_FONT_TEXT" end

	local hoverColor, borderColor
	hoverColor = {.98, .29, .62, .2}
	borderColor = {.98, .29, .62, .6}
	-- textColor = {1, .94, .86, 1}
	-- textColor = {.73, .73, .73, 1}

	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = {left=1,top=1,right=1,bottom=1}})
	b:SetBackdropColor(0, 0, 0, 0)
	b:SetBackdropBorderColor(unpack(borderColor))
	b:SetPushedTextOffset(0, 0)
	b:SetSize(20, 36)

	b.difficultyText = b:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT2")
	b.difficultyText:SetTextColor(.98, .29, .62, 1)
	b.difficultyText:SetPoint("TOPLEFT", 5, -5)
	b.difficultyText:SetJustifyH("LEFT")
	b.difficultyText:SetWordWrap(false)
	
	b.bossText = b:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT2")
	b.bossText:SetTextColor(.96, .95, .65, 1)
	b.bossText:SetPoint("LEFT", b.difficultyText, "RIGHT", 5, 0)
	-- b.bossText:SetWidth(80)
	b.bossText:SetJustifyH("LEFT")
	b.bossText:SetWordWrap(false)

	b.timeText = b:CreateFontString(nil, "OVERLAY", font)
	b.timeText:SetTextColor(.73, .73, .73, 1)
	b.timeText:SetPoint("TOPRIGHT", -5, -5)
	b.timeText:SetJustifyH("LEFT")
	b.timeText:SetWordWrap(false)

	b.membersText = b:CreateFontString(nil, "OVERLAY", font)
	b.membersText:SetTextColor(.73, .73, .73, .5)
	b.membersText:SetPoint("BOTTOMLEFT", 5, 5)
	b.membersText:SetPoint("BOTTOMRIGHT", -5, 5)
	-- b.membersText:SetWidth(80)
	b.membersText:SetJustifyH("LEFT")
	b.membersText:SetWordWrap(false)

	-- set text (the raid logs frames reuse boss buttons, REVIEW.md M22) ---
	function b:SetBoss(boss)
		b.bossTable = boss
		b.bossText:SetText(boss[1] .. (boss[3] and string.format(" (%d:%.2d)", boss[3]/60%60, boss[3]%60) or ""))
		b.difficultyText:SetText(GRA:GetDifficultyInfo(boss[2]))
		
		local startTime = boss[4] and date("%H:%M:%S", boss[4]) or _G.UNKNOWN
		local wipes = (boss[6] ~= 0) and (boss[6] .. " " .. L["wipes"] .. ", ") or ""
		b.timeText:SetText(wipes .. startTime .. " - " .. date("%H:%M:%S", boss[5]))

		local membersShort = ""
		for g, gt in pairs(boss[7]) do
			local info = "|cffbababaG" .. g .. ":|r"
			for _, n in pairs(gt) do
				local color = "|cff909090"
				if _G[GRA_R_Roster][n] and RAID_CLASS_COLORS[_G[GRA_R_Roster][n]["class"]] then
					color = "|c" .. RAID_CLASS_COLORS[_G[GRA_R_Roster][n]["class"]].colorStr
				end
				info = info .. color .. string.sub(n, 1, 3) .. "|r "
			end
			membersShort = membersShort .. info
		end
		
		b.membersText:SetText(membersShort)
	end
	if bossTable then b:SetBoss(bossTable) end
	-------------------------------------------

	b:SetScript("OnEnter", function()
		b:SetBackdropColor(unpack(hoverColor))
		b.membersText:SetAlpha(1)
		if not b.bossTable then return end

		GRA_Tooltip:SetOwner(b, "ANCHOR_NONE")
		GRA_Tooltip:SetPoint("LEFT", b, "RIGHT", 2, 0)
		GRA_Tooltip:AddLine(L["Members In Raid"])
		for g, gt in pairs(b.bossTable[7]) do
			local line = _G["GROUP"..g.."_CHAT_TAG1"] .. " (" .. #gt .. "): "
			for _, n in pairs(gt) do
				line = line .. GRA:GetClassColoredName(n) .. " "
			end
			GRA_Tooltip:AddLine(line)
		end
		GRA_Tooltip:Show()
	end)

	b:SetScript("OnLeave", function()
		b:SetBackdropColor(0, 0, 0, 0)
		b.membersText:SetAlpha(.5)
		GRA_Tooltip:Hide()
	end)

	b.deleteBtn = CreateFrame("Button", nil, b, "BackdropTemplate")
	b.deleteBtn:SetSize(20, 20)
	b.deleteBtn:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = {left=1,top=1,right=1,bottom=1}})
	b.deleteBtn:SetBackdropColor(unpack(hoverColor))
	b.deleteBtn:SetBackdropBorderColor(unpack(borderColor))
	b.deleteBtn:SetText("×")
	b.deleteBtn:SetNormalFontObject("GRA_FONT_BUTTON")
	b.deleteBtn:SetPushedTextOffset(0, -1)
	b.deleteBtn:SetPoint("TOPRIGHT")
	b.deleteBtn:SetScript("OnEnter", function()
		b:SetBackdropColor(unpack(hoverColor))
	end)
	b.deleteBtn:SetScript("OnLeave", function()
		b:SetBackdropColor(0, 0, 0, 0)
	end)
	
	b.deleteBtn:Hide()

	return b
end

-----------------------------------------
-- mask
-----------------------------------------
function GRA:CreateMask(parent, text, points) -- points = {topleftX, topleftY, bottomrightX, bottomrightY}
	if not parent.mask then -- not init
		parent.mask = CreateFrame("Frame", nil, parent, "BackdropTemplate")
		GRA:StylizeFrame(parent.mask, {.15, .15, .15, .5}, {0, 0, 0, 0})
		parent.mask:SetFrameStrata("HIGH")
		parent.mask:SetFrameLevel(100)
		parent.mask:EnableMouse(true) -- can't click-through
		-- parent.mask:EnableMouseWheel(true)

		parent.mask.text = parent.mask:CreateFontString(nil, "ARTWORK", "GRA_FONT_SMALL")
		parent.mask.text:SetTextColor(1, .2, .2)
		parent.mask.text:SetPoint("CENTER")

		-- parent.mask:SetScript("OnUpdate", function()
		-- 	if not parent:IsVisible() then
		-- 		parent.mask:Hide()
		-- 	end
		-- end)
	end

	if not text then text = "" end
	parent.mask.text:SetText(text)

	parent.mask:ClearAllPoints() -- prepare for SetPoint()
	if points then
		local tlX, tlY, brX, brY = unpack(points)
		parent.mask:SetPoint("TOPLEFT", tlX, tlY)
		parent.mask:SetPoint("BOTTOMRIGHT", brX, brY)
	else
		parent.mask:SetAllPoints(parent) -- anchor points are set to those of its "parent"
	end
	parent.mask:Show()
end

-----------------------------------------
-- seperator
-----------------------------------------
function GRA:CreateSeparator(parent, relativeTo, x, y, width ,color)
	local accent = not color
	if not color then color = {.5, 1, 0, .7} end
	if not width then width = parent:GetWidth()-10 end
	if not x then x = 0 end
	if not y then y = -3 end

	local line = parent:CreateTexture()
	line:SetSize(width, 1)
	line:SetColorTexture(unpack(color))
	line:SetPoint("TOPLEFT", relativeTo, "BOTTOMLEFT", x, y)
	if accent then GRA:RegisterStyled("accentTexture", line, .7) end
	local shadow = parent:CreateTexture()
	shadow:SetSize(width, 1)
	shadow:SetColorTexture(0, 0, 0, 1)
	shadow:SetPoint("TOPLEFT", line, 1, -1)
end

---------------------------------------------------------------
-- notification (fade-in fade-out string) 2017-06-21 11:48:05
---------------------------------------------------------------
function GRA:ShowNotificationString(parent, text, point, relativeTo, relativePoint, x, y)
	if not parent.notificationString then
		parent.notificationString = parent:CreateFontString(nil, "ARTWORK", "GRA_FONT_SMALL")

		parent.notificationString.animationGroup = parent.notificationString:CreateAnimationGroup()
		local fadeIn = parent.notificationString.animationGroup:CreateAnimation("Alpha")
		fadeIn:SetOrder(0)
		fadeIn:SetFromAlpha(0)
		fadeIn:SetToAlpha(1)
		fadeIn:SetDuration(.5)
		fadeIn:SetEndDelay(3)
		local fadeOut = parent.notificationString.animationGroup:CreateAnimation("Alpha")
		fadeOut:SetOrder(1)
		fadeOut:SetFromAlpha(1)
		fadeOut:SetToAlpha(0)
		fadeOut:SetDuration(.5)

		parent.notificationString.animationGroup:SetScript("OnFinished", function()
			parent.notificationString:Hide()
		end)

		parent.notificationString.animationGroup:SetScript("OnPlay", function()
			parent.notificationString:Show()
		end)
	end

	parent.notificationString.animationGroup:Stop()
	parent.notificationString:SetText(text)
	parent.notificationString:SetPoint(point, relativeTo, relativePoint, x, y)
	parent.notificationString.animationGroup:Play()
end
-----------------------------------------
-- resize grip (retail fix-up)
-----------------------------------------
-- A grip in the bottom-right corner of f. getBounds() returns minWidth, minHeight and, to lock the
-- width, maxWidth. onSizing(width, height) runs during the drag (at most every 0.1 s, when the size
-- changed), onResized(width, height) when it ends, onReset() on a right-click. f.isSizing is true
-- during the drag.
function GRA:CreateResizeGrip(f, getBounds, onResized, onReset, onSizing)
	f:SetResizable(true)

	local grip = CreateFrame("Button", nil, f)
	f.resizeGrip = grip
	grip:SetSize(12, 12)
	grip:SetPoint("BOTTOMRIGHT", -1, 1)
	grip:SetFrameLevel(f:GetFrameLevel() + 20)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:RegisterForClicks("RightButtonUp")
	SetTooltip(grip, "ANCHOR_RIGHT", 0, 0, L["Window Size"], L["Drag to resize the window."],
		"|cffFFD100" .. L["Right-Click: "] .. "|cffFFFFFF" .. L["Reset the size."])

	local function Stop(self)
		if not grip.sizing then return end
		grip.sizing = false
		f.isSizing = false
		grip:SetScript("OnUpdate", nil)
		f:StopMovingOrSizing()
		LPP:PixelPerfectPoint(f)
		onResized(GRA:Round(f:GetWidth()), GRA:Round(f:GetHeight()))
	end

	grip:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then return end
		local minW, minH, maxW = getBounds()
		-- the screen in the frame's own units, so the bounds follow the frame scale
		local ratio = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
		local screenW, screenH = UIParent:GetWidth() * ratio, UIParent:GetHeight() * ratio
		minW, minH = math.min(minW, screenW), math.min(minH, screenH)
		maxW = math.max(math.min(maxW or screenW, screenW), minW)
		f:SetResizeBounds(minW, minH, maxW, math.max(screenH, minH))
		grip.sizing = true
		f.isSizing = true
		f:StartSizing("BOTTOMRIGHT")
		if onSizing then
			local elapsed, lastW, lastH = 0, f:GetWidth(), f:GetHeight()
			grip:SetScript("OnUpdate", function(_, e)
				elapsed = elapsed + e
				if elapsed < .1 then return end
				elapsed = 0
				local w, h = f:GetWidth(), f:GetHeight()
				if w ~= lastW or h ~= lastH then
					lastW, lastH = w, h
					onSizing(w, h)
				end
			end)
		end
	end)
	grip:SetScript("OnMouseUp", Stop)
	grip:SetScript("OnHide", Stop)
	grip:SetScript("OnClick", function() onReset() end)

	return grip
end

-----------------------------------------
-- back button (retail fix-up)
-----------------------------------------
-- a side panel's header button that goes back to Config: an arrow icon, as the game fonts have no "←"
function GRA:SetBackButton(b)
	b:SetText("")
	b.backIcon = b:CreateTexture(nil, "ARTWORK")
	b.backIcon:SetAtlas("common-icon-backarrow")
	b.backIcon:SetSize(12, 12)
	b.backIcon:SetPoint("CENTER")
end

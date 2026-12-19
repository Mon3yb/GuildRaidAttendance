local GRA, gra = unpack(select(2, ...))
-----------------------------------------------------------------------------------
-- create scroll frame (with scrollbar & content frame) 2017-07-17 08:40:41
-----------------------------------------------------------------------------------
function GRA:CreateScrollFrame(parent, top, bottom, color, border)
	-- create scrollFrame & scrollbar seperately (instead of UIPanelScrollFrameTemplate), in order to custom it
	local scrollFrame = CreateFrame("ScrollFrame", nil, parent, "BackdropTemplate")
	top = top or 0
	bottom = bottom or 0
	scrollFrame:SetPoint("TOPLEFT", 0, top) 
	scrollFrame:SetPoint("BOTTOMRIGHT", 0, bottom)

	function scrollFrame:Resize(newTop, newBottom)
		top = newTop
		bottom = newBottom
		scrollFrame:SetPoint("TOPLEFT", 0, top) 
		scrollFrame:SetPoint("BOTTOMRIGHT", 0, bottom)
	end

	if color then
		GRA:StylizeFrame(scrollFrame, color, border)
	end
	parent.scrollFrame = scrollFrame
	
	-- content
	local content = CreateFrame("Frame", nil, scrollFrame, "BackdropTemplate")
	content:SetSize(scrollFrame:GetWidth(), 20)
	scrollFrame:SetScrollChild(content)
	scrollFrame.content = content
	-- content:SetFrameLevel(2)
	
	-- scrollbar
	local scrollbar = CreateFrame("Frame", nil, scrollFrame, "BackdropTemplate")
	-- scrollbar:SetPoint("TOPLEFT", parent, "TOPRIGHT", -5, top) 
	-- scrollbar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, bottom)
	scrollbar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 2, 0)
	scrollbar:SetPoint("BOTTOMRIGHT", scrollFrame, 7, 0)
	scrollbar:Hide()
	GRA:StylizeFrame(scrollbar, {.1, .1, .1, .8})
	scrollFrame.scrollbar = scrollbar
	
	-- scrollbar thumb
	local scrollThumb = CreateFrame("Frame", nil, scrollbar, "BackdropTemplate")
	scrollThumb:SetWidth(5) -- scrollbar's width is 5
	scrollThumb:SetHeight(scrollbar:GetHeight())
	scrollThumb:SetPoint("TOP")
	GRA:StylizeFrame(scrollThumb, {.5, 1, 0, .8})
	scrollThumb:EnableMouse(true)
	scrollThumb:SetMovable(true)
	scrollThumb:SetHitRectInsets(-5, -5, 0, 0) -- Frame:SetHitRectInsets(left, right, top, bottom)
	
	-- content height (REVIEW.md M23): no permanent OnUpdate any more. Either the caller sets the height
	-- (SetContentHeight, for lists with fixed row heights), or the content is measured once with
	-- GetBoundsRect on the next two frames after ClearContent/ResetHeight/UpdateHeight or when shown.
	local measureFrames, fixedHeight = 0, false
	local function Measure()
		measureFrames = measureFrames - 1
		if measureFrames <= 0 then
			scrollFrame:SetScript("OnUpdate", nil)
		end
		if fixedHeight then return end
		local height = select(4, content:GetBoundsRect())
		if height and height > 0 then
			content:SetHeight(height)
		end
	end

	-- measure the content on the next frames (call it after adding or moving widgets without ClearContent)
	function scrollFrame:UpdateHeight()
		fixedHeight = false
		measureFrames = 2 -- the second pass catches widgets whose size is only known after one layout
		scrollFrame:SetScript("OnUpdate", Measure)
	end

	-- set the content height directly; no measuring until the next ClearContent/ResetHeight/UpdateHeight
	function scrollFrame:SetContentHeight(height)
		fixedHeight = true
		measureFrames = 0
		scrollFrame:SetScript("OnUpdate", nil)
		content:SetHeight(math.max(height, 1))
	end

	-- reset content height (it only grows when measured), then measure again
	function scrollFrame:ResetHeight()
		content:SetHeight(20)
		scrollFrame:UpdateHeight()
	end

	scrollFrame:HookScript("OnShow", function()
		if not fixedHeight then scrollFrame:UpdateHeight() end
	end)

	-- local beforeScroll, afterScroll = nil, 0 -- no checking again and again -- TODO: remove
	-- reset to top, useful when used with DropDownMenu (variable content height)
	function scrollFrame:ResetScroll()
		scrollFrame:SetVerticalScroll(0)
		-- beforeScroll, afterScroll = nil, 0 -- TODO: remove
	end

	-- scroll to offset, clamped to the content height (keeps the position across a refill)
	function scrollFrame:SetScrollClamped(offset)
		local range = content:GetHeight() - scrollFrame:GetHeight()
		local target = 0
		if offset and range > 0 and offset > 0 then
			target = math.min(offset, range)
		end
		scrollFrame:SetVerticalScroll(target)
		-- the scroll range may only follow the new content height on the next frame
		if scrollFrame:GetVerticalScroll() ~= target then
			C_Timer.After(0, function() scrollFrame:SetVerticalScroll(target) end)
		end
	end
	
	-- local scrollRange -- ACCURATE scroll range, for SetVerticalScroll(), instead of scrollFrame:GetVerticalScrollRange()
	function scrollFrame:VerticalScroll(step)
		local scroll = scrollFrame:GetVerticalScroll() + step
		-- if CANNOT SCROLL then scroll = -25/25, scrollFrame:GetVerticalScrollRange() = 0
		-- then scrollFrame:SetVerticalScroll(0) and scrollFrame:SetVerticalScroll(scrollFrame:GetVerticalScrollRange()) ARE THE SAME
		if scroll <= 0 then
			scrollFrame:SetVerticalScroll(0)
		elseif  scroll >= scrollFrame:GetVerticalScrollRange() then
			scrollFrame:SetVerticalScroll(scrollFrame:GetVerticalScrollRange())
		else
			scrollFrame:SetVerticalScroll(scroll)
		end
	end

	-- widgets that follow the scroll frame's width (a set: pooled widgets are added again when reused)
	local autoWidthWidgets = {}

	-- widget pools (REVIEW.md M22): widgets made by a pool are hidden and kept on ClearContent, and
	-- handed out again by pool:Acquire(). create(content) makes a new widget; reset(widget), if given,
	-- runs when the widget goes back to the pool (clear its data there, not its scripts).
	local pools = {}
	function scrollFrame:CreatePool(create, reset)
		local pool = {active = {}, free = {}}

		-- returns the widget and true if it was just created
		function pool:Acquire()
			local w = table.remove(pool.free)
			local isNew = not w
			if isNew then
				w = create(content)
				w.graPooled = true
			end
			w:Show()
			table.insert(pool.active, w)
			return w, isNew
		end

		local function Free(w)
			w:Hide()
			w:ClearAllPoints()
			if reset then reset(w) end
			table.insert(pool.free, w)
		end

		function pool:Release(w)
			for i = #pool.active, 1, -1 do
				if pool.active[i] == w then
					table.remove(pool.active, i)
					Free(w)
					return
				end
			end
		end

		function pool:ReleaseAll()
			for i = #pool.active, 1, -1 do
				Free(pool.active[i])
				pool.active[i] = nil
			end
		end

		table.insert(pools, pool)
		return pool
	end

	function scrollFrame:ClearContent()
		for _, pool in ipairs(pools) do
			pool:ReleaseAll()
		end
		for _, c in pairs({content:GetChildren()}) do
			if not c.graPooled then
				c:SetParent(nil)  -- widgets without a pool are dropped
				c:ClearAllPoints()
				c:Hide()
			end
		end
		autoWidthWidgets = {}
		scrollFrame:ResetHeight()
	end

	function scrollFrame:Reset()
		scrollFrame:ResetScroll()
		scrollFrame:ClearContent()
	end
	
	-- just hide widgets, may STILL IN autoWidthWidgets
	-- function scrollFrame:HideWidget(widget)
	-- 	widget:SetParent(nil)
	-- 	widget:ClearAllPoints()
	-- 	widget:Hide()
	-- 	content:SetHeightselect(4, content:GetBoundsRect())
	-- end

	function scrollFrame:SetWidgetAutoWidth(widget)
		autoWidthWidgets[widget] = true
	end
	
	-- on width changed, make the same change to widgets
	scrollFrame:SetScript("OnSizeChanged", function()
		-- change widgets width (marked as auto width)
		for widget in pairs(autoWidthWidgets) do
			widget:SetWidth(scrollFrame:GetWidth())
		end
		
		-- update content width
		content:SetWidth(scrollFrame:GetWidth())
	end)

	-- check if it can scroll
	content:SetScript("OnSizeChanged", function()
		-- set ACCURATE scroll range
		-- scrollRange = content:GetHeight() - scrollFrame:GetHeight()

		-- recheck widgets visibility
		-- beforeScroll, afterScroll = nil, 0 -- TODO: remove
		-- set thumb height (%)
		local p = scrollFrame:GetHeight() / content:GetHeight()
		p = tonumber(string.format("%.3f", p))
		if p < 1 then -- can scroll
			-- scrollThumb:SetHeight(GRA:Round(scrollbar:GetHeight()*p))
			scrollThumb:SetHeight(scrollbar:GetHeight()*p)
			-- space for scrollbar
			scrollFrame:SetPoint("BOTTOMRIGHT", parent, -7, bottom)
			scrollbar:Show()
		else
			scrollFrame:SetPoint("BOTTOMRIGHT", parent, 0, bottom)
			scrollbar:Hide()
		end
	end)

	-- DO NOT USE OnScrollRangeChanged to check whether it can scroll.
	-- "invisible" widgets should be hidden, then the scroll range is NOT accurate!
	-- scrollFrame:SetScript("OnScrollRangeChanged", function(self, xOffset, yOffset) end)
	
	-- dragging and scrolling
	scrollThumb:SetScript("OnMouseDown", function(self, button)
		if button ~= 'LeftButton' then return end
		local offsetY = select(5, scrollThumb:GetPoint(1))
		local mouseY = select(2, GetCursorPosition())
		local currentScroll = scrollFrame:GetVerticalScroll()
		self:SetScript("OnUpdate", function(self)
			--------------------- y offset before dragging + mouse offset
			local newOffsetY = offsetY + (select(2, GetCursorPosition()) - mouseY)
			
			-- even scrollThumb:SetPoint is already done in OnVerticalScroll, but it's useful in some cases.
			if newOffsetY >= 0 then -- @top
				scrollThumb:SetPoint("TOP")
				newOffsetY = 0
			elseif (-newOffsetY) + scrollThumb:GetHeight() >= scrollbar:GetHeight() then -- @bottom
				scrollThumb:SetPoint("TOP", 0, -(scrollbar:GetHeight() - scrollThumb:GetHeight()))
				newOffsetY = -(scrollbar:GetHeight() - scrollThumb:GetHeight())
			else
				scrollThumb:SetPoint("TOP", 0, newOffsetY)
			end
			-- GRA:Debug(newOffsetY)
			-- local vs = GRA:Round((-newOffsetY / (scrollbar:GetHeight()-scrollThumb:GetHeight())) * scrollFrame:GetVerticalScrollRange())
			local vs = (-newOffsetY / (scrollbar:GetHeight()-scrollThumb:GetHeight())) * scrollFrame:GetVerticalScrollRange()
			-- condition 0.99999 with GRA:Round?
			-- if scrollFrame:GetVerticalScrollRange() - vs <= 1 then vs = scrollFrame:GetVerticalScrollRange() end
			scrollFrame:SetVerticalScroll(vs)
		end)
	end)

	scrollThumb:SetScript("OnMouseUp", function(self)
		self:SetScript("OnUpdate", nil)
	end)
	
	scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
		local range = scrollFrame:GetVerticalScrollRange()
		local scrollP = range > 0 and math.min(scrollFrame:GetVerticalScroll() / range, 1) or 0
		local yoffset = -((scrollbar:GetHeight()-scrollThumb:GetHeight())*scrollP)
		scrollThumb:SetPoint("TOP", 0, yoffset)

		-- afterScroll = scrollFrame:GetVerticalScroll() -- TODO: remove
	end)

	local step = 25

	function scrollFrame:SetScrollStep(s)
		step = s
	end

	-- enable mouse wheel scroll
	scrollFrame:EnableMouseWheel(true)
	scrollFrame:SetScript("OnMouseWheel", function(self, delta)
		if delta == 1 then -- scroll up
			scrollFrame:VerticalScroll(-step)
		elseif delta == -1 then -- scroll down
			scrollFrame:VerticalScroll(step)
		end
	end)

	return scrollFrame
end

-----------------------------------------------------------------------------------
-- create scroll frame with editbox
-----------------------------------------------------------------------------------
function GRA:CreateScrollEditBox(parent, top, bottom)
	-- create scrollFrame & scrollbar seperately (instead of UIPanelScrollFrameTemplate), in order to custom it
	local scrollFrame = CreateFrame("ScrollFrame", nil, parent, "BackdropTemplate")
	top = top or 0
	bottom = bottom or 0
	scrollFrame:SetPoint("TOPLEFT", 0, top) 
	scrollFrame:SetPoint("BOTTOMRIGHT", 0, bottom)

	parent.scrollFrame = scrollFrame
	
	-- editBox
	local editBox = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
	parent.editBox = editBox
	editBox:SetFontObject("GRA_FONT_TEXT")
	editBox:SetJustifyH("LEFT")
	editBox:SetJustifyV("MIDDLE")
	editBox:SetMultiLine(true)
	editBox:SetMaxLetters(0)
	editBox:SetTextInsets(5, 5, 5, 5)
	editBox:SetAutoFocus(true) -- FIXME: if false, a huge cursor will show
	editBox:SetScript("OnMouseUp", function() editBox:HighlightText() end)
	-- editBox:SetScript("OnEscapePressed", function() editBox:ClearFocus() end)
	editBox:SetScript("OnEditFocusGained", function() editBox:HighlightText() end)
	editBox:SetScript("OnEditFocusLost", function() editBox:HighlightText(0, 0) end)
	editBox:SetWidth(scrollFrame:GetWidth())
	editBox:SetHeight(20)
	scrollFrame:SetScrollChild(editBox)
	
	-- scrollbar
	local scrollbar = CreateFrame("Frame", nil, scrollFrame, "BackdropTemplate")
	scrollbar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 2, 0)
	scrollbar:SetPoint("BOTTOMRIGHT", scrollFrame, 7, 0)
	scrollbar:Hide()
	GRA:StylizeFrame(scrollbar, {.1, .1, .1, .8})
	scrollFrame.scrollbar = scrollbar
	
	-- scrollbar thumb
	local scrollThumb = CreateFrame("Frame", nil, scrollbar, "BackdropTemplate")
	scrollThumb:SetWidth(5) -- scrollbar's width is 5
	scrollThumb:SetHeight(scrollbar:GetHeight())
	scrollThumb:SetPoint("TOP")
	GRA:StylizeFrame(scrollThumb, {.5, 1, 0, .8})
	scrollThumb:EnableMouse(true)
	scrollThumb:SetMovable(true)
	scrollThumb:SetHitRectInsets(-5, -5, 0, 0) -- Frame:SetHitRectInsets(left, right, top, bottom)
	
	-- reset to top, useful when used with DropDownMenu
	function scrollFrame:ResetScroll()
		scrollFrame:SetVerticalScroll(0)
	end
	
	-- local scrollRange -- ACCURATE scroll range, for SetVerticalScroll(), instead of scrollFrame:GetVerticalScrollRange()
	function scrollFrame:VerticalScroll(step)
		local scroll = scrollFrame:GetVerticalScroll() + step
		-- if CANNOT SCROLL then scroll = -25/25, scrollFrame:GetVerticalScrollRange() = 0
		-- then scrollFrame:SetVerticalScroll(0) and scrollFrame:SetVerticalScroll(scrollFrame:GetVerticalScrollRange()) ARE THE SAME
		if scroll <= 0 then
			scrollFrame:SetVerticalScroll(0)
		elseif  scroll >= scrollFrame:GetVerticalScrollRange() then
			scrollFrame:SetVerticalScroll(scrollFrame:GetVerticalScrollRange())
		else
			scrollFrame:SetVerticalScroll(scroll)
		end
	end

	-- check if it can scroll
	editBox:SetScript("OnSizeChanged", function()
		-- set thumb height (%)
		local p = scrollFrame:GetHeight() / editBox:GetHeight()
		p = tonumber(string.format("%.3f", p))
		if p < 1 then -- can scroll
			-- scrollThumb:SetHeight(GRA:Round(scrollbar:GetHeight()*p))
			scrollThumb:SetHeight(scrollbar:GetHeight()*p)
			-- space for scrollbar
			scrollFrame:SetPoint("BOTTOMRIGHT", parent, -7, bottom)
			scrollbar:Show()
		else
			scrollFrame:SetPoint("BOTTOMRIGHT", parent, 0, bottom)
			scrollbar:Hide()
		end
	end)

	-- on width changed, make the same change to widgets
	scrollFrame:SetScript("OnSizeChanged", function()
		-- update editbox width
		editBox:SetWidth(scrollFrame:GetWidth())

		local p = scrollFrame:GetHeight() / editBox:GetHeight()
		p = tonumber(string.format("%.3f", p))
		if p < 1 then -- can scroll
			-- scrollThumb:SetHeight(GRA:Round(scrollbar:GetHeight()*p))
			scrollThumb:SetHeight(scrollbar:GetHeight()*p)
			-- space for scrollbar
			scrollFrame:SetPoint("BOTTOMRIGHT", parent, -7, bottom)
			scrollbar:Show()
		else
			scrollFrame:SetPoint("BOTTOMRIGHT", parent, 0, bottom)
			scrollbar:Hide()
		end
	end)

	-- dragging and scrolling
	scrollThumb:SetScript("OnMouseDown", function(self, button)
		if button ~= 'LeftButton' then return end
		local offsetY = select(5, scrollThumb:GetPoint(1))
		local mouseY = select(2, GetCursorPosition())
		local currentScroll = scrollFrame:GetVerticalScroll()
		self:SetScript("OnUpdate", function(self)
			--------------------- y offset before dragging + mouse offset
			local newOffsetY = offsetY + (select(2, GetCursorPosition()) - mouseY)
			
			-- even scrollThumb:SetPoint is already done in OnVerticalScroll, but it's useful in some cases.
			if newOffsetY >= 0 then -- @top
				scrollThumb:SetPoint("TOP")
				newOffsetY = 0
			elseif (-newOffsetY) + scrollThumb:GetHeight() >= scrollbar:GetHeight() then -- @bottom
				scrollThumb:SetPoint("TOP", 0, -(scrollbar:GetHeight() - scrollThumb:GetHeight()))
				newOffsetY = -(scrollbar:GetHeight() - scrollThumb:GetHeight())
			else
				scrollThumb:SetPoint("TOP", 0, newOffsetY)
			end
			-- GRA:Debug(newOffsetY)
			-- local vs = GRA:Round((-newOffsetY / (scrollbar:GetHeight()-scrollThumb:GetHeight())) * scrollFrame:GetVerticalScrollRange())
			local vs = (-newOffsetY / (scrollbar:GetHeight()-scrollThumb:GetHeight())) * scrollFrame:GetVerticalScrollRange()
			-- condition 0.99999 with GRA:Round?
			-- if scrollFrame:GetVerticalScrollRange() - vs <= 1 then vs = scrollFrame:GetVerticalScrollRange() end
			scrollFrame:SetVerticalScroll(vs)
		end)
	end)

	scrollThumb:SetScript("OnMouseUp", function(self)
		self:SetScript("OnUpdate", nil)
	end)
	
	scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
		local scrollP = scrollFrame:GetVerticalScroll()/scrollFrame:GetVerticalScrollRange()
		local yoffset = -((scrollbar:GetHeight()-scrollThumb:GetHeight())*scrollP)
		scrollThumb:SetPoint("TOP", 0, yoffset)

		-- afterScroll = scrollFrame:GetVerticalScroll() -- TODO: remove
	end)
	
	local step = 25
	
	function scrollFrame:SetScrollStep(s)
		step = s
	end
	
	-- enable mouse wheel scroll
	scrollFrame:EnableMouseWheel(true)
	scrollFrame:SetScript("OnMouseWheel", function(self, delta)
		if delta == 1 then -- scroll up
			scrollFrame:VerticalScroll(-step)
		elseif delta == -1 then -- scroll down
			scrollFrame:VerticalScroll(step)
		end
	end)
	
	return scrollFrame
end
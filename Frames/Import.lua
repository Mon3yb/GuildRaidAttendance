local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LGN = LibStub:GetLibrary("LibGuildNotes")

local importFrame = GRA:CreateFrame(L["Import"], "GRA_ImportFrame", gra.mainFrame, 151, gra.mainFrame:GetHeight())
gra.importFrame = importFrame
importFrame:SetPoint("TOPLEFT", gra.mainFrame, "TOPRIGHT", 2, 0)
importFrame.header.closeBtn:SetText("←")
local fontName = importFrame.header.closeBtn:GetFontString():GetFont()
importFrame.header.closeBtn:GetFontString():SetFont(fontName, 11)
importFrame.header.closeBtn:SetScript("OnClick", function() importFrame:Hide() gra.configFrame:Show() end)

-------------------------------------------------
-- page
-------------------------------------------------
-- retail fix-up (H4): Import only adds members. modified holds the ticked members that are not in the
-- roster yet: {[playerName] = (class string)}. Members already in the roster are shown ticked and
-- greyed out and are never changed here; removing members is done with Delete in the roster editor.
local modified = {}
local guildBtn, groupBtn, guildFrame, groupFrame, selectAllBtn, RefreshGuildRoster, RefreshGroupRoster

-- sets a member's check button: roster members ticked and disabled, everyone else from modified
local function SetCheckState(cb, playerName, class)
	if _G[GRA_R_Roster][playerName] then
		modified[playerName] = nil
		cb:SetChecked(true)
		cb:Disable()
		cb.label:SetTextColor(.5, .5, .5)
	else
		cb:Enable()
		cb:SetChecked(modified[playerName] ~= nil)
		local color = RAID_CLASS_COLORS[class]
		if color then
			cb.label:SetTextColor(color.r, color.g, color.b)
		else
			cb.label:SetTextColor(1, 1, 1)
		end
	end
end

local function OnMemberClicked(playerName, class, checked)
	if _G[GRA_R_Roster][playerName] then return end -- already in the roster: never changed here
	if checked then
		modified[playerName] = class or false -- false: class not known
	else
		modified[playerName] = nil
	end
end
guildBtn = GRA:CreateButton(importFrame, L["Guild"], nil, {71, 20}, "GRA_FONT_SMALL")
guildBtn:SetPoint("TOPLEFT", 5, -5)
guildBtn:SetBackdropColor(.5, 1, 0, .6)
guildBtn:SetScript("OnEnter", nil)
guildBtn:SetScript("OnLeave", nil)
guildBtn:SetScript("OnClick", function()
	-- hide first: the other tab's OnHide wipes modified before this list is drawn (M12)
	groupFrame:Hide()
	if guildFrame:IsShown() then RefreshGuildRoster() else guildFrame:Show() end -- OnShow refreshes

	guildBtn:SetBackdropColor(.5, 1, 0, .6)
	guildBtn:SetScript("OnEnter", nil)
	guildBtn:SetScript("OnLeave", nil)
	
	groupBtn:SetBackdropColor(.1, .1, .1, .7)
	groupBtn:SetScript("OnEnter", function(self) self:SetBackdropColor(.5, 1, 0, .6) end)
	groupBtn:SetScript("OnLeave", function(self) self:SetBackdropColor(.1, .1, .1, .7) end)
end)

groupBtn = GRA:CreateButton(importFrame, L["Group"], nil, {71, 20}, "GRA_FONT_SMALL")
groupBtn:SetPoint("LEFT", guildBtn, "RIGHT", -1, 0)
groupBtn:SetScript("OnClick", function()
	-- hide first: the other tab's OnHide wipes modified before this list is drawn (M12)
	guildFrame:Hide()
	if groupFrame:IsShown() then RefreshGroupRoster() else groupFrame:Show() end -- OnShow refreshes

	groupBtn:SetBackdropColor(.5, 1, 0, .6)
	groupBtn:SetScript("OnEnter", nil)
	groupBtn:SetScript("OnLeave", nil)
	
	guildBtn:SetBackdropColor(.1, .1, .1, .7)
	guildBtn:SetScript("OnEnter", function(self) self:SetBackdropColor(.5, 1, 0, .6) end)
	guildBtn:SetScript("OnLeave", function(self) self:SetBackdropColor(.1, .1, .1, .7) end)
end)

-------------------------------------------------
-- guild
-------------------------------------------------
guildFrame = CreateFrame("Frame", nil, importFrame)
guildFrame:SetPoint("TOP", 0, -30)
guildFrame:SetPoint("BOTTOM", 0, 32)
guildFrame:SetPoint("LEFT")
guildFrame:SetPoint("RIGHT")

local rankText = guildFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
rankText:SetPoint("TOPLEFT", 5, -3)
rankText:SetJustifyH("LEFT")
rankText:SetWidth(guildFrame:GetWidth()-14)
rankText:SetWordWrap(false)
rankText:SetText("|cff80FF00"..L["Guild Rank:"])

-- dropdown
local rankDropDown = GRA:CreateDropDownMenu(guildFrame, guildFrame:GetWidth()-10)
rankDropDown:SetPoint("TOPLEFT", 5, -20)

-- scroll
GRA:CreateScrollFrame(guildFrame, -47)
guildFrame.scrollFrame:SetScrollStep(16)

-- guild ranks
local guildRanks = {}
-- retail fix-up (M11): the selected rank is kept by index; it falls back to the lowest rank when the
-- guild has fewer ranks (or none: test admin)
local selectedRankIndex
-- guild roster list
local cbs_guild = {} -- contains all checkbuttons (roster)
local currentGuildRank = {} -- sorted

RefreshGuildRoster = function()
	wipe(currentGuildRank)
	guildFrame.scrollFrame:Reset()
	if not selectedRankIndex then return end -- no guild ranks (not in a guild)
	-- roster above selected rank {"name", "class"}
	local roster = GRA:GetGuildRoster(selectedRankIndex)
	GRA:Sort(roster, "rankIndex", "ascending", "class", "ascending", "name", "ascending")

	local last, lastRank
	-- create
	for i = 1, #roster do
		local playerName = GRA:GetFullName(roster[i].name) -- same normalised form as roster keys
		local class = roster[i].class
		if not cbs_guild[playerName] then
			cbs_guild[playerName] = GRA:CreateCheckButton(guildFrame.scrollFrame.content, string.split("-", playerName), RAID_CLASS_COLORS[class], function(checked)
				OnMemberClicked(playerName, class, checked)
			end)
		end
		SetCheckState(cbs_guild[playerName], playerName, class)

		cbs_guild[playerName]:SetParent(guildFrame.scrollFrame.content) -- important!
		cbs_guild[playerName]:Show()
		if i == 1 then
			cbs_guild[playerName]:SetPoint("TOPLEFT", 5, 0)
		else
			if lastRank ~= roster[i].rankIndex then
				cbs_guild[playerName]:SetPoint("TOP", last, "BOTTOM", 0, -16)
			else
				cbs_guild[playerName]:SetPoint("TOP", last, "BOTTOM")
			end
		end
		lastRank = roster[i].rankIndex
		last = cbs_guild[playerName]
	end
end

local function LoadDropDown()
	local items = {}
	local ranks = IsInGuild() and GuildControlGetNumRanks() or 0
	for i = 1, ranks do
		local item = {}
		item.text = GuildControlGetRankName(i)
		item.onClick = function() 
			selectedRankIndex = i
			guildFrame.scrollFrame:ResetScroll()
			RefreshGuildRoster()
		end
		table.insert(items, item)
		table.insert(guildRanks, item.text)
	end

	rankDropDown:SetItems(items)
	if #guildRanks == 0 then
		selectedRankIndex = nil
		return
	end
	-- show rank 4 by default; fall back to the lowest rank if the guild has fewer ranks
	selectedRankIndex = math.min(selectedRankIndex or 4, #guildRanks)
	rankDropDown:SetSelected(guildRanks[selectedRankIndex])
end

guildFrame:SetScript("OnShow", function()
	selectAllBtn:SetEnabled(false)
	wipe(guildRanks)
	LoadDropDown()
	RefreshGuildRoster()
end)

guildFrame:SetScript("OnHide", function()
	wipe(modified)
end)

-------------------------------------------------
-- group
-------------------------------------------------
groupFrame = CreateFrame("Frame", nil, importFrame)
groupFrame:SetPoint("TOP", 0, -30)
groupFrame:SetPoint("BOTTOM", 0, 31)
groupFrame:SetPoint("LEFT")
groupFrame:SetPoint("RIGHT")
groupFrame:Hide()

-- scroll
GRA:CreateScrollFrame(groupFrame)
groupFrame.scrollFrame:SetScrollStep(16)

local cbs_group, currentInGroup = {}, {}
RefreshGroupRoster = function()
	wipe(currentInGroup)
	for i = 1, GetNumGroupMembers(LE_PARTY_CATEGORY_HOME) do
		local playerName, _, _, _, _, classFileName = GetRaidRosterInfo(i)
		if playerName and not GRA:IsSecret(playerName) then
			playerName = GRA:GetFullName(playerName)
			
			table.insert(currentInGroup, {playerName, classFileName})
			if not cbs_group[playerName] then
				cbs_group[playerName] = GRA:CreateCheckButton(groupFrame.scrollFrame.content, string.split("-", playerName), RAID_CLASS_COLORS[classFileName], function(checked)
					OnMemberClicked(playerName, classFileName, checked)
				end)
			end
		end
	end

	groupFrame.scrollFrame:Reset()

	table.sort(currentInGroup, function(a, b)
		if a[2] ~= b[2] then
			return (GRA:GetIndex(gra.CLASS_ORDER, a[2]) or 99) < (GRA:GetIndex(gra.CLASS_ORDER, b[2]) or 99)
		else
            return a[1] < b[1]
		end
	end)

	local last
	for i = 1, #currentInGroup do
		local name = currentInGroup[i][1]
		SetCheckState(cbs_group[name], name, currentInGroup[i][2])

		cbs_group[name]:SetParent(groupFrame.scrollFrame.content) -- important!
		cbs_group[name]:Show()
		if i == 1 then
			cbs_group[name]:SetPoint("TOPLEFT", 5, 0)
		else
			cbs_group[name]:SetPoint("TOP", last, "BOTTOM")
		end
		last = cbs_group[name]
	end
end

groupFrame:SetScript("OnEvent", function()
	RefreshGroupRoster()
end)

groupFrame:SetScript("OnShow", function()
	selectAllBtn:SetEnabled(true)
	RefreshGroupRoster()
	groupFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
end)

groupFrame:SetScript("OnHide", function()
	wipe(modified)
	groupFrame:UnregisterEvent("GROUP_ROSTER_UPDATE")
end)

-------------------------------------------------
-- button
-------------------------------------------------
local importBtn = GRA:CreateButton(importFrame, L["Import"], "red", {68, 20}, "GRA_FONT_SMALL")
importBtn:SetPoint("BOTTOMLEFT", 5, 5)
importBtn:SetFrameLevel(129)
importBtn:SetScript("OnClick", function()
	GRA:Debug("|cff87CEEB---------- Import ----------|r")
	local added = {}
	for n, class in pairs(modified) do
		class = class or nil -- false: class unknown
		-- only add: members already in the roster are never overwritten (H4)
		if not _G[GRA_R_Roster][n] then
			if LGN:IsInGuild(n) or GRA_Variables["testAdmin"] then -- test admin may import anyone
				_G[GRA_R_Roster][n] = {["class"]=class, ["role"]="DPS"}
				table.insert(added, GRA:GetClassColoredName(n, class))
				if GRA:Debug() then
					GRA:Debug(n .. " " .. tostring(GRA:GetLocalizedClassName(class) or class) .. " (imported)")
				end
			else
				GRA:Print(L["Failed to import, %s is not in your guild."]:format(GRA:GetClassColoredName(n, class)))
			end
		end
	end
	wipe(modified) -- imported, empty this table
	if #added ~= 0 then
		GRA:Print(L["Imported: "] .. GRA:TableToString(added))
	end
	importFrame:Hide()
	
	gra.configFrame:Show()
	-- refresh the sheet now!
	GRA:FireEvent("GRA_ROSTER")
end)

selectAllBtn = GRA:CreateButton(importFrame, L["Select All"], "red", {68, 20}, "GRA_FONT_SMALL")
selectAllBtn:SetEnabled(false)
selectAllBtn:SetPoint("BOTTOMRIGHT", -5, 5)
selectAllBtn:SetFrameLevel(129)
selectAllBtn:SetScript("OnClick", function()
	for i = 1, #currentInGroup do
		local name = currentInGroup[i][1]
		local class = currentInGroup[i][2]
		if not _G[GRA_R_Roster][name] then -- roster members stay as they are
			cbs_group[name]:SetChecked(true)
			OnMemberClicked(name, class, true)
		end
	end
end)

-------------------------------------------------
-- show/hide
-------------------------------------------------
importFrame:SetScript("OnHide", function(self)
	self:Hide()
end)
local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
-- eventFrame:RegisterEvent("PLAYER_LOGOUT")

local raidDate = nil
local encounterInfo = {}

local function StopListening()
	eventFrame:UnregisterEvent("GROUP_ROSTER_UPDATE")
	eventFrame:UnregisterEvent("ENCOUNTER_START")
	eventFrame:UnregisterEvent("ENCOUNTER_END")
end

-- retail fix-up (H2): full names ("Name-NormalizedRealm") of everyone in the group.
-- complete is false if any name was missing, unknown or secret: then nobody may be treated as gone.
local function ScanGroup()
	local inGroup, complete = {}, true
	local n = GetNumGroupMembers(LE_PARTY_CATEGORY_HOME)
	if n == 0 then complete = false end
	for i = 1, n do
		-- name, rank, subgroup, level, class, fileName, zone, online, isDead, role, isML = GetRaidRosterInfo(index)
		local playerName = GetRaidRosterInfo(i)
		if not playerName or GRA:IsSecret(playerName) or playerName == "" or playerName == UNKNOWNOBJECT then
			complete = false
		else
			inGroup[GRA:GetFullName(playerName)] = true
		end
	end
	return inGroup, complete
end

-- isFirstScan: tracking has just started or resumed. Members already in the group then count from
-- the raid start at the latest (H1); only joins seen by later GROUP_ROSTER_UPDATEs use time().
local function RaidRosterUpdate(isFirstScan)
	local log = _G[GRA_R_RaidLogs][raidDate]
	-- 意外删除了刚刚创建的记录，再次询问 (log deleted while tracking: stop listening and ask once)
	if not log then
		StopListening()
		GRA:StartTracking()
		return
	end

	local attendances = log["attendances"]
	local startTime = select(2, GRA:GetRaidStartTime(raidDate))
	local endTime = select(2, GRA:GetRaidEndTime(raidDate))
	local now = time()
	local inGroup, complete = ScanGroup()
	local updateNeeded = false

	-- joinTime
	for playerName in pairs(inGroup) do
		local t = attendances[playerName]
		-- only log players in roster (they have an entry in this log)
		if _G[GRA_R_Roster][playerName] and t then
			if not t[3] then
				-- record joinTime and check attendance (PRESENT or PARTIAL)
				local joinTime = isFirstScan and math.min(now, startTime) or now
				attendances[playerName] = {GRA:CheckAttendanceStatus(joinTime, startTime), nil, joinTime}
				updateNeeded = true
			elseif t[4] then
				-- re-join group, delete leaveTime
				t[4] = nil
				t[1] = GRA:CheckAttendanceStatus(t[3], startTime)
				updateNeeded = true
			end
		end
	end

	-- leaveTime: present (joined, not left) but not in the group any more.
	-- Skipped when the scan wasn't complete, so a hidden name never counts as a leave.
	if complete then
		for playerName, t in pairs(attendances) do
			if t[3] and not t[4] and not inGroup[playerName] then
				-- 记录离团时间，并更新出勤
				t[4] = now
				t[1] = GRA:CheckAttendanceStatus(t[3], startTime, t[4], endTime)
				updateNeeded = true
			end
		end
	end

	if updateNeeded then
		-- refresh sheet and logs
		GRA:FireEvent("GRA_RAIDLOGS", raidDate)
	end
end

---------------------------------------------------
-- start/stop tracking
---------------------------------------------------
function GRA:StartTracking(instanceName, difficultyName)
	raidDate = GRA:Date()

	local text = L["Keep track of boss kills and attendances during this raid session?"]
	if instanceName and difficultyName then
		text = text.."\n|cff909090"..L["Raid: "]..instanceName.." "..difficultyName
	end

	-- "Resume last raid" is a checkbox of the queued static popup (REVIEW.md M21)
	local canResume = _G[GRA_R_Config]["lastRaidDate"] and _G[GRA_R_Config]["lastRaidDate"] ~= raidDate
	local options = {key = "track"}
	if canResume then
		options.checkboxes = {{text = L["Resume last raid"]}}
	end

	GRA:CreateStaticPopup(L["Track This Raid"], text, function(checked)
		if GRA:Getn(_G[GRA_R_Roster]) == 0 then -- no member
			GRA:Print(L["In order to start tracking, you have to import members in Config."])
			return
		end
		if not (canResume and checked[1]) then -- new raid (no raid log before)
			GRA:Print(L["Raid tracking has started."])
			_G[GRA_R_Config]["lastRaidDate"] = raidDate
		else
			-- resume last raid
			raidDate = _G[GRA_R_Config]["lastRaidDate"]
			GRA:Print(L["Resumed last raid (%s)."]:format(GRA:FormatDate(raidDate)))
		end
		
		-- init date
		if not _G[GRA_R_RaidLogs][raidDate] then
			_G[GRA_R_RaidLogs][raidDate] = {["attendances"]={}, ["details"]={}, ["bosses"]={}}
			-- init all members with "ABSENT" (former members are not added to new logs)
			for n, t in pairs(_G[GRA_R_Roster]) do
				if not GRA:IsFormerMember(n) then
					_G[GRA_R_RaidLogs][raidDate]["attendances"][n] = {"ABSENT"}
				end
			end
			-- init note
			if instanceName and difficultyName then
				_G[GRA_R_RaidLogs][raidDate]["note"] = instanceName.." "..difficultyName
			end
			-- init raid hours
			_G[GRA_R_RaidLogs][raidDate]["startTime"] = select(2, GRA:GetRaidStartTime(raidDate))
			_G[GRA_R_RaidLogs][raidDate]["endTime"] = select(2, GRA:GetRaidEndTime(raidDate))
		end

		RaidRosterUpdate(true) -- scan raid for attendance (members already here count from the start)
		eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
		eventFrame:RegisterEvent("ENCOUNTER_START")
		eventFrame:RegisterEvent("ENCOUNTER_END")
		-- state first: listeners run inside FireEvent
		gra.isTracking = true
		gra.trackingDate = raidDate
		GRA:FireEvent("GRA_TRACK", raidDate)
		GRA:FireEvent("GRA_RAIDLOGS", raidDate)
	end, function()
		eventFrame:UnregisterEvent("GROUP_ROSTER_UPDATE")
		eventFrame:UnregisterEvent("ENCOUNTER_START")
		eventFrame:UnregisterEvent("ENCOUNTER_END")
		gra.isTracking = false
		gra.trackingDate = nil
		GRA:FireEvent("GRA_TRACK")
	end, options)
end

-- manually stop tracking
function GRA:StopTracking(force)
	if not force then
		local text = L["Stop tracking boss kills and attendances?"]
		GRA:CreateStaticPopup(L["Stop Tracking"], text, function()
			GRA:Print(L["Raid tracking has stopped."])
			eventFrame:UnregisterEvent("GROUP_ROSTER_UPDATE")
			eventFrame:UnregisterEvent("ENCOUNTER_START")
			eventFrame:UnregisterEvent("ENCOUNTER_END")
			gra.isTracking = false
			gra.trackingDate = nil
			GRA:FireEvent("GRA_TRACK")
			wipe(encounterInfo)
		end, nil, {key = "stopTracking"})
	else
		GRA:Print(L["Raid tracking has stopped."])
		eventFrame:UnregisterEvent("GROUP_ROSTER_UPDATE")
		eventFrame:UnregisterEvent("ENCOUNTER_START")
		eventFrame:UnregisterEvent("ENCOUNTER_END")
		gra.isTracking = false
		gra.trackingDate = nil
		GRA:FireEvent("GRA_TRACK")
		wipe(encounterInfo)
	end
end

---------------------------------------------------
-- events
---------------------------------------------------
-- check permission and ask whether to track
function eventFrame:PLAYER_ENTERING_WORLD()
	if (IsInGuild() or GRA_Variables["testAdmin"]) and gra.isAdmin == nil then -- check permission
		-- listen first: GRA_PERMISSION can fire inside CheckPermissions (events are synchronous)
		GRA:RegisterEvent("GRA_PERMISSION", "Events_CheckPermissions", function(isAdmin)
			-- GRA:UnregisterEvent("GRA_PERMISSION", "Events_CheckPermissions")
			if isAdmin then
				eventFrame:PLAYER_ENTERING_WORLD()
			end
		end)
		GRA:CheckPermissions()
	elseif gra.isAdmin then -- track?
		local name, instanceType, difficulty, difficultyName, maxPlayers, playerDifficulty, isDynamicInstance, mapID, instanceGroupSize = GetInstanceInfo()
		if not gra.isTracking and instanceType == "raid" and difficulty ~= 17 and IsInRaid() then -- and UnitIsGroupLeader("player")
			GRA:StartTracking(name, difficultyName)
		end
	end
end

function eventFrame:GROUP_ROSTER_UPDATE()
	if IsInRaid() or IsInGroup(LE_PARTY_CATEGORY_HOME) then
		RaidRosterUpdate() -- keep track of join_time
	else -- left group
		eventFrame:UnregisterEvent("GROUP_ROSTER_UPDATE")
		eventFrame:UnregisterEvent("ENCOUNTER_START")
		eventFrame:UnregisterEvent("ENCOUNTER_END")
		GRA:Print(L["Raid tracking has stopped."])
		gra.isTracking = false
		gra.trackingDate = nil
		GRA:FireEvent("GRA_TRACK")
		wipe(encounterInfo)
	end
end

function eventFrame:ENCOUNTER_START(encounterID, encounterName, difficultyID, groupSize)
	-- local name, groupType, isHeroic, isChallengeMode, displayHeroic, displayMythic, toggleDifficultyID = GetDifficultyInfo(difficultyID)
	encounterID = encounterID..difficultyID
	local startTime = time()
	if not encounterInfo[encounterID] then -- first pull
		encounterInfo[encounterID] = {encounterName, difficultyID, startTime, startTime, nil, 0}
	else -- pull after wipe
		encounterInfo[encounterID][3] = startTime
	end
end

function eventFrame:ENCOUNTER_END(encounterID, encounterName, difficultyID, groupSize, success)
	encounterID = encounterID .. difficultyID
	-- log deleted while tracking: the next roster update asks again
	if not _G[GRA_R_RaidLogs][raidDate] then return end

	-- search in SV
	local index = 0
	for i, bt in ipairs(_G[GRA_R_RaidLogs][raidDate]["bosses"]) do
		if bt[1] == encounterName and bt[2] == difficultyID then
			index = i
			break
		end
	end

	local endTime = time()
	if not encounterInfo[encounterID] then -- disconnected
		if index == 0 then -- not in SV, create new
			encounterInfo[encounterID] = {encounterName, difficultyID, nil, nil, endTime, 0}
		else -- load from SV
			encounterInfo[encounterID] = GRA:Copy(_G[GRA_R_RaidLogs][raidDate]["bosses"][index]) -- a copy, not the saved table (M3)
		end
	else
		if index ~= 0 then
			-- MUST restore start time and wipe count (可能在重载之后开始战斗)
			encounterInfo[encounterID][4] = _G[GRA_R_RaidLogs][raidDate]["bosses"][index][4]
			encounterInfo[encounterID][6] = _G[GRA_R_RaidLogs][raidDate]["bosses"][index][6]
		end
		encounterInfo[encounterID][3] = endTime - encounterInfo[encounterID][3] -- duration
	end

	-- update end time and members, always available!
	encounterInfo[encounterID][5] = endTime
	encounterInfo[encounterID][7] = GRA:GetPlayersInRaid()
	
	-- wipe
	if success == 0 then
		if encounterInfo[encounterID][3] then
			if encounterInfo[encounterID][3] >= 30 then -- has duration of this pull and fight duration >= 30
				encounterInfo[encounterID][6] = encounterInfo[encounterID][6] + 1
			end
		else -- no start time, consider as wipe
			encounterInfo[encounterID][6] = encounterInfo[encounterID][6] + 1
		end
		encounterInfo[encounterID][3] = nil
	end

	-- save, no matter kill or not
	if index == 0 then
		table.insert(_G[GRA_R_RaidLogs][raidDate]["bosses"], GRA:Copy(encounterInfo[encounterID]))
	else
		-- explicit fields: [3] is nil after a wipe, so unpack() could stop at 2 (M3)
		local e = encounterInfo[encounterID]
		_G[GRA_R_RaidLogs][raidDate]["bosses"][index] = {e[1], e[2], e[3], e[4], e[5], e[6], e[7] and GRA:Copy(e[7])}
	end
	GRA:FireEvent("GRA_BOSS", raidDate)

	if success == 1 then
		-- forget the kill; a later pull starts a new entry and restores first pull / wipes from the log
		encounterInfo[encounterID] = nil
	end
end

eventFrame:SetScript("OnEvent", function(self, event, ...)
	self[event](self, ...)
end)

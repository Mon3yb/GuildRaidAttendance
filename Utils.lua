local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L

-- Midnight (12.x) "secret values": some unit data can be hidden from addons in combat.
-- Comparing or concatenating a secret value errors, so skip such values.
function GRA:IsSecret(v)
	if issecretvalue then
		local ok, secret = pcall(issecretvalue, v)
		return ok and secret
	end
	return false
end

-- role icons (retail fix-up): Blizzard's own role atlases instead of the old 16px BLP files
local ROLE_ATLAS = {TANK = "roleicon-tiny-tank", HEALER = "roleicon-tiny-healer", DPS = "roleicon-tiny-dps"}
function GRA:SetRoleIcon(button, role)
	button:SetNormalAtlas(ROLE_ATLAS[role] or ROLE_ATLAS.DPS)
end
function GRA:GetRoleIconMarkup(role)
	return "|A:" .. (ROLE_ATLAS[role] or ROLE_ATLAS.DPS) .. ":14:14|a"
end

-- #GRA:admin1,admin2
-- permission control
function GRA:IsAdmin()
	-- retail fix-up: "/gra testadmin" makes this character an admin without a #GRA: line (for testing)
	if GRA_Variables and GRA_Variables["testAdmin"] then
		gra.admins = {UnitName("player")}
		gra.isAdmin = true
		GRA:FireEvent("GRA_PERMISSION", true)
		if GRA_Variables["minimalMode"] then
			GRA_Variables["minimalMode"] = false
			GRA:FireEvent("GRA_MINI", false)
		end
		return true
	end

	local info = C_GuildInfo.GetInfoText()
	if not info or info == "" then
		-- GRA:Debug("|cff87CEEBGRA:IsAdmin: |rfailed")
		return -- nil
	end
	local lines = {strsplit("\n", info)}
	for _, line in pairs(lines) do
		if (string.find(line, "#GRA:")) then
			GRA:Debug("|cff87CEEBGRA:IsAdmin: |r" .. line)
			-- multi-admin
			gra.admins = GRA:GetAdminEntries() or {}
			local isListed = false
			for _, e in ipairs(gra.admins) do
				if GRA:AdminEntryMatches(e, UnitName("player")) then isListed = true end
			end
			if isListed then
			-- if string.sub(line, 6) == UnitName("player") then
				gra.isAdmin = true
				GRA:FireEvent("GRA_PERMISSION", true)
				-- force disable minimode
				if GRA_Variables["minimalMode"] then
					GRA_Variables["minimalMode"] = false
					GRA:FireEvent("GRA_MINI", false)
				end
				return true
			else
				gra.isAdmin = false
				GRA:FireEvent("GRA_PERMISSION", false)
				return false
			end
		end
	end
	gra.admins = {}
	gra.isAdmin = false
	GRA:FireEvent("GRA_PERMISSION", nil) -- nil , no admin
	return false
end

-- retail fix-up: "#GRA:" entries may be "Name" (any realm) or "Name-Realm" (only that realm).
-- Realm names are compared without spaces, dashes, apostrophes and case ("Twisting Nether" = "TwistingNether").
local function NormRealm(r)
	return (r or ""):gsub("[%s%-']", ""):lower()
end

-- does a #GRA: entry match the character "name" (with or without realm; no realm = own realm)?
function GRA:AdminEntryMatches(entry, name)
	entry = strtrim(entry or "")
	if entry == "" or not name then return false end
	local eName, eRealm = entry:match("^([^%-]+)%-(.+)$")
	eName = (eName or entry):lower()
	local nName, nRealm = name:match("^([^%-]+)%-(.+)$")
	nName = (nName or name):lower()
	if eName ~= nName then return false end
	if not eRealm then return true end
	return NormRealm(eRealm) == NormRealm(nRealm or GetNormalizedRealmName() or GetRealmName())
end

-- names listed in the guild info "#GRA:" line(s), or nil if the guild info isn't available
function GRA:GetAdminEntries()
	local info = C_GuildInfo.GetInfoText and C_GuildInfo.GetInfoText()
	if not info or info == "" then return end
	local entries, found = {}, false
	for _, line in pairs({strsplit("\n", info)}) do
		local list = line:match("#GRA:(.*)")
		if list then
			found = true
			for _, n in pairs({strsplit(",", list)}) do
				n = strtrim(n)
				if n ~= "" then entries[#entries + 1] = n end
			end
		end
	end
	return entries, found
end

-- retail fix-up: only accept roster/log data from members named in the guild info "#GRA:" line
-- (the real admins; test admin mode does not count)
function GRA:IsTrustedSender(sender)
	if not sender or GRA:IsSecret(sender) then return false end
	local entries = GRA:GetAdminEntries()
	if not entries then return false end
	for _, e in ipairs(entries) do
		if GRA:AdminEntryMatches(e, sender) then return true end
	end
	return false
end

local trial, count = nil, 0
-- TODO: update with GUILD_ROSTER_UPDATE
function GRA:CheckPermissions()
	-- permission control
	if GRA:IsAdmin() == nil then -- check failed
		if not trial then -- check 10 more times
			securecall(C_GuildInfo.GuildRoster)
			trial = C_Timer.NewTicker(1.5, function()
				securecall(C_GuildInfo.GuildRoster)
				count = count + 1
				GRA:Debug("|cff87CEEBGRA:CheckPermissions():|r " .. count)
				GRA:CheckPermissions() -- try again
			end, 10)
		end
	else
		if trial then
			trial:Cancel()
			count = 0
			trial = nil
			GRA:Debug("|cff87CEEBGRA:CheckPermissions()|r: cancelled with success")
		end
	end
end

------------------------------------------------
-- General
------------------------------------------------
function GRA:RGBtoHEX(r, g, b)
	return string.format("%02x%02x%02x", r * 255, g * 255, b * 255)
end

function GRA:Round(n)
	if n < 0 then
		return math.ceil(n)
	elseif math.ceil(n) == n then -- is integer
		return n
	else
		return math.ceil(n)-1
	end
end

function GRA:Calc(ex)
	--[[
		Calc
		Simple inline calculator

		Version: v1.2.0.8
		Date:    2016-08-01T20:09:59Z
		Author:  lenwe-saralonde
	]]
	local func, errorMessage = loadstring('return ' .. ex, ex);
	
	if (not func) then
		return false, errorMessage
	end
	
	local status, result = pcall(func);
	
	return status, result
end

function GRA:HexToRGB(color, a)
	local r = tonumber("0x" .. string.sub(color, 1, 2))/255
	local g = tonumber("0x" .. string.sub(color, 3, 4))/255
	local b = tonumber("0x" .. string.sub(color, 5, 6))/255

	if a then
		return r, g, b, a
	else
		return r, g, b
	end
end

function GRA:RGBToHex(r, g, b)
	r = string.format("%x", r * 255)
	g = string.format("%x", g * 255)
	b = string.format("%x", b * 255)
	return r .. g .. b
end


------------------------------------------------
-- Table
------------------------------------------------
function GRA:TContains(t, v)
	for _, value in pairs(t) do
		if value == v then return true end
	end
	return false
end

function GRA:TContainsKey(t, k)
	if t[k] ~= nil then
		return true
	end
	return false
end

function GRA:Getn(t)
	local count = 0
	for k, v in pairs(t) do
		count = count + 1
	end
	return count
end

function GRA:GetIndex(t, e)
	for i = 1, #t do
		if e == t[i] then
			return i
		end
	end
	return nil
end

function GRA:Copy(t)
	local newTbl = {}
	for k, v in pairs(t) do
        if type(v) == "table" then  
            newTbl[k] = GRA:Copy(v)
        else  
            newTbl[k] = v  
        end  
	end
	return newTbl
end

-- function GRA:Copy(from, to)
-- 	for k, v in pairs(from) do
--         if type(v) == "table" then  
--             to[k] = {}
--             GRA:Copy(v, to[k])
--         else  
--             to[k] = v
--         end  
-- 	end
-- end

function GRA:Remove(t, v)
	for i = 1, #t do
		if t[i] == v then
			table.remove(t, i)
			return
		end
	end
end

function GRA:RemoveElementsByKeys(tbl, keys) -- keys is a table
	local newTbl = {}
	for k, v in pairs(tbl) do
		if not GRA:TContains(keys, k) then
			newTbl[k] = tbl[k]
		end
	end
	return newTbl
end

function GRA:Sort(t, k1, order1, k2, order2, k3, order3)
	table.sort(t, function(a, b)
		if a[k1] ~= b[k1] then
			if order1 == "ascending" then
				return a[k1] < b[k1]
			else -- "descending"
				return a[k1] > b[k1]
			end
		elseif k2 and order2 and a[k2] ~= b[k2] then
			if order2 == "ascending" then
				return a[k2] < b[k2]
			else -- "descending"
				return a[k2] > b[k2]
			end
		elseif k3 and order3 and a[k3] ~= b[k3] then
			if order3 == "ascending" then
				return a[k3] < b[k3]
			else -- "descending"
				return a[k3] > b[k3]
			end
		end
	end)
	return t
end

function GRA:TableToString(tbl, sep, noEndDot)
	-- if string then return it
	if type(tbl) == "string" then return tbl end
	if type(tbl) ~= "table" or #tbl == 0 then return "" end
	
	if not sep then sep = ", " end

	local s = tbl[1]
	for i = 2, #tbl do
		s = s .. sep .. tbl[i]
	end
	if not noEndDot then s = s .. "." end
	return s
end

------------------------------------------------
-- GRA Data
------------------------------------------------
function GRA:GetPlayers()
	local players = {}
	for pName, pTable in pairs(_G[GRA_R_Roster]) do
		table.insert(players, pName)
	end
	return players
end

function GRA:GetGuildRoster(rank)
	local roster = {}
	SetGuildRosterShowOffline(true)
	-- two-key sort CANNOT revers sort!!!
	--SortGuildRoster("name")
	-- retail: don't rely on the roster sort order, filter every member by rank
	local n = GetNumGuildMembers()
	for i = 1, n do
		local fullName, _, rankIndex, _, _, _, _, _, _, _, class = GetGuildRosterInfo(i)
		if fullName and not GRA:IsSecret(fullName) and rankIndex and rankIndex <= rank - 1 then
			table.insert(roster, {["name"] = fullName, ["class"] = class, ["rankIndex"] = rankIndex})
		end
	end
	table.sort(roster, function(a, b)
		if a.rankIndex ~= b.rankIndex then return a.rankIndex < b.rankIndex end
		return a.name < b.name
	end)
	return roster
end

function GRA:GetShortName(fullName)
	local shortName = strsplit("-", fullName)
	return shortName
end

function GRA:GetClassColoredName(fullName, class)
	if not fullName then return "" end
	local name = GRA:GetShortName(fullName)

	if not class then
		if not _G[GRA_R_Roster][fullName] then -- grey (deleted players)
			return "|cff909090" .. name .. "|r"
		end
		class = _G[GRA_R_Roster][fullName]["class"]
	end
	
	if not RAID_CLASS_COLORS[class] then -- wrong class
		return "|cff909090" .. name .. "|r"
	else
		return "|c" .. RAID_CLASS_COLORS[class].colorStr .. name .. "|r"
	end
end

-- retail fix-up (M1): realm names in "Name-Realm" keys use the normalised form, without spaces
-- or hyphens ("Azjol-Nerub" -> "AzjolNerub"), as guild roster names (and so roster keys) do.
local function StripRealm(realm)
	return (string.gsub(realm, "[%s%-]", ""))
end

-- the player's own realm, normalised
function GRA:GetNormalizedRealm()
	local realm = GetNormalizedRealmName() -- can be nil early during loading
	if not realm or realm == "" then
		realm = StripRealm(GetRealmName() or "")
	end
	return realm
end

-- "Name" or "Name-Realm" (not secret) -> "Name-NormalizedRealm"; no realm means the player's own realm
function GRA:GetFullName(name)
	local short, realm = string.match(name, "^([^%-]+)%-(.+)$")
	if short then
		return short .. "-" .. StripRealm(realm)
	end
	return name .. "-" .. GRA:GetNormalizedRealm()
end

function GRA:GetPlayersInRaid()
	if IsInRaid() then
		local raidInfo = {}
		for i = 1, 40 do
			local name, rank, subgroup, level, class, fileName, zone, online, isDead, role, isML, combatRole = GetRaidRosterInfo(i)
			if name and not GRA:IsSecret(name) and not GRA:IsSecret(subgroup) then
				if not raidInfo[subgroup] then raidInfo[subgroup] = {} end
				table.insert(raidInfo[subgroup], GRA:GetFullName(name))
			 end
		end
		return raidInfo
	end
end

function GRA:GetDifficultyInfo(difficultyID)
	if difficultyID == 14  or difficultyID == 3 or difficultyID == 4 then
		return "N"
	elseif difficultyID == 15 or difficultyID == 5 or difficultyID == 6 then
		return "H"
	elseif difficultyID == 16 then
		return "M"
	elseif difficultyID == 17 or difficultyID == 7 then
		return "LFR"
	else
		return "?"
	end
end

local classTable = LocalizedClassList(false)
function GRA:GetLocalizedClassName(class)
	return classTable[class]
end

gra.mainAlt = {}
function GRA:UpdateMainAlt()
	wipe(gra.mainAlt)
	for n, t in pairs(_G[GRA_R_Roster]) do
		if t["altOf"] then
			if not gra.mainAlt[t["altOf"]] then gra.mainAlt[t["altOf"]] = {} end
			table.insert(gra.mainAlt[t["altOf"]], n)
		end
	end
end

function GRA:IsAlt(n)
	if _G[GRA_R_Roster][n] and _G[GRA_R_Roster][n]["altOf"] then
		return _G[GRA_R_Roster][n]["altOf"]
	end
end

-- retail fix-up (H5): a member marked as left keeps the roster entry and its history:
-- _G[GRA_R_Roster][name]["left"] = {["date"] = "YYYYMMDD", ["note"] = text}.
-- A former member is one marked as left, or an alt whose main is marked as left.
-- Former members are hidden from the sheet by default and are not added to new logs.
function GRA:IsFormerMember(n)
	local t = _G[GRA_R_Roster][n]
	if not t then return false end
	if t["left"] then return true end
	local main = t["altOf"] and _G[GRA_R_Roster][t["altOf"]]
	return (main and main["left"]) and true or false
end

function GRA:GetAttendeesAndAbsentees(logTable, filterMainAlt)
	local attendees, absentees = {}, {}
	for n, t in pairs(logTable["attendances"]) do
		if t[3] then
			table.insert(attendees, n)
		else -- ABSENT or ONLEAVE
			table.insert(absentees, n)
		end
	end

	if filterMainAlt then
		-- process main-alt
		for i = #attendees, 1, -1 do
			local n = attendees[i]
			if _G[GRA_R_Roster][n] and _G[GRA_R_Roster][n]["altOf"] then
				if GRA:GetIndex(attendees, _G[GRA_R_Roster][n]["altOf"]) then
					-- main already exists in attendees, remove it
					table.remove(attendees, i)
				else
					-- convert to main!
					attendees[i] = _G[GRA_R_Roster][n]["altOf"]
				end
			end
		end

		for i = #absentees, 1, -1 do
			local n = absentees[i]
			if _G[GRA_R_Roster][n] and _G[GRA_R_Roster][n]["altOf"] then -- is alt
				if GRA:TContains(absentees, _G[GRA_R_Roster][n]["altOf"]) then
					-- main already exists in absentees, remove it
					table.remove(absentees, i)
				else
					if GRA:TContains(attendees, _G[GRA_R_Roster][n]["altOf"]) then
						-- main exists in attendees, remove it from absentees
						table.remove(absentees, i)
					else
						-- convert to main!
						absentees[i] = _G[GRA_R_Roster][n]["altOf"]
					end
				end
			else -- is main
				if GRA:TContains(attendees, n) then
					-- main exists in attendees, remove it from absentees
					table.remove(absentees, i)
				end
			end
		end
	end

	return attendees, absentees
end

------------------------------------------------
-- Date & Time
------------------------------------------------
-- Day and month names (retail fix-up, M6). Blizzard's CALENDAR_WEEKDAY_NAMES / CALENDAR_FULLDATE_MONTH_NAMES
-- are only read and copied, never changed: writing into them could leave truncated (or broken UTF-8) names
-- in Blizzard's calendar and other addons, and taint the entries. Each (isShort, forceEnglish) combination gets its own table.
local ENGLISH_MONTH_NAMES = {"January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"}
local ENGLISH_WEEKDAY_NAMES = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"}

-- first n characters of a UTF-8 string (whole characters, not bytes)
local function Utf8Left(s, n)
	local out, count = {}, 0
	for ch in string.gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do
		count = count + 1
		if count > n then break end
		out[count] = ch
	end
	return table.concat(out)
end

local function BuildNames(blizzard, english, count, isShort, forceEnglish)
	local source = english
	if not forceEnglish and type(blizzard) == "table" then
		source = blizzard
	end
	local cutShort = isShort and (forceEnglish or not (GetLocale() == "zhCN" or GetLocale() == "zhTW"))
	local names = {}
	for i = 1, count do
		local n = source[i]
		if type(n) ~= "string" or GRA:IsSecret(n) then n = english[i] end
		names[i] = cutShort and Utf8Left(n, 3) or n
	end
	return names
end

local nameCache = {}
local function GetCachedNames(kind, isShort, forceEnglish)
	isShort, forceEnglish = isShort and true or false, forceEnglish and true or false
	local key = kind .. (isShort and "S" or "L") .. (forceEnglish and "E" or "")
	if nameCache[key] then return nameCache[key] end
	local names, blizzard
	if kind == "month" then
		blizzard = CALENDAR_FULLDATE_MONTH_NAMES
		names = BuildNames(blizzard, ENGLISH_MONTH_NAMES, 12, isShort, forceEnglish)
	else
		blizzard = CALENDAR_WEEKDAY_NAMES
		names = BuildNames(blizzard, ENGLISH_WEEKDAY_NAMES, 7, isShort, forceEnglish)
	end
	-- don't keep the English fallback if Blizzard's table just isn't there yet
	if forceEnglish or type(blizzard) == "table" then nameCache[key] = names end
	return names
end

-- a copy, so a caller can't change the cached names
local function GetNames(kind, isShort, forceEnglish)
	return {unpack(GetCachedNames(kind, isShort, forceEnglish))}
end

-- forceEnglish defaults to GRA_FORCE_ENGLISH
function GRA:GetMonthNames(isShort, forceEnglish)
	return GetNames("month", isShort, forceEnglish or GRA_FORCE_ENGLISH)
end

-- forceEnglish defaults to GRA_FORCE_ENGLISH
function GRA:GetWeekdayNames(isShort, forceEnglish)
	return GetNames("weekday", isShort, forceEnglish or GRA_FORCE_ENGLISH)
end

-- d: date string/number, "20170321" or 20170321
function GRA:DateToWeekday(d, forceEnglish)
	local year = string.sub(d, 1, 4)
	local month = string.sub(d, 5, 6)
	local day = string.sub(d, 7, 8)

	local sec = time({["day"]=day, ["month"]=month, ["year"]=year})
	local t = date("*t", sec)
	local wdNames = GetCachedNames("weekday", true, forceEnglish or GRA_FORCE_ENGLISH) -- read only
	
	return wdNames[t.wday], t.wday
end

-- http://lua-users.org/wiki/DayOfWeekAndDaysInMonthExample
local days_in_month = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}

local function isLeapYear(year)
	return year % 400 == 0 or (year % 4 == 0 and year % 100 ~= 0)
end

-- return numDays, firstWeekday
function GRA:GetAbsMonthInfo(month, year)
	local numDays, firstWeekday
	if month == 2 and isLeapYear(year) then
		numDays = 29
	else
		numDays = days_in_month[month]
	end
	firstWeekday = date("%w", time({["day"]=1, ["month"]=month, ["year"]=year})) + 1
	return numDays, firstWeekday
end

-- date header for GRA Attendance Sheet
function GRA:FormatDateHeader(d)
	-- weekdayNames = {"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"}
	local year = string.sub(d, 1, 4)
	local month = string.sub(d, 5, 6)
	local day = string.sub(d, 7, 8)

	local sec = time({["day"]=day, ["month"]=month, ["year"]=year})
	return L[date("%a", sec)] .. "\n" .. tonumber(day)
	-- local weekday = GRA:DateToWeekday(d)
	-- return weekday .. "\n" .. tonumber(day)
end

-- get current time, "20170305", "23:33"
function GRA:Date()
	local sec = time()
	-- local t = date("*t", sec)
	-- local year, month, day =  date("%Y", sec), date("%m", sec), date("%d", sec)
	-- local hour, minute = date("%H", sec), date("%M", sec)
	-- return year..month..day, hour..":"..minute
	return date("%Y%m%d", sec), date("%H:%M", sec)
end

-- get lockout reset day of this "week", init _G[GRA_R_Config]["startDate"]
function GRA:GetLockoutsResetDate()
	local t = GRA:Date()
	local wday = select(2, GRA:DateToWeekday(t))
	local offset = 0
	-- backward search
	if wday > gra.RAID_LOCKOUTS_RESET  then -- forward
		offset = gra.RAID_LOCKOUTS_RESET - wday
	elseif wday < gra.RAID_LOCKOUTS_RESET then -- backward
		offset = gra.RAID_LOCKOUTS_RESET - wday - 7
	end
	return GRA:NextDate(t, offset)
end

-- next valid date string, offset = 1 by default, "20170331"->"20170401"
function GRA:NextDate(d, offset)
	if not offset then offset = 1 end
	local year = string.sub(d, 1, 4)
	local month = string.sub(d, 5, 6)
	local day = string.sub(d, 7, 8) + offset
	local sec = time({["year"]=year, ["month"]=month, ["day"]=day})
	return date("%Y%m%d", sec)
end

function GRA:DateOffset(d1, d2)
	local t1, t2 = GRA:DateToSeconds(d1), GRA:DateToSeconds(d2)
	local offset = abs(t1 - t2) / (3600 * 24)
	return offset
end

-- 2017033112:30
function GRA:DateToSeconds(s, hasTime)
	local y = tonumber(string.sub(s, 1, 4))
	local M = tonumber(string.sub(s, 5, 6))
	local d = tonumber(string.sub(s, 7, 8))
	local h, m = 0, 0
	if hasTime then
		h = tonumber(string.sub(s, 9, 10))
		m = tonumber(string.sub(s, 12, 13))
	end
	local tbl = {year=y, month=M, day=d, hour=h, min=m}
	return time(tbl), tbl
end

function GRA:SecondsToTime(s)
	s = tonumber(s)
	return date("%H:%M", s)
end

-- time, seconds
function GRA:GetRaidStartTime(d)
	if d then
		if _G[GRA_R_RaidLogs][d]["startTime"] then -- has startTime
			return GRA:SecondsToTime(_G[GRA_R_RaidLogs][d]["startTime"]), _G[GRA_R_RaidLogs][d]["startTime"]
		else
			return _G[GRA_R_Config]["raidInfo"]["startTime"], GRA:DateToSeconds(d .. _G[GRA_R_Config]["raidInfo"]["startTime"], true)
		end
	else
		return _G[GRA_R_Config]["raidInfo"]["startTime"]
	end
end

function GRA:GetRaidEndTime(d)
	if d then
		if _G[GRA_R_RaidLogs][d]["endTime"] then -- has endTime
			return GRA:SecondsToTime(_G[GRA_R_RaidLogs][d]["endTime"]), _G[GRA_R_RaidLogs][d]["endTime"]
		else
			if _G[GRA_R_Config]["raidInfo"]["startTime"] > _G[GRA_R_Config]["raidInfo"]["endTime"] then -- 21:00-00:00(the next day)
				d = d + 1
			end
			return _G[GRA_R_Config]["raidInfo"]["endTime"], GRA:DateToSeconds(d .. _G[GRA_R_Config]["raidInfo"]["endTime"], true)
		end
	else
		return _G[GRA_R_Config]["raidInfo"]["endTime"]
	end
end

------------------------------------------------
-- Attendance
------------------------------------------------
-- retail fix-up (H1): "late grace" in minutes (raidInfo, sent with the roster). A join up to that many
-- minutes after the start still counts as on time. Anything that isn't a number 0-60 counts as 0 / 60.
GRA.MAX_LATE_GRACE = 60
function GRA:GetLateGrace()
	local raidInfo = _G[GRA_R_Config] and _G[GRA_R_Config]["raidInfo"]
	local grace = type(raidInfo) == "table" and tonumber(raidInfo["lateGrace"])
	if not grace or grace ~= grace or grace < 0 then return 0 end -- nil, NaN or negative
	return math.min(math.floor(grace), GRA.MAX_LATE_GRACE)
end

function GRA:CheckAttendanceStatus(joinTime, startTime, leaveTime, endTime)
	if joinTime and startTime and (joinTime > startTime + GRA:GetLateGrace() * 60) then
		return "PARTIAL" -- no need to check leaveTime
	end

	if leaveTime and endTime and (leaveTime < endTime) then
		return "PARTIAL"
	end

	return "PRESENT"
end

-- update attendance status when raid hours changed
function GRA:UpdateAttendanceStatus(d)
	if d then
		-- start/end time changed for this day
		local startTime = select(2, GRA:GetRaidStartTime(d))
		local endTime =  select(2, GRA:GetRaidEndTime(d))
		if startTime > endTime then GRA:Print(gra.colors.firebrick.s .. L["Invalid raid hours on "] .. GRA:FormatDate(d) .. ".") end
		
		for n, t in pairs(_G[GRA_R_RaidLogs][d]["attendances"]) do
			if t[3] then -- PRESENT or PARTIAL
				t[1] = GRA:CheckAttendanceStatus(t[3], startTime, t[4], endTime)
			end
		end
	end
end

-- 出勤率使用出勤分钟数计算
local function GetAttendanceRate(d, joinTime, leaveTime)
	if not joinTime then
		return 0
	else
		local startTime = select(2, GRA:GetRaidStartTime(d))
		local endTime = select(2, GRA:GetRaidEndTime(d))

		-- validate raid hours
		if startTime == endTime then
			GRA:Print(gra.colors.firebrick.s .. L["Invalid Raid Hours on "] .. d)
			return 0
		end

		if leaveTime and leaveTime < startTime then return 0 end -- leave before start

		joinTime = math.max(startTime, joinTime)
		leaveTime = leaveTime and math.min(endTime, leaveTime) or endTime
		
		if joinTime == startTime and leaveTime == endTime then
			return 1
		else
			return math.ceil((leaveTime - joinTime) / 60) / math.ceil((endTime - startTime) / 60)
		end
	end
end

-- count player loots
local function GetLoots(d, name)
	local loots = 0
	for _, t in pairs(_G[GRA_R_RaidLogs][d]["details"]) do
		-- TODO: add support for EPGP and DKP
		if t[1] == "LOOT" and t[3] == name then
			loots = loots + 1
		end
	end
	return loots
end

-- get main-alt attendance
function GRA:GetMainAltAttendance(d, mainName)
	local att, joinTime, leaveTime, isSitOut
	local loots = 0

	-- check main
	if _G[GRA_R_RaidLogs][d]["attendances"][mainName] then
		att = _G[GRA_R_RaidLogs][d]["attendances"][mainName][1]

		if _G[GRA_R_RaidLogs][d]["attendances"][mainName][3] then -- 大号有出勤
			joinTime = _G[GRA_R_RaidLogs][d]["attendances"][mainName][3]
			leaveTime = _G[GRA_R_RaidLogs][d]["attendances"][mainName][4] or select(2, GRA:GetRaidEndTime(d))
			-- main sit out
			if _G[GRA_R_RaidLogs][d]["attendances"][mainName][5] then isSitOut = true end
			-- main loots
			loots = loots + GetLoots(d, mainName)
		end
	end

	-- check alt
	if gra.mainAlt[mainName] then
		for _, altName in pairs(gra.mainAlt[mainName]) do
			if _G[GRA_R_RaidLogs][d]["attendances"][altName] then -- alt is in log
				if _G[GRA_R_RaidLogs][d]["attendances"][altName][3] then -- PRESENT or PARTIAL
					-- 大号没有出勤 or 小号先于大号进组
					if not joinTime or joinTime > _G[GRA_R_RaidLogs][d]["attendances"][altName][3] then
						-- att = _G[GRA_R_RaidLogs][d]["attendances"][altName][1]
						joinTime = _G[GRA_R_RaidLogs][d]["attendances"][altName][3]
					end
					-- 小号有退组时间，且小号后于大号退组
					if _G[GRA_R_RaidLogs][d]["attendances"][altName][4] and (not leaveTime or leaveTime < _G[GRA_R_RaidLogs][d]["attendances"][altName][4]) then
						leaveTime = _G[GRA_R_RaidLogs][d]["attendances"][altName][4]
					end
					-- check attendance status again
					if not leaveTime then leaveTime = select(2, GRA:GetRaidEndTime(d)) end -- main has no attendance
					att = GRA:CheckAttendanceStatus(joinTime, select(2, GRA:GetRaidStartTime(d)), leaveTime, select(2, GRA:GetRaidEndTime(d)))
					-- alt sit out
					if _G[GRA_R_RaidLogs][d]["attendances"][altName][5] then isSitOut = true end
					-- alt loots
					loots = loots + GetLoots(d, altName)
				else -- ABSENT or ONLEAVE
					if att == nil then
						att = _G[GRA_R_RaidLogs][d]["attendances"][altName][1]
					end
				end
			end
		end
	end

	-- print(d .. " name:" .. mainName .. " att:" .. att .. " join:" .. (joinTime or "") .. " leave:" .. (leaveTime or ""))
	return att, joinTime, leaveTime, GetAttendanceRate(d, joinTime, leaveTime), isSitOut, loots
end

-- calc AR and Loots
function GRA:CalcAtendanceRateAndLoots(from, to, progressBar, saveToSV)
	local today = GRA:Date()
	local logsNumber, logsNumber30, logsNumber60, logsNumber90, logsNumberSeason = 0, 0, 0, 0, 0
	local seasonStart = GRA:GetSeasonStart() -- "YYYYMMDD" or nil

	for d, _ in pairs(_G[GRA_R_RaidLogs]) do
		if from and to then
			if d >= from and d <= to then
				logsNumber = logsNumber + 1
			end
		else
			local dateOffset = GRA:DateOffset(d, today)
			if dateOffset < 30 then logsNumber30 = logsNumber30 + 1 end
			if dateOffset < 60 then logsNumber60 = logsNumber60 + 1 end
			if dateOffset < 90 then logsNumber90 = logsNumber90 + 1 end
			if seasonStart and d >= seasonStart then logsNumberSeason = logsNumberSeason + 1 end
			logsNumber = logsNumber + 1
		end
	end

	if logsNumber ~= 0 then
		if progressBar then progressBar:SetMaxValue(logsNumber) end
		GRA:Debug("|cff1E90FFCalculating attendance rate:|r " .. logsNumber)
	else
		if progressBar then
			-- fake value, in order to make "OnValueChanged -> value == maxValue" happen
			progressBar:SetMaxValue(1)
			progressBar:SetSmoothedValue(1)
		end
	end

	local playerAtts, playerLoots, dates = {}, {}, {}
	for n, t in pairs(_G[GRA_R_Roster]) do
		if not t["altOf"] then -- ignore alts
			playerAtts[n] = {
				-- {present, absent, late/leaveEarly, onLeave, ar, sitOut}
				["30"] = {0, 0, 0, 0, 0},
				["60"] = {0, 0, 0, 0, 0},
				["90"] = {0, 0, 0, 0, 0},
				["season"] = {0, 0, 0, 0, 0},
				["lifetime"] = {0, 0, 0, 0, 0, 0},
				["dailyAttendance"] = {}, -- joinTime / leaveTime
			}
			playerLoots[n] = 0
		end
	end

	local n = 1
	-- calc
	if from and to then
		for d, l in pairs(_G[GRA_R_RaidLogs]) do
			if d >= from and d <= to then
				-- store dates for Export.lua
				table.insert(dates, d)
				local counted = {} -- each main once per log, even when several of their alts are in it
				for name, t in pairs(l["attendances"]) do
					local main = GRA:IsAlt(name)
					-- main is added to roster after alt, (main is IGNORED)
					if main and not l["attendances"][main] then
						name = main
					end
					if playerAtts[name] and not counted[name] then -- exists in roster
						counted[name] = true
						local att, joinTime, leaveTime, ar, isSitOut, loots = GRA:GetMainAltAttendance(d, name) -- add alt attendance to main
						if att == "PRESENT" or att == "PARTIAL" then
							playerAtts[name]["lifetime"][1] = playerAtts[name]["lifetime"][1] + 1
							playerAtts[name]["lifetime"][5] = playerAtts[name]["lifetime"][5] + ar
							if att == "PARTIAL" then
								playerAtts[name]["lifetime"][3] = playerAtts[name]["lifetime"][3] + 1
							end
							if isSitOut then
								playerAtts[name]["lifetime"][6] = playerAtts[name]["lifetime"][6] + 1
							end
							playerLoots[name] = playerLoots[name] + loots
							-- joinTime & leaveTime
							playerAtts[name]["dailyAttendance"][d] = {joinTime, leaveTime}
						else -- ABSENT or ONLEAVE
							playerAtts[name]["lifetime"][2] = playerAtts[name]["lifetime"][2] + 1
							if att == "ONLEAVE" then
								playerAtts[name]["lifetime"][4] = playerAtts[name]["lifetime"][4] + 1
							end
						end
					end
				end

				if progressBar then
					progressBar:SetSmoothedValue(n)
					n = n + 1
				end
			end
		end

	else
		for d, l in pairs(_G[GRA_R_RaidLogs]) do
			local dateOffset = GRA:DateOffset(d, today)
			local counted = {} -- each main once per log, even when several of their alts are in it
			for name, t in pairs(l["attendances"]) do
				local main = GRA:IsAlt(name)
				-- main is added to roster after alt, (main is IGNORED)
				if main and not l["attendances"][main] then
					name = main
				end
				if playerAtts[name] and not counted[name] then -- exists in roster
					counted[name] = true
					local att, _, _, ar, isSitOut, loots = GRA:GetMainAltAttendance(d, name) -- add alt attendance to main
					if att == "PRESENT" or att == "PARTIAL" then
						playerAtts[name]["lifetime"][1] = playerAtts[name]["lifetime"][1] + 1
						playerAtts[name]["lifetime"][5] = playerAtts[name]["lifetime"][5] + ar
						if att == "PARTIAL" then
							playerAtts[name]["lifetime"][3] = playerAtts[name]["lifetime"][3] + 1
						end
						if isSitOut then
							playerAtts[name]["lifetime"][6] = playerAtts[name]["lifetime"][6] + 1
						end
						
						if seasonStart and d >= seasonStart then
							playerAtts[name]["season"][1] = playerAtts[name]["season"][1] + 1
							playerAtts[name]["season"][5] = playerAtts[name]["season"][5] + ar
							if att == "PARTIAL" then
								playerAtts[name]["season"][3] = playerAtts[name]["season"][3] + 1
							end
						end
						if dateOffset < 90 then
							playerAtts[name]["90"][1] = playerAtts[name]["90"][1] + 1
							playerAtts[name]["90"][5] = playerAtts[name]["90"][5] + ar
							if att == "PARTIAL" then
								playerAtts[name]["90"][3] = playerAtts[name]["90"][3] + 1
							end
						end
						if dateOffset < 60 then
							playerAtts[name]["60"][1] = playerAtts[name]["60"][1] + 1
							playerAtts[name]["60"][5] = playerAtts[name]["60"][5] + ar
							if att == "PARTIAL" then
								playerAtts[name]["60"][3] = playerAtts[name]["60"][3] + 1
							end
						end
						if dateOffset < 30 then
							playerAtts[name]["30"][1] = playerAtts[name]["30"][1] + 1
							playerAtts[name]["30"][5] = playerAtts[name]["30"][5] + ar
							if att == "PARTIAL" then
								playerAtts[name]["30"][3] = playerAtts[name]["30"][3] + 1
							end
						end
						playerLoots[name] = playerLoots[name] + loots
					else -- ABSENT or ONLEAVE
						playerAtts[name]["lifetime"][2] = playerAtts[name]["lifetime"][2] + 1
						if att == "ONLEAVE" then
							playerAtts[name]["lifetime"][4] = playerAtts[name]["lifetime"][4] + 1
						end

						if seasonStart and d >= seasonStart then
							playerAtts[name]["season"][2] = playerAtts[name]["season"][2] + 1
							if att == "ONLEAVE" then
								playerAtts[name]["season"][4] = playerAtts[name]["season"][4] + 1
							end
						end
						if dateOffset < 90 then
							playerAtts[name]["90"][2] = playerAtts[name]["90"][2] + 1
							if att == "ONLEAVE" then
								playerAtts[name]["90"][4] = playerAtts[name]["90"][4] + 1
							end
						end
						if dateOffset < 60 then
							playerAtts[name]["60"][2] = playerAtts[name]["60"][2] + 1
							if att == "ONLEAVE" then
								playerAtts[name]["60"][4] = playerAtts[name]["60"][4] + 1
							end
						end
						if dateOffset < 30 then
							playerAtts[name]["30"][2] = playerAtts[name]["30"][2] + 1
							if att == "ONLEAVE" then
								playerAtts[name]["30"][4] = playerAtts[name]["30"][4] + 1
							end
						end
					end
				end
			end

			if progressBar then
				progressBar:SetSmoothedValue(n)
				n = n + 1
			end
		end
	end
	
	for name, t in pairs(_G[GRA_R_Roster]) do
		if playerAtts[name] then
			-- calc ar
			if _G[GRA_R_Config]["arCalculationMethod"] == "A" then -- method A: AR = PRESENT / (PRESENT + ABSENT)
				playerAtts[name]["30"][5] = (playerAtts[name]["30"][5] == 0) and 0 or (playerAtts[name]["30"][5] / (playerAtts[name]["30"][1] + playerAtts[name]["30"][2]) * 100)
				playerAtts[name]["60"][5] = (playerAtts[name]["60"][5] == 0) and 0 or (playerAtts[name]["60"][5] / (playerAtts[name]["60"][1] + playerAtts[name]["60"][2]) * 100)
				playerAtts[name]["90"][5] = (playerAtts[name]["90"][5] == 0) and 0 or (playerAtts[name]["90"][5] / (playerAtts[name]["90"][1] + playerAtts[name]["90"][2]) * 100)
				playerAtts[name]["season"][5] = (playerAtts[name]["season"][5] == 0) and 0 or (playerAtts[name]["season"][5] / (playerAtts[name]["season"][1] + playerAtts[name]["season"][2]) * 100)
				playerAtts[name]["lifetime"][5] = (playerAtts[name]["lifetime"][5] == 0) and 0 or (playerAtts[name]["lifetime"][5] / (playerAtts[name]["lifetime"][1] + playerAtts[name]["lifetime"][2]) * 100)
			else -- method B: AR = PRESENT / ALL RAID DAYS
				playerAtts[name]["30"][5] = (playerAtts[name]["30"][5] == 0) and 0 or (playerAtts[name]["30"][5] / logsNumber30 * 100)
				playerAtts[name]["60"][5] = (playerAtts[name]["60"][5] == 0) and 0 or (playerAtts[name]["60"][5] / logsNumber60 * 100)
				playerAtts[name]["90"][5] = (playerAtts[name]["90"][5] == 0) and 0 or (playerAtts[name]["90"][5] / logsNumber90 * 100)
				playerAtts[name]["season"][5] = (playerAtts[name]["season"][5] == 0) and 0 or (playerAtts[name]["season"][5] / logsNumberSeason * 100)
				playerAtts[name]["lifetime"][5] = (playerAtts[name]["lifetime"][5] == 0) and 0 or (playerAtts[name]["lifetime"][5] / logsNumber * 100)
			end

			-- save
			if saveToSV then
				t["att30"] = playerAtts[name]["30"]
				t["att60"] = playerAtts[name]["60"]
				t["att90"] = playerAtts[name]["90"]
				t["attSeason"] = playerAtts[name]["season"]
				t["attLifetime"] = playerAtts[name]["lifetime"]
				t["loots"] = playerLoots[name]
			end
		end
	end

	table.sort(dates)
	return playerAtts, playerLoots, dates
end

--@debug@
-----------------------------------------
-- Fake raid logs for UI tests (retail fix-up)
-- /gra testlogs        creates logs on the configured raid days of the last weeks for the current roster
-- /gra testlogs clear  removes them again (only logs marked as test data)
-----------------------------------------
local NOTES_LATE = {"late, docked 30 min", "late (work)", "came 45 min late, docked", "late, no notice"}
local NOTES_EARLY = {"left early, docked 60 min", "left early (family)", "disconnect, left early"}
local NOTES_LEAVE = {"vacation", "sick", "work trip", "announced absence"}
local NOTES_ABSENT = {"no show", "no notice"}

-- small deterministic random per call (math.random is fine, but keep runs reproducible per name/date)
local function Roll(seed)
	local x = 0
	for i = 1, #seed do x = (x * 31 + seed:byte(i)) % 2147483647 end
	x = (x * 1103515245 + 12345) % 2147483648
	return x / 2147483648
end

local function Pick(list, r)
	return list[math.floor(r * #list) + 1] or list[1]
end

-- reliability per member: most are reliable, a few are not
local function Reliability(name)
	local r = Roll("rel" .. name)
	if r < .15 then return .55 end
	if r < .35 then return .75 end
	return .92
end

local function MakeAttendance(name, d, startSec, endSec)
	local r = Roll(name .. d)
	local rel = Reliability(name)
	local r2 = Roll(d .. name .. "x")
	if r < rel then
		-- attended
		if r2 < .12 then -- late
			local join = startSec + (20 + math.floor(Roll(name .. d .. "l") * 40)) * 60
			return {"PARTIAL", Pick(NOTES_LATE, Roll(name .. d .. "n")), join}
		elseif r2 < .2 then -- left early
			local leave = endSec - (30 + math.floor(Roll(name .. d .. "e") * 60)) * 60
			return {"PARTIAL", Pick(NOTES_EARLY, Roll(name .. d .. "n")), startSec - 300, leave}
		elseif r2 < .27 then -- benched (sit out counts as present)
			return {"PRESENT", "bench", startSec - 600, nil, true}
		else
			return {"PRESENT", nil, startSec - math.floor(Roll(name .. d .. "j") * 900)}
		end
	elseif r < rel + (1 - rel) * .5 then
		return {"ONLEAVE", Pick(NOTES_LEAVE, r2)}
	else
		return {"ABSENT", r2 < .5 and Pick(NOTES_ABSENT, r2 * 2) or nil}
	end
end

local function WeeksForDays(n)
	if n <= 1 then return 16 elseif n == 2 then return 8 elseif n == 3 then return 5 elseif n == 4 then return 4 end
	return 3
end

function GRA:GenerateTestLogs()
	if not gra.isAdmin then
		GRA:Print(gra.colors.firebrick.s .. L["Only admins can create raid logs. Type /gra testadmin first."])
		return
	end
	if GRA:Getn(_G[GRA_R_Roster]) == 0 then
		GRA:Print(gra.colors.firebrick.s .. L["The roster is empty. Import members first (Config > Roster > Import)."])
		return
	end
	local days = _G[GRA_R_Config]["raidInfo"]["days"]
	local weeks = WeeksForDays(#days)
	local today = GRA:Date()
	-- start at the lockout reset day "weeks" weeks back, so the sheet shows all of them
	local first = GRA:NextDate(GRA:GetLockoutsResetDate(), -7 * (weeks - 1))
	local created, d = 0, first
	for _ = 1, weeks * 7 do
		if d > today then break end
		local wday = select(2, GRA:DateToWeekday(d))
		if GRA:TContains(days, wday) and not _G[GRA_R_RaidLogs][d] then
			local startSec = GRA:DateToSeconds(d .. _G[GRA_R_Config]["raidInfo"]["startTime"], true)
			local endSec = GRA:DateToSeconds(d .. _G[GRA_R_Config]["raidInfo"]["endTime"], true)
			if endSec <= startSec then endSec = endSec + 24 * 3600 end -- raid ends after midnight
			local log = {["attendances"] = {}, ["details"] = {}, ["bosses"] = {}, ["testData"] = true,
				["note"] = L["Test raid (fake data)"], ["startTime"] = startSec, ["endTime"] = endSec}
			for name, t in pairs(_G[GRA_R_Roster]) do
				if not t["altOf"] then
					local att = MakeAttendance(name, d, startSec, endSec)
					-- sometimes a main brings one of their alts instead
					local alts = gra.mainAlt and gra.mainAlt[name]
					if alts and #alts > 0 and att[3] and Roll(name .. d .. "alt") < .3 then
						local alt = alts[1]
						log["attendances"][alt] = att
						log["attendances"][name] = {"ABSENT"}
					else
						log["attendances"][name] = att
						if alts then
							for _, alt in pairs(alts) do log["attendances"][alt] = {"ABSENT"} end
						end
					end
				end
			end
			_G[GRA_R_RaidLogs][d] = log
			created = created + 1
		end
		d = GRA:NextDate(d)
	end
	if GRA.SetSheetStartDate then GRA:SetSheetStartDate(nil) end -- the sheet shows the current week, so the fake weeks too
	GRA:Print(L["Created %d fake raid logs (marked as test data). Remove them with /gra testlogs clear."]:format(created))
	GRA:RefreshAfterTestLogs()
end

function GRA:ClearTestLogs()
	local removed = 0
	for d, log in pairs(_G[GRA_R_RaidLogs]) do
		if log["testData"] then
			_G[GRA_R_RaidLogs][d] = nil
			removed = removed + 1
		end
	end
	if GRA.SetSheetStartDate then GRA:SetSheetStartDate(nil) end -- back to the current week
	GRA:Print(L["Removed %d fake raid logs."]:format(removed))
	GRA:RefreshAfterTestLogs()
end

function GRA:RefreshAfterTestLogs()
	if GRA.ReloadRaidLogsList then GRA:ReloadRaidLogsList() end
	if GRA.RecalcAttendanceRates then GRA:RecalcAttendanceRates() end
end
--@end-debug@

------------------------------------------------
-- guild check (retail fix-up, H5)
------------------------------------------------
-- Flags roster members that are not in the guild (renamed, transferred or left), so an admin can
-- rename them or mark them as left. Names are compared as "Name-NormalizedRealm" (GRA:GetFullName).
-- gra.guildMembers: [Name-NormalizedRealm] = class file (or true), for every guild member; nil while
-- the full guild roster isn't known. Then nobody is flagged.
-- gra.guildCheckState: "ok", "noguild" (e.g. test admin: no check), "offline" (offline members are
-- hidden in the guild roster, so the list is incomplete) or "loading".
gra.guildMembers = nil
gra.guildCheckState = "loading"

-- true if the full guild roster is known and this roster member isn't in it (members marked as left
-- are not flagged)
function GRA:IsNotInGuild(name)
	if not gra.guildMembers then return false end
	local t = _G[GRA_R_Roster][name]
	if not t or t["left"] then return false end
	return not gra.guildMembers[GRA:GetFullName(name)]
end

local function ReadGuildRoster()
	if not IsInGuild() then return nil, "noguild" end
	-- with offline members hidden, the roster only lists who is online: that would flag everyone else
	if GetGuildRosterShowOffline and not GetGuildRosterShowOffline() then return nil, "offline" end
	local total = GetNumGuildMembers()
	if not total or total == 0 then return nil, "loading" end
	local members = {}
	for i = 1, total do
		local fullName, _, _, _, _, _, _, _, _, _, class = GetGuildRosterInfo(i)
		if not fullName or fullName == "" or GRA:IsSecret(fullName) then
			return nil, "loading" -- incomplete: flag nobody
		end
		if not class or GRA:IsSecret(class) then class = true end
		members[GRA:GetFullName(fullName)] = class
	end
	return members, "ok"
end

local lastFlagged
local function FlaggedKey()
	local flagged = {}
	for n in pairs(_G[GRA_R_Roster]) do
		if GRA:IsNotInGuild(n) then table.insert(flagged, n) end
	end
	table.sort(flagged)
	return table.concat(flagged, ",")
end

-- reads the guild roster now; fires GRA_GUILDCHECK when the set of flagged members changed
function GRA:RunGuildCheck()
	if not GRA_R_Roster or type(_G[GRA_R_Roster]) ~= "table" then return end -- SavedVariables not loaded yet
	local members, state = ReadGuildRoster()
	if state == "loading" and gra.guildMembers then
		return -- keep the last complete result until the roster is complete again
	end
	gra.guildMembers = members
	gra.guildCheckState = state
	local key = FlaggedKey()
	if key ~= lastFlagged then
		lastFlagged = key
		GRA:Debug("|cff87CEEBGuild check:|r " .. (key == "" and "-" or key))
		GRA:FireEvent("GRA_GUILDCHECK")
	end
end

-- GUILD_ROSTER_UPDATE fires on every online/offline change: check at most every 10 seconds
local guildCheckFrame = CreateFrame("Frame")
local checkPending, lastCheck = false, 0
local function ScheduleGuildCheck(delay)
	if checkPending then return end
	checkPending = true
	C_Timer.After(delay, function()
		checkPending = false
		lastCheck = GetTime()
		GRA:RunGuildCheck()
	end)
end

-- asks the server for a fresh guild roster (the server throttles this itself); the check follows
function GRA:RequestGuildCheck()
	if IsInGuild() then C_GuildInfo.GuildRoster() end
	ScheduleGuildCheck(1)
end

guildCheckFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
guildCheckFrame:RegisterEvent("GUILD_ROSTER_UPDATE")
guildCheckFrame:RegisterEvent("PLAYER_GUILD_UPDATE")
guildCheckFrame:SetScript("OnEvent", function(self, event, isInitialLogin, isReloadingUi)
	if event == "PLAYER_ENTERING_WORLD" then
		if isInitialLogin or isReloadingUi then
			if IsInGuild() then C_GuildInfo.GuildRoster() end
			ScheduleGuildCheck(5)
		end
	else
		ScheduleGuildCheck(math.max(2, 10 - (GetTime() - lastCheck)))
	end
end)

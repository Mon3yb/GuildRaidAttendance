local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L

-----------------------------------------
-- Seasons (retail fix-up)
-- The game only tells us the current Mythic+ season ID (C_MythicPlus.GetCurrentSeason),
-- not when it started. Start dates are kept per season ID in raidInfo["seasons"]
-- ({[seasonID] = "YYYYMMDD"}), so they are sent along with the roster.
-----------------------------------------

-- Known season start dates (first reset day). Used only when a season is seen for the first time:
-- the newest known date that is not in the future and is after every recorded season start.
-- Otherwise the first day the addon sees the new season is used. Admins can edit dates in Config > Seasons.
local KNOWN_STARTS = {
	EU = {
		"20260318", -- Midnight Season 1
		"20260819", -- Midnight Season 2
	},
	US = {
		"20260317", -- Midnight Season 1
		"20260818", -- Midnight Season 2
	},
}

-- KR, TW and CN reset on Thursday (Core.lua, same mapping as gra.RAID_LOCKOUTS_RESET), so the US Tuesday
-- dates would start their season two days early, inside the previous lockout week. Their real season start
-- dates are not verified: use the first reset day of the region on or after the US date. Admins can still
-- correct the date in Config > Seasons.
local function ShiftToResetDay(d, resetWday)
	local t = date("*t", time({year = tonumber(d:sub(1, 4)), month = tonumber(d:sub(5, 6)), day = tonumber(d:sub(7, 8)), hour = 12}))
	return GRA:NextDate(d, (resetWday - t.wday) % 7)
end

local knownStartsCache
local function KnownStarts()
	if knownStartsCache then return knownStartsCache end
	local region = GRA:GetRegionInfo()
	if KNOWN_STARTS[region.key] then
		knownStartsCache = KNOWN_STARTS[region.key]
	else -- KR, TW, CN
		knownStartsCache = {}
		for i, d in ipairs(KNOWN_STARTS.US) do
			knownStartsCache[i] = ShiftToResetDay(d, region.reset)
		end
	end
	return knownStartsCache
end

function GRA:GetSeasons()
	local raidInfo = _G[GRA_R_Config] and _G[GRA_R_Config]["raidInfo"]
	if not raidInfo then return {} end
	if type(raidInfo["seasons"]) ~= "table" then raidInfo["seasons"] = {} end
	return raidInfo["seasons"]
end

-- current season ID from the game, or nil while unknown
function GRA:GetCurrentSeasonID()
	return gra.currentSeason
end

-- start date of a season ("YYYYMMDD"), current season by default
function GRA:GetSeasonStart(seasonID)
	seasonID = seasonID or gra.currentSeason
	if not seasonID then return end
	return GRA:GetSeasons()[seasonID]
end

function GRA:IsValidDate(d)
	if type(d) ~= "string" or not d:match("^%d%d%d%d%d%d%d%d$") then return false end
	local y, m, day = tonumber(d:sub(1, 4)), tonumber(d:sub(5, 6)), tonumber(d:sub(7, 8))
	if y < 2004 or m < 1 or m > 12 or day < 1 or day > 31 then return false end
	-- round trip catches 31.02. and such
	return date("%Y%m%d", time({year=y, month=m, day=day, hour=12})) == d
end

-- "20260819" -> "19.08.2026" (US clients: "08/19/2026")
function GRA:FormatSeasonDate(d)
	if not d then return "?" end
	if gra.usDates then
		return d:sub(5, 6) .. "/" .. d:sub(7, 8) .. "/" .. d:sub(1, 4)
	end
	return d:sub(7, 8) .. "." .. d:sub(5, 6) .. "." .. d:sub(1, 4)
end

-- "19.08.2026" (also 19-08-2026, 2026-08-19) -> "20260819" or nil.
-- Slashes follow the client: 08/19/2026 on US clients, 19/08/2026 everywhere else.
function GRA:ParseSeasonDate(text)
	text = strtrim(text or "")
	local d, m, y
	local a, b, c = text:match("^(%d%d?)/(%d%d?)/(%d%d%d%d)$")
	if a then
		if gra.usDates then m, d, y = a, b, c else d, m, y = a, b, c end
	else
		d, m, y = text:match("^(%d%d?)[%.%-](%d%d?)[%.%-](%d%d%d%d)$")
	end
	if not d then
		y, m, d = text:match("^(%d%d%d%d)[%./%-]?(%d%d?)[%./%-]?(%d%d?)$")
	end
	if not d then return end
	local s = string.format("%04d%02d%02d", tonumber(y), tonumber(m), tonumber(d))
	if GRA:IsValidDate(s) then return s end
end

function GRA:SetSeasonStart(seasonID, d)
	if not seasonID or not GRA:IsValidDate(d) then return false end
	GRA:GetSeasons()[seasonID] = d
	GRA:FireEvent("GRA_SEASON", seasonID)
	return true
end

-- pick a start date for a season that is seen for the first time
function GRA:GuessSeasonStart(seasons, today)
	today = today or GRA:Date()
	local latestRecorded = ""
	for _, d in pairs(seasons) do
		if d > latestRecorded then latestRecorded = d end
	end
	local best
	for _, d in ipairs(KnownStarts()) do
		if d <= today and d > latestRecorded and (not best or d > best) then
			best = d
		end
	end
	return best or today
end

local function RecordSeason(seasonID)
	if type(seasonID) ~= "number" or GRA:IsSecret(seasonID) or seasonID <= 0 then return end
	local changed = gra.currentSeason ~= seasonID
	gra.currentSeason = seasonID
	local seasons = GRA:GetSeasons()
	if not seasons[seasonID] then
		seasons[seasonID] = GRA:GuessSeasonStart(seasons)
		GRA:Debug("|cff87CEEBSeason:|r new season " .. seasonID .. " from " .. seasons[seasonID])
		changed = true
	end
	if changed then GRA:FireEvent("GRA_SEASON", seasonID) end
end

local function ReadSeason()
	if not (C_MythicPlus and C_MythicPlus.GetCurrentSeason) then return end
	local ok, id = pcall(C_MythicPlus.GetCurrentSeason)
	if ok then RecordSeason(id) end
	return gra.currentSeason ~= nil
end

local seasonFrame = CreateFrame("Frame")
seasonFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
pcall(seasonFrame.RegisterEvent, seasonFrame, "CHALLENGE_MODE_MAPS_UPDATE")
pcall(seasonFrame.RegisterEvent, seasonFrame, "MYTHIC_PLUS_CURRENT_AFFIX_UPDATE")
local ticker
seasonFrame:SetScript("OnEvent", function(self, event)
	if ReadSeason() then return end
	if event == "PLAYER_ENTERING_WORLD" and not ticker then
		-- the season ID is -1/0 until the Mythic+ data has arrived
		if C_MythicPlus and C_MythicPlus.RequestMapInfo then pcall(C_MythicPlus.RequestMapInfo) end
		ticker = C_Timer.NewTicker(3, function(t)
			if ReadSeason() then t:Cancel() end
		end, 20)
	end
end)

-- a received roster replaces raidInfo: keep the current season in it
GRA:RegisterEvent("GRA_R_DONE", "Seasons_RosterReceived", function()
	if gra.currentSeason then RecordSeason(gra.currentSeason) end
end)

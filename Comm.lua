local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L

local LibDeflate = LibStub:GetLibrary("LibDeflate")
local Serializer = LibStub:GetLibrary("AceSerializer-3.0")
local Comm = LibStub:GetLibrary("AceComm-3.0")

-----------------------------------------
-- Sharing data with raid/party members (retail fix-up, REVIEW.md H7, M4, M21 and the comm low items)
--
-- The sender picks the parts to send:
--   roster    members with class, role, alts and any other member fields (no rates)
--   settings  raid days, raid hours, late grace, seasons
--   rates     attendance rates only (att30/att60/att90/attLifetime/attSeason)
--   logs      the raid logs of the dates selected in the Raid Logs list
-- The receiver gets a popup once the data is in. It lists each part with what it would change,
-- with a checkbox per part, and only the accepted parts are written:
--   roster    replaces the roster (this client's rates of the members that stay are kept)
--   settings  replaces days, hours and grace; seasons are merged by season ID (sender's dates win)
--   rates     updates members already in the roster, skips unknown names
--   logs      adds new dates and replaces the same dates; other local logs stay. Never touches the roster.
--
-- Protocol (every message starts "<version>|<id>|", so any version can read the version):
--   GRA_SH_HEAD  ALERT  header: {parts = {roster = n, settings = true, rates = n, logs = {dates}}, size = bytes}
--   GRA_SH_DATA  BULK   data:   {roster = {}, settings = {}, rates = {}, logs = {}}
--   GRA_SH_PROG  ALERT  "<version>|<id>|<done>|<total>", about 20 per transfer (was one per chunk)
-- Payloads are AceSerializer + LibDeflate (protocol 2; protocol 1 used LibCompress Huffman and is
-- not readable any more: members on 1.0.1 or older must update).
--
-- Chat lockdown: ChatThrottleLib (v32) re-queues only throttled messages and drops everything
-- else, including messages refused during an encounter. So a share is queued while
-- C_ChatInfo.InChatMessagingLockdown() is true, and sent when ADDON_RESTRICTION_STATE_CHANGED
-- reports the chat/encounter restriction inactive. A chunk that still fails (didSend == false)
-- marks the transfer as failed; when the lockdown caused it, it is sent once more afterwards.
-----------------------------------------
local PROTOCOL = 2
local PREFIX_HEAD, PREFIX_DATA, PREFIX_PROG = "GRA_SH_HEAD", "GRA_SH_DATA", "GRA_SH_PROG"
local TIMEOUT = 90 -- seconds without progress before a transfer counts as failed
local PROGRESS_MESSAGES = 20 -- progress messages per transfer
local CHUNK = 254 -- AceComm multipart chunk size

local RATE_FIELDS = {"att30", "att60", "att90", "attLifetime", "attSeason"}
local PART_ORDER = {"roster", "settings", "rates", "logs"}

-- from WeakAuras
local function TableToString(inTable)
	local serialized = Serializer:Serialize(inTable)
	local compressed = LibDeflate:CompressDeflate(serialized)
	return LibDeflate:EncodeForWoWAddonChannel(compressed)
end

local function StringToTable(inString)
	local decoded = LibDeflate:DecodeForWoWAddonChannel(inString)
	if not decoded then
		GRA:Debug("Error decoding share data")
		return nil
	end
	local decompressed, errorMsg = LibDeflate:DecompressDeflate(decoded)
	if not(decompressed) then
		GRA:Debug("Error decompressing: " .. tostring(errorMsg))
		return nil
	end
	local success, deserialized = Serializer:Deserialize(decompressed)
	if not(success) then
		GRA:Debug("Error deserializing: " .. tostring(deserialized))
		return nil
	end
	return deserialized
end

local eventFrame = CreateFrame("Frame")
eventFrame:SetScript("OnEvent", function(self, event, ...)
	self[event](self, ...)
end)

local function GetSendChannel()
	if IsInRaid() then
		return "RAID"
	elseif IsInGroup(LE_PARTY_CATEGORY_HOME) then
		return "PARTY"
	end
end

local function InChatLockdown()
	if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
		return C_ChatInfo.InChatMessagingLockdown() and true or false
	end
	return false
end

local function ColoredSender(sender)
	local class = select(2, UnitClass(sender))
	if GRA:IsSecret(class) then class = nil end
	return GRA:GetClassColoredName(sender, class)
end

-- "20261218" -> "18.12."
local function ShortDate(d)
	return d:sub(7, 8) .. "." .. d:sub(5, 6) .. "."
end

local function DateList(list, max)
	max = max or 4
	local t = {}
	for i = 1, math.min(#list, max) do
		t[i] = ShortDate(list[i])
	end
	local s = table.concat(t, ", ")
	if #list > max then s = s .. " " .. L["and %d more"]:format(#list - max) end
	return s
end

local function NameList(list, max)
	max = max or 3
	table.sort(list)
	local t = {}
	for i = 1, math.min(#list, max) do
		t[i] = GRA:GetShortName(list[i])
	end
	local s = table.concat(t, ", ")
	if #list > max then s = s .. " " .. L["and %d more"]:format(#list - max) end
	return s
end

local function SortedKeys(t)
	local keys = {}
	for k in pairs(t) do keys[#keys + 1] = k end
	table.sort(keys)
	return keys
end

local function DeepEqual(a, b)
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for k, v in pairs(a) do
		if not DeepEqual(v, b[k]) then return false end
	end
	for k in pairs(b) do
		if a[k] == nil then return false end
	end
	return true
end

local function IsRateField(f)
	for _, r in ipairs(RATE_FIELDS) do
		if r == f then return true end
	end
	return false
end

-- copy of a member entry without the rate fields
local function MemberWithoutRates(entry)
	local t = {}
	for k, v in pairs(entry) do
		if not IsRateField(k) then
			t[k] = type(v) == "table" and GRA:Copy(v) or v
		end
	end
	return t
end

-----------------------------------------
-- validation of received data (REVIEW.md M4)
-- Each validator returns the cleaned value, or nil and a reason.
-----------------------------------------
local function IsDateKey(d)
	return type(d) == "string" and d:match("^%d%d%d%d%d%d%d%d$") ~= nil
end

local function IsClock(s)
	if type(s) ~= "string" then return false end
	local h, m = s:match("^(%d%d?):(%d%d)$")
	h, m = tonumber(h), tonumber(m)
	return h ~= nil and h <= 23 and m <= 59
end

local function IsScalar(v)
	local t = type(v)
	return t == "string" or t == "number" or t == "boolean"
end

local function IsNumberList(v, maxLen)
	if type(v) ~= "table" then return false end
	local n = 0
	for k, x in pairs(v) do
		if type(k) ~= "number" or type(x) ~= "number" then return false end
		n = n + 1
	end
	return n <= maxLen
end

-- a member field: a plain value, or a table of plain values (e.g. a "left" marker)
local function IsMemberField(v)
	if IsScalar(v) then return true end
	if type(v) ~= "table" then return false end
	for k, x in pairs(v) do
		if not IsScalar(k) or not IsScalar(x) then return false end
	end
	return true
end

local function ValidateRoster(roster)
	if type(roster) ~= "table" then return nil, L["not a table"] end
	local clean = {}
	for name, entry in pairs(roster) do
		if type(name) ~= "string" or name == "" or type(entry) ~= "table" then
			return nil, L["bad member entry"]
		end
		if type(entry["class"]) ~= "string" then
			return nil, L["no class for %s"]:format(name)
		end
		if entry["role"] ~= nil and type(entry["role"]) ~= "string" then
			return nil, L["bad role for %s"]:format(name)
		end
		if entry["altOf"] ~= nil and type(entry["altOf"]) ~= "string" then
			return nil, L["bad main for %s"]:format(name)
		end
		for k, v in pairs(entry) do
			if type(k) ~= "string" or not IsMemberField(v) then
				return nil, L["bad field for %s"]:format(name)
			end
		end
		clean[name] = MemberWithoutRates(entry)
	end
	-- an alt must point at a member that is sent along
	for _, entry in pairs(clean) do
		if entry["altOf"] and not clean[entry["altOf"]] then
			entry["altOf"] = nil
		end
	end
	return clean
end

local function ValidateSettings(s)
	if type(s) ~= "table" then return nil, L["not a table"] end
	local clean = {}
	if type(s["days"]) ~= "table" then return nil, L["no raid days"] end
	clean["days"] = {}
	for _, d in pairs(s["days"]) do
		if type(d) ~= "number" or d < 1 or d > 7 or d ~= math.floor(d) then return nil, L["bad raid day"] end
		table.insert(clean["days"], d)
	end
	if #clean["days"] == 0 then return nil, L["no raid days"] end
	if not IsClock(s["startTime"]) or not IsClock(s["endTime"]) then return nil, L["bad raid hours"] end
	clean["startTime"], clean["endTime"] = s["startTime"], s["endTime"]
	if s["lateGrace"] ~= nil then
		local g = s["lateGrace"]
		if type(g) ~= "number" or g < 0 or g > (GRA.MAX_LATE_GRACE or 60) then return nil, L["bad late grace"] end
		clean["lateGrace"] = g
	end
	clean["seasons"] = {}
	if s["seasons"] ~= nil then
		if type(s["seasons"]) ~= "table" then return nil, L["bad seasons"] end
		for id, d in pairs(s["seasons"]) do
			if type(id) ~= "number" or not GRA:IsValidDate(d) then return nil, L["bad seasons"] end
			clean["seasons"][id] = d
		end
	end
	return clean
end

local function ValidateRates(rates)
	if type(rates) ~= "table" then return nil, L["not a table"] end
	local clean = {}
	for name, r in pairs(rates) do
		if type(name) ~= "string" or type(r) ~= "table" then return nil, L["bad member entry"] end
		local t = {}
		for _, f in ipairs(RATE_FIELDS) do
			if r[f] ~= nil then
				if not IsNumberList(r[f], 8) then return nil, L["bad rates for %s"]:format(name) end
				t[f] = r[f]
			end
		end
		clean[name] = t
	end
	return clean
end

local STATUSES = {PRESENT = true, PARTIAL = true, ONLEAVE = true, ABSENT = true}

local function ValidateLog(d, log)
	if not IsDateKey(d) then return false, L["bad date"] end
	if type(log) ~= "table" or type(log["attendances"]) ~= "table" then return false, L["bad log %s"]:format(d) end
	for name, a in pairs(log["attendances"]) do
		if type(name) ~= "string" or type(a) ~= "table" or not STATUSES[a[1]]
			or (a[2] ~= nil and type(a[2]) ~= "string")
			or (a[3] ~= nil and type(a[3]) ~= "number")
			or (a[4] ~= nil and type(a[4]) ~= "number")
			or (a[5] ~= nil and type(a[5]) ~= "boolean") then
			return false, L["bad attendance in log %s"]:format(d)
		end
	end
	if (log["startTime"] ~= nil and type(log["startTime"]) ~= "number")
		or (log["endTime"] ~= nil and type(log["endTime"]) ~= "number")
		or (log["note"] ~= nil and type(log["note"]) ~= "string")
		or (log["details"] ~= nil and type(log["details"]) ~= "table") then
		return false, L["bad log %s"]:format(d)
	end
	if log["bosses"] ~= nil then
		if type(log["bosses"]) ~= "table" then return false, L["bad log %s"]:format(d) end
		for _, b in pairs(log["bosses"]) do
			if type(b) ~= "table" then return false, L["bad log %s"]:format(d) end
		end
	end
	return true
end

local function ValidateLogs(logs)
	if type(logs) ~= "table" then return nil, L["not a table"] end
	for d, log in pairs(logs) do
		local ok, err = ValidateLog(d, log)
		if not ok then return nil, err end
		if log["details"] == nil then log["details"] = {} end
		if log["bosses"] == nil then log["bosses"] = {} end
	end
	return logs
end

local VALIDATORS = {roster = ValidateRoster, settings = ValidateSettings, rates = ValidateRates, logs = ValidateLogs}

local function ValidateHeader(h)
	if type(h) ~= "table" or type(h.parts) ~= "table" or type(h.size) ~= "number" then return false end
	local p = h.parts
	if p.roster ~= nil and type(p.roster) ~= "number" then return false end
	if p.rates ~= nil and type(p.rates) ~= "number" then return false end
	if p.settings ~= nil and type(p.settings) ~= "boolean" then return false end
	if p.logs ~= nil then
		if type(p.logs) ~= "table" then return false end
		for _, d in pairs(p.logs) do
			if not IsDateKey(d) then return false end
		end
	end
	return true
end

-----------------------------------------
-- build
-----------------------------------------
local function BuildParts(parts, dates)
	local data, header = {}, {}
	local roster = _G[GRA_R_Roster]

	if parts.roster then
		data.roster = {}
		for name, entry in pairs(roster) do
			data.roster[name] = MemberWithoutRates(entry)
		end
		header.roster = GRA:Getn(data.roster)
	end

	if parts.settings then
		local raidInfo = _G[GRA_R_Config]["raidInfo"]
		data.settings = {
			days = GRA:Copy(raidInfo["days"] or {}),
			startTime = raidInfo["startTime"],
			endTime = raidInfo["endTime"],
			lateGrace = raidInfo["lateGrace"],
			seasons = GRA:Copy(GRA:GetSeasons()),
		}
		header.settings = true
	end

	if parts.rates then
		data.rates = {}
		local n = 0
		for name, entry in pairs(roster) do
			local r = {}
			for _, f in ipairs(RATE_FIELDS) do
				if type(entry[f]) == "table" then r[f] = GRA:Copy(entry[f]) end
			end
			if next(r) then
				data.rates[name] = r
				n = n + 1
			end
		end
		header.rates = n
	end

	if parts.logs and dates then
		data.logs = {}
		local list = {}
		for _, d in pairs(dates) do
			if _G[GRA_R_RaidLogs][d] then
				data.logs[d] = _G[GRA_R_RaidLogs][d]
				list[#list + 1] = d
			end
		end
		table.sort(list)
		if #list > 0 then
			header.logs = list
		else
			data.logs = nil
		end
	end

	return data, header
end

local function HasParts(header)
	return (header.roster or header.settings or header.rates or header.logs) and true or false
end

-- "roster, raid settings, 4 raid logs"
local function PartsText(p)
	local t = {}
	if p.roster then t[#t + 1] = L["roster"] end
	if p.settings then t[#t + 1] = L["raid settings"] end
	if p.rates then t[#t + 1] = L["attendance rates"] end
	if p.logs and #p.logs > 0 then t[#t + 1] = L["%d raid logs"]:format(#p.logs) end
	return table.concat(t, ", ")
end

function GRA:EstimateShareSize(parts, dates)
	local data, header = BuildParts(parts, dates)
	if not HasParts(header) then return 0 end
	return #TableToString(data)
end

-----------------------------------------
-- send
-----------------------------------------
local pending = {} -- shares waiting: chat lockdown, or another transfer still running
local lockdownTicker
local StartSend

local function FlushPending()
	if InChatLockdown() then return end
	if lockdownTicker then lockdownTicker:Cancel() lockdownTicker = nil end
	local share = table.remove(pending, 1)
	if share then
		StartSend(share)
	elseif not gra.activeShare then
		gra.sending = false
	end
end

local function QueueForLockdown(share, again)
	table.insert(pending, share)
	gra.sending = true
	if again then
		GRA:Print(gra.colors.firebrick.s .. L["Chat is locked down (boss encounter): sending stopped. It starts again after the encounter."])
	else
		GRA:Print(L["Chat is locked down (boss encounter): the data will be sent after the encounter."])
	end
	-- ADDON_RESTRICTION_STATE_CHANGED normally flushes the queue; this is the safety net
	if not lockdownTicker then
		lockdownTicker = C_Timer.NewTicker(5, FlushPending)
	end
end

-- run: one attempt of a share. Callbacks of an older attempt (ChatThrottleLib still works off its
-- chunks after a failure) check run.finished and are ignored.
local function RunFinished(share, run, failedReason)
	if run.finished then return end
	run.finished = true
	if gra.activeShare == share then gra.activeShare = nil end
	if failedReason then
		if run.popup then run.popup:SetFailed(failedReason) end
		GRA:Print(gra.colors.firebrick.s .. L["Sending failed: %s"]:format(failedReason))
	else
		GRA:Print(L["Data sent: %s."]:format(PartsText(share.header.parts)))
	end
	FlushPending()
end

StartSend = function(share)
	local channel = GetSendChannel()
	if not channel then
		GRA:Print(gra.colors.firebrick.s .. L["Not sent: you are no longer in a group."])
		FlushPending()
		return
	end
	if InChatLockdown() then
		QueueForLockdown(share)
		return
	end

	gra.sending = true
	gra.activeShare = share
	local run = {}
	local wire = PROTOCOL .. "|" .. share.id .. "|"
	local total = #share.wire
	local progressStep = math.max(1, math.ceil(math.ceil(total / CHUNK) / PROGRESS_MESSAGES))
	local chunks = 0

	run.popup = GRA:CreateDataTransferPopup(gra.colors.chartreuse.s .. L["Sending: %s"]:format(PartsText(share.header.parts)) .. "|r", total)
	run.popup:SetTimeout(TIMEOUT, function()
		RunFinished(share, run, L["no progress for %d seconds."]:format(TIMEOUT))
	end)

	local function OnFailedSend()
		if run.finished then return end
		if InChatLockdown() and not share.retried then
			-- the encounter started mid-transfer: send it again once it is over
			share.retried = true
			run.finished = true
			if gra.activeShare == share then gra.activeShare = nil end
			run.popup:SetFailed(L["Chat locked down: sent again after the encounter."])
			QueueForLockdown(share, true)
		else
			RunFinished(share, run, L["a message could not be sent (chat lockdown or disconnect)."])
		end
	end

	-- AceComm passes ChatThrottleLib's didSend on as the 4th callback argument
	Comm:SendCommMessage(PREFIX_HEAD, wire .. share.head, channel, nil, "ALERT", function(_, _, _, didSend)
		if didSend == false then OnFailedSend() end
	end)

	Comm:SendCommMessage(PREFIX_DATA, share.wire, channel, nil, "BULK", function(_, done, totalLen, didSend)
		if run.finished then return end
		if didSend == false then
			OnFailedSend()
			return
		end
		chunks = chunks + 1
		run.popup:SetValue(done)
		if chunks % progressStep == 0 or done >= totalLen then
			Comm:SendCommMessage(PREFIX_PROG, wire .. done .. "|" .. totalLen, channel, nil, "ALERT")
		end
		if done >= totalLen then RunFinished(share, run) end
	end)
end

-- parts: {roster = true, settings = true, rates = true, logs = true}; dates: list of "YYYYMMDD" (for logs)
function GRA:ShareData(parts, dates)
	local data, header = BuildParts(parts, dates)
	if not HasParts(header) then return end
	local share = {
		id = tostring(time()) .. tostring(math.random(100, 999)),
		header = {parts = header},
	}
	share.wire = PROTOCOL .. "|" .. share.id .. "|" .. TableToString(data)
	share.header.size = #share.wire
	share.head = TableToString(share.header)

	if gra.activeShare or #pending > 0 then
		-- another transfer is running or waiting: this one follows it
		table.insert(pending, share)
		gra.sending = true
		return
	end
	if InChatLockdown() then
		QueueForLockdown(share)
		return
	end
	StartSend(share)
end

-----------------------------------------
-- lockdown events (verified on 12.1.7 with api.py: C_ChatInfo.InChatMessagingLockdown,
-- ADDON_RESTRICTION_STATE_CHANGED(type, state), Enum.AddOnRestrictionType.Encounter = 1 / Chat = 5,
-- Enum.AddOnRestrictionState.Inactive = 0)
-----------------------------------------
local RESTRICTION = Enum and Enum.AddOnRestrictionType or {Encounter = 1, Chat = 5}
local RESTRICTION_STATE = Enum and Enum.AddOnRestrictionState or {Inactive = 0}

if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid("ADDON_RESTRICTION_STATE_CHANGED") then
	eventFrame:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
end
function eventFrame:ADDON_RESTRICTION_STATE_CHANGED(restrictionType, state)
	if state ~= RESTRICTION_STATE.Inactive then return end
	if restrictionType ~= RESTRICTION.Chat and restrictionType ~= RESTRICTION.Encounter then return end
	if #pending == 0 or gra.activeShare then return end
	C_Timer.After(1, FlushPending)
end

-----------------------------------------
-- sender: picker
-----------------------------------------
local picker

local function FormatSize(bytes)
	local seconds = math.max(1, math.ceil(bytes / 650)) -- ChatThrottleLib: about 800 bytes/s minus overhead
	if bytes < 1024 then
		return L["%d bytes, about %d s"]:format(bytes, seconds)
	end
	return L["%.1f KB, about %d s"]:format(bytes / 1024, seconds)
end

local function CreatePicker()
	local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	GRA:StylizeFrame(f, {.05, .05, .05, .95}, {0, .7, 1, .7})
	f:SetSize(260, 200)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:Hide()
	-- drag it anywhere
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self.moved = true -- keep the spot until the next reload
	end)

	local blizzard = GRA:IsBlizzardStyle()
	f.title = f:CreateFontString(nil, "OVERLAY", "GRA_FONT_NORMAL")
	if blizzard then
		f.title:SetPoint("TOP", 0, -4) -- in the frame's title bar
	else
		f.title:SetPoint("TOPLEFT", 8, -6)
	end
	f.title:SetText(L["Send to raid/party members"])

	f.rows = {}
	local last
	for _, key in ipairs(PART_ORDER) do
		local cb = GRA:CreateCheckButton(f, "", nil, function() f:UpdateSize() end, "GRA_FONT_SMALL")
		if last then
			cb:SetPoint("TOPLEFT", last, "BOTTOMLEFT", -18, -6)
		else
			cb:SetPoint("TOPLEFT", 8, -28)
		end
		local detail = f:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
		detail:SetJustifyH("LEFT")
		detail:SetWordWrap(true)
		detail:SetTextColor(.7, .7, .7)
		detail:SetPoint("TOPLEFT", cb, "BOTTOMLEFT", 18, -2)
		detail:SetPoint("RIGHT", f, -8, 0)
		f.rows[key] = {cb = cb, detail = detail}
		last = detail
	end

	-- raid log chooser under the "Raid logs" row: every log, newest first, ticked ones are sent
	local LOG_ROW_H, LOG_ROWS = 18, 5
	local logBox = CreateFrame("Frame", nil, f, "BackdropTemplate")
	GRA:StylizeFrame(logBox, {0, 0, 0, .3})
	logBox:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -4)
	logBox:SetPoint("RIGHT", f, -16, 0)
	logBox:SetHeight(LOG_ROWS * LOG_ROW_H + 4)
	GRA:CreateScrollFrame(logBox, -2, 2)
	logBox.scrollFrame:SetScrollStep(LOG_ROW_H)
	f.logBox = logBox
	local logChecks, logDatesAll, logChosen = {}, {}, {}

	local function UpdateLogDetail()
		wipe(f.dates)
		for _, d in ipairs(logDatesAll) do
			if logChosen[d] then f.dates[#f.dates + 1] = d end
		end
		table.sort(f.dates)
		local detail = f.rows.logs.detail
		if #f.dates > 0 then
			detail:SetText(L["%d selected: %s"]:format(#f.dates, DateList(f.dates)))
		else
			detail:SetText(L["No raid log ticked."])
		end
		f:UpdateSize()
	end

	-- all: log dates newest first; chosen: set of ticked dates
	function f:SetLogDates(all, chosen)
		logDatesAll, logChosen = all, chosen
		local content = logBox.scrollFrame.content
		for i, d in ipairs(all) do
			local cb = logChecks[i]
			if not cb then
				cb = GRA:CreateCheckButton(content, "", nil, function(checked, self)
					logChosen[self.date] = checked or nil
					UpdateLogDetail()
				end, "GRA_FONT_SMALL")
				cb:SetPoint("TOPLEFT", 4, -2 - (i - 1) * LOG_ROW_H)
				logChecks[i] = cb
			end
			cb.date = d
			cb.label:SetText(GRA:FormatDate(d))
			cb:SetHitRectInsets(0, -cb.label:GetStringWidth(), 0, 0)
			cb:SetChecked(chosen[d] and true or false)
			cb:Show()
		end
		for i = #all + 1, #logChecks do logChecks[i]:Hide() end
		logBox.scrollFrame:SetContentHeight(#all * LOG_ROW_H + 4)
		logBox.scrollFrame:ResetScroll()
		UpdateLogDetail()
	end

	-- the list is only active while "Raid logs" is ticked
	function f:UpdateLogBox()
		local on = f.rows.logs.cb:IsEnabled() and f.rows.logs.cb:GetChecked()
		logBox:SetAlpha(on and 1 or .4)
		for _, cb in ipairs(logChecks) do cb:SetEnabled(on and true or false) end
	end
	f.rows.logs.cb.onClick = function()
		f:UpdateLogBox()
		f:UpdateSize()
	end

	f.sizeText = f:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	f.sizeText:SetJustifyH("LEFT")
	f.sizeText:SetPoint("TOPLEFT", logBox, "BOTTOMLEFT", -18, -10)
	f.sizeText:SetPoint("RIGHT", f, -8, 0)

	f.warning = f:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	f.warning:SetJustifyH("LEFT")
	f.warning:SetWordWrap(true)
	f.warning:SetPoint("TOPLEFT", f.sizeText, "BOTTOMLEFT", 0, -4)
	f.warning:SetPoint("RIGHT", f, -8, 0)

	f.cancelBtn = GRA:CreateButton(f, L["Cancel"], "red", {70, 22}, "GRA_FONT_SMALL")
	f.cancelBtn:SetPoint("BOTTOMRIGHT", blizzard and -4 or 0, blizzard and 4 or 0)
	f.cancelBtn:SetScript("OnClick", function() f:Hide() end)

	f.sendBtn = GRA:CreateButton(f, L["Send"], "green", {70, 22}, "GRA_FONT_SMALL")
	f.sendBtn:SetPoint("RIGHT", f.cancelBtn, "LEFT", 1, 0)
	f.sendBtn:SetScript("OnClick", function()
		local parts = f:GetParts()
		f:Hide()
		GRA:ShareData(parts, f.dates)
	end)

	function f:GetParts()
		local parts = {}
		for key, row in pairs(f.rows) do
			parts[key] = (row.cb:IsEnabled() and row.cb:GetChecked()) and true or nil
		end
		if not (f.dates and #f.dates > 0) then parts.logs = nil end
		return parts
	end

	function f:UpdateSize()
		local parts = f:GetParts()
		local any = parts.roster or parts.settings or parts.rates or parts.logs
		if any then
			f.sizeText:SetText(L["Size: %s"]:format(FormatSize(GRA:EstimateShareSize(parts, f.dates))))
		else
			f.sizeText:SetText(gra.colors.grey.s .. L["Nothing selected."] .. "|r")
		end
		f.sendBtn:SetEnabled((any and GetSendChannel() and not gra.sending) and true or false)
	end

	-- the text wraps only once the frame is laid out
	function f:UpdateHeight()
		local top, bottom = f:GetTop(), f.warning:GetBottom()
		if top and bottom then
			f:SetHeight(math.max(120, GRA:Round(top - bottom + 32)))
		end
	end

	GRA:RegisterStyled("window", f) -- Blizzard style: the game's frame border, like the other windows
	return f
end

-- parent: frame the picker shows on; dates: selected log dates (or nil); defaults: {roster = true, ...}
function GRA:ShowSharePicker(parent, dates, defaults)
	picker = picker or CreatePicker()
	picker:SetParent(parent)
	picker:SetFrameStrata("DIALOG")
	if not picker.moved then
		picker:ClearAllPoints()
		picker:SetPoint("CENTER", parent)
	end
	picker.dates = {}
	defaults = defaults or {}

	local memberCount, rateCount = 0, 0
	for _, entry in pairs(_G[GRA_R_Roster]) do
		memberCount = memberCount + 1
		for _, f in ipairs(RATE_FIELDS) do
			if type(entry[f]) == "table" then rateCount = rateCount + 1 break end
		end
	end
	local raidInfo = _G[GRA_R_Config]["raidInfo"]
	-- every raid log, newest first; ticked: the dates selected in Raid Logs, or else the newest 4
	local logDates, chosen = {}, {}
	for d in pairs(_G[GRA_R_RaidLogs]) do
		if type(d) == "string" and #d == 8 then logDates[#logDates + 1] = d end
	end
	table.sort(logDates, function(a, b) return a > b end)
	for _, d in pairs(dates or {}) do
		if _G[GRA_R_RaidLogs][d] then chosen[d] = true end
	end
	if not next(chosen) then
		for i = 1, math.min(4, #logDates) do chosen[logDates[i]] = true end
	end

	local texts = {
		roster = {L["Roster"], L["%d members with class, role and alts. Replaces the receiver's roster."]:format(memberCount)},
		settings = {L["Raid settings"], L["Raid days, raid hours %s-%s, late grace, seasons."]:format(raidInfo["startTime"] or "?", raidInfo["endTime"] or "?")},
		rates = {L["Attendance rates only"], L["Rates of %d members, for members the receiver already has."]:format(rateCount)},
		logs = {L["Raid logs"], L["No raid log yet."]},
	}
	local enabled = {roster = memberCount > 0, settings = true, rates = rateCount > 0, logs = #logDates > 0}
	for _, key in ipairs(PART_ORDER) do
		local row = picker.rows[key]
		row.cb.label:SetText(texts[key][1])
		row.cb:SetHitRectInsets(0, -row.cb.label:GetStringWidth(), 0, 0)
		row.detail:SetText(texts[key][2])
		row.cb:SetEnabled(enabled[key])
		row.cb:SetChecked((enabled[key] and defaults[key]) and true or false)
		local c = enabled[key] and 1 or .5
		row.cb.label:SetTextColor(c, c, c)
	end

	if not GRA:IsTrustedSender(UnitName("player")) then
		picker.warning:SetText(gra.colors.firebrick.s .. L["You are not listed in the #GRA: line of the guild info: receivers will ignore the data."] .. "|r")
	else
		picker.warning:SetText(L["Receivers pick which parts to take over."])
	end

	picker:SetLogDates(logDates, chosen) -- sets the Raid logs text and picker.dates
	picker:UpdateLogBox()
	picker:UpdateSize()
	picker:Show()
	picker:SetScript("OnUpdate", picker.UpdateHeight)
	C_Timer.After(.2, function()
		picker:SetScript("OnUpdate", nil)
		picker:UpdateHeight()
	end)
end

-----------------------------------------
-- receive
-----------------------------------------
-- retail fix-up: data is only accepted from the admins named in the guild info "#GRA:" line
local function Untrusted(sender, what)
	if GRA:IsTrustedSender(sender) then return false end
	if what then
		GRA:Print(gra.colors.firebrick.s .. L["Ignored %s from %s: not listed in the #GRA: line of the guild info."]:format(what, sender))
	end
	return true
end

-- true for our own messages; a secret sender can't be compared or trusted, so it is skipped too
local function IsSelf(sender)
	if type(sender) ~= "string" or GRA:IsSecret(sender) then return true end
	local me = UnitName("player")
	if GRA:IsSecret(me) then return false end
	return sender == me or sender == GRA:GetFullName(me)
end

local warnedVersion = {} -- warn once per sender and version per session
local function WarnVersion(sender, version)
	local key = sender .. "|" .. tostring(version)
	if warnedVersion[key] then return end
	warnedVersion[key] = true
	if version > PROTOCOL then
		GRA:Print(gra.colors.firebrick.s .. L["%s sent GRA data in a newer share format (v%d, you have v%d). Update GuildRaidAttendance to receive it."]:format(sender, version, PROTOCOL))
	else
		GRA:Print(gra.colors.firebrick.s .. L["%s sent GRA data from an older version of GuildRaidAttendance. They need to update before you can receive it."]:format(sender))
	end
end

local incoming = {} -- [sender] = {id, header, popup}

local function ParseMessage(message)
	local version, id, payload = message:match("^(%d+)|([^|]+)|(.*)$")
	return tonumber(version), id, payload
end

-- what each part would change on this client: detail text, ticked by default
local function DescribeRoster(received)
	local roster = _G[GRA_R_Roster]
	local new, removed, changed = 0, {}, 0
	for name, entry in pairs(received) do
		if not roster[name] then
			new = new + 1
		elseif not DeepEqual(MemberWithoutRates(roster[name]), entry) then
			changed = changed + 1
		end
	end
	for name in pairs(roster) do
		if not received[name] then removed[#removed + 1] = name end
	end
	local count = GRA:Getn(received)
	if new == 0 and #removed == 0 and changed == 0 then
		return L["%d members, the same as yours."]:format(count), false
	end
	local s = L["Replaces yours (%d members): %d new, %d removed, %d changed."]:format(count, new, #removed, changed)
	if #removed > 0 then
		s = s .. "\n" .. gra.colors.firebrick.s .. L["Removed: %s"]:format(NameList(removed)) .. "|r"
	end
	return s, true
end

local function DescribeSettings(s)
	local raidInfo = _G[GRA_R_Config]["raidInfo"]
	local diffs = {}
	local days, myDays = GRA:Copy(s["days"]), GRA:Copy(raidInfo["days"] or {})
	table.sort(days)
	table.sort(myDays)
	if not DeepEqual(days, myDays) then diffs[#diffs + 1] = L["raid days"] end
	if s["startTime"] ~= raidInfo["startTime"] or s["endTime"] ~= raidInfo["endTime"] then
		diffs[#diffs + 1] = L["hours %s-%s (yours %s-%s)"]:format(s["startTime"], s["endTime"], raidInfo["startTime"] or "?", raidInfo["endTime"] or "?")
	end
	if (s["lateGrace"] or 0) ~= GRA:GetLateGrace() then
		diffs[#diffs + 1] = L["late grace %d min (yours %d)"]:format(s["lateGrace"] or 0, GRA:GetLateGrace())
	end
	local seasons = GRA:GetSeasons()
	local newSeasons, changedSeasons = 0, 0
	for id, d in pairs(s["seasons"]) do
		if not seasons[id] then
			newSeasons = newSeasons + 1
		elseif seasons[id] ~= d then
			changedSeasons = changedSeasons + 1
		end
	end
	if newSeasons + changedSeasons > 0 then
		diffs[#diffs + 1] = L["seasons: %d new, %d changed"]:format(newSeasons, changedSeasons)
	end
	if #diffs == 0 then return L["The same as yours."], false end
	return L["Changes: %s."]:format(table.concat(diffs, ", ")), true
end

local function DescribeRates(rates)
	local roster = _G[GRA_R_Roster]
	local known, unknown = 0, 0
	for name in pairs(rates) do
		if roster[name] then known = known + 1 else unknown = unknown + 1 end
	end
	local s = L["Updates the rates of %d members."]:format(known)
	if unknown > 0 then s = s .. " " .. L["%d not in your roster are skipped."]:format(unknown) end
	return s, known > 0
end

local function DescribeLogs(logs)
	local new, replace, same = 0, {}, 0
	for _, d in ipairs(SortedKeys(logs)) do
		local mine = _G[GRA_R_RaidLogs][d]
		if not mine then
			new = new + 1
		elseif DeepEqual(mine, logs[d]) then
			same = same + 1
		else
			replace[#replace + 1] = d
		end
	end
	local s = L["%d dates: %d new, %d replace your logs"]:format(new + #replace + same, new, #replace)
	if #replace > 0 then s = s .. " " .. L["for %s"]:format(DateList(replace)) end
	if same > 0 then s = s .. ", " .. L["%d the same"]:format(same) end
	s = s .. "."
	local checked = new + #replace > 0
	if gra.isTracking and gra.trackingDate and logs[gra.trackingDate] then
		s = s .. "\n" .. gra.colors.firebrick.s .. L["Includes %s, the raid you are tracking now."]:format(ShortDate(gra.trackingDate)) .. "|r"
		checked = false
	end
	return s, checked
end

local DESCRIBE = {roster = DescribeRoster, settings = DescribeSettings, rates = DescribeRates, logs = DescribeLogs}
local PART_NAMES = {
	roster = L["Roster"],
	settings = L["Raid settings"],
	rates = L["Attendance rates only"],
	logs = L["Raid logs"],
}

local function ApplyShare(sender, data, accepted)
	local done = {}
	local raidInfo = _G[GRA_R_Config]["raidInfo"]
	local roster = _G[GRA_R_Roster]

	if accepted.roster then
		-- replace in place; keep this client's rates of the members that stay
		local old = {}
		for name, entry in pairs(roster) do old[name] = entry end
		wipe(roster)
		for name, entry in pairs(data.roster) do
			if old[name] then
				for _, f in ipairs(RATE_FIELDS) do entry[f] = old[name][f] end
			end
			roster[name] = entry
		end
		done[#done + 1] = L["roster"]
	end

	if accepted.settings then
		local s = data.settings
		raidInfo["days"] = s["days"]
		raidInfo["startTime"] = s["startTime"]
		raidInfo["endTime"] = s["endTime"]
		raidInfo["lateGrace"] = s["lateGrace"]
		local seasons = GRA:GetSeasons()
		for id, d in pairs(s["seasons"]) do
			seasons[id] = d
		end
		raidInfo["system"] = "" -- no EPGP/DKP in this build
		done[#done + 1] = L["raid settings"]
	end

	if accepted.rates then
		local n = 0
		for name, r in pairs(data.rates) do
			if roster[name] then
				for _, f in ipairs(RATE_FIELDS) do roster[name][f] = r[f] end
				n = n + 1
			end
		end
		done[#done + 1] = L["rates of %d members"]:format(n)
	end

	local logDates
	if accepted.logs then
		logDates = SortedKeys(data.logs)
		for _, d in ipairs(logDates) do
			_G[GRA_R_RaidLogs][d] = data.logs[d]
		end
		done[#done + 1] = L["%d raid logs"]:format(#logDates)
	end

	if #done == 0 then return end
	GRA:Print(L["Took over from %s: %s."]:format(ColoredSender(sender), table.concat(done, ", ")))

	GRA:UpdateMainAlt()
	if accepted.roster or accepted.settings or accepted.rates then
		GRA:FireEvent("GRA_R_DONE")
	end
	if logDates then
		GRA:FireEvent("GRA_LOGS_DONE", #logDates, logDates)
	end
end

local function AskAccept(sender, data, invalid)
	local rows, keys = {}, {}
	for _, key in ipairs(PART_ORDER) do
		if data[key] ~= nil or invalid[key] then
			local detail, checked, disabled
			if invalid[key] then
				detail = gra.colors.firebrick.s .. L["Invalid data, skipped: %s"]:format(invalid[key]) .. "|r"
				disabled = true
			elseif key == "logs" and GRA_Variables["minimalMode"] then
				detail = L["Not used in minimal mode."]
				disabled = true
			else
				detail, checked = DESCRIBE[key](data[key])
			end
			rows[#rows + 1] = {text = PART_NAMES[key], detail = detail, checked = checked, disabled = disabled}
			keys[#keys + 1] = key
		end
	end
	if #rows == 0 then return end

	GRA:CreateStaticPopup(L["Receive Data"], L["%s sent GRA data. Tick the parts to take over:"]:format(ColoredSender(sender)),
	function(checked)
		local accepted = {}
		for i, key in ipairs(keys) do
			if checked[i] and data[key] ~= nil and not invalid[key] then accepted[key] = true end
		end
		ApplyShare(sender, data, accepted)
	end, function()
		GRA:Print(L["Declined data from %s."]:format(ColoredSender(sender)))
	end, {key = "share:" .. sender, width = 300, checkboxes = rows})
end

Comm:RegisterComm(PREFIX_HEAD, function(prefix, message, channel, sender)
	if IsSelf(sender) then return end
	if Untrusted(sender, L["shared data"]) then return end

	local version, id, payload = ParseMessage(message)
	if not version or not id then return end
	if version ~= PROTOCOL then
		WarnVersion(sender, version)
		return
	end
	local header = StringToTable(payload)
	if not ValidateHeader(header) then
		GRA:Print(gra.colors.firebrick.s .. L["Ignored data from %s: the header could not be read."]:format(sender))
		return
	end

	local old = incoming[sender]
	if old and old.popup and old.popup:IsShown() then old.popup:Hide() end

	local inc = {id = id, header = header}
	incoming[sender] = inc
	inc.popup = GRA:CreateDataTransferPopup(L["Receiving %s from %s"]:format(PartsText(header.parts), ColoredSender(sender)), header.size)
	inc.popup:SetTimeout(TIMEOUT, function()
		GRA:Print(gra.colors.firebrick.s .. L["Receiving data from %s stopped: no progress for %d seconds."]:format(sender, TIMEOUT))
	end)
end)

Comm:RegisterComm(PREFIX_PROG, function(prefix, message, channel, sender)
	if IsSelf(sender) then return end
	local inc = incoming[sender]
	if not inc or not inc.popup then return end
	local version, id, done = message:match("^(%d+)|([^|]+)|(%d+)|%d+$")
	if tonumber(version) ~= PROTOCOL or id ~= inc.id then return end
	inc.popup:SetValue(tonumber(done))
end)

Comm:RegisterComm(PREFIX_DATA, function(prefix, message, channel, sender)
	if IsSelf(sender) then return end
	if Untrusted(sender) then return end

	local version, id, payload = ParseMessage(message)
	if not version or not id then return end
	if version ~= PROTOCOL then
		WarnVersion(sender, version)
		return
	end
	local inc = incoming[sender]
	if not inc or inc.id ~= id then return end -- no header seen for it
	incoming[sender] = nil

	local data = StringToTable(payload)
	if type(data) ~= "table" then
		if inc.popup then inc.popup:SetFailed(L["The data could not be read."]) end
		GRA:Print(gra.colors.firebrick.s .. L["Ignored data from %s: it could not be read."]:format(sender))
		return
	end
	if inc.popup then inc.popup:SetValue(inc.header.size) end

	-- check each part before anything is shown or written (REVIEW.md M4)
	local clean, invalid = {}, {}
	for _, key in ipairs(PART_ORDER) do
		if data[key] ~= nil then
			local value, err = VALIDATORS[key](data[key])
			if value then
				clean[key] = value
			else
				invalid[key] = err or L["unknown error"]
			end
		end
	end
	AskAccept(sender, clean, invalid)
end)

-- older builds of this addon: say why nothing happens
local function OldProtocol(prefix, message, channel, sender)
	if IsSelf(sender) then return end
	if not GRA:IsTrustedSender(sender) then return end
	WarnVersion(sender, 0)
end
Comm:RegisterComm("GRA_R_ASK", OldProtocol)
Comm:RegisterComm("GRA_LOGS_ASK", OldProtocol)

-----------------------------------------
-- hide receive popups when leaving the group
-----------------------------------------
eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
function eventFrame:GROUP_ROSTER_UPDATE()
	if not IsInGroup(LE_PARTY_CATEGORY_HOME) then
		for sender, inc in pairs(incoming) do
			if inc.popup and inc.popup:IsShown() then inc.popup.fadeOut:Play() end
			incoming[sender] = nil
		end
	end
end

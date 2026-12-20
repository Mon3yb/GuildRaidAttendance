local addonName, E =  ...
local GRA, gra = {}, {}
-- just to make sure they're the first 2
E[1] = GRA -- functions
E[2] = gra -- global variables, frames...

local debugMode = false
function GRA:Debug(arg, ...)
	if debugMode then
		if type(arg) == "string" or type(arg) == "number" then
			print(arg)
		elseif type(arg) == "function" then
			arg(...)
		elseif arg == nil then
			return true
		end
	end
end

function GRA:Print(msg)
	print("|cff80FF00[GRA]|r " .. msg)
end

-----------------------------------------
-- constants & variables
-----------------------------------------
-- Region and weekly lockout reset day (retail fix-up, M5). The "portal" CVar defaults to "" and made
-- EU clients use the US reset. GetCurrentRegion(): 1 US, 2 KR, 3 EU, 4 TW, 5 CN.
-- One mapping, also used by Seasons.lua. reset = weekday as in date("*t").wday (1 = Sunday).
local REGIONS = {
	[1] = {key = "US", reset = 3}, -- Tuesday
	[2] = {key = "KR", reset = 5}, -- Thursday
	[3] = {key = "EU", reset = 4}, -- Wednesday
	[4] = {key = "TW", reset = 5}, -- Thursday
	[5] = {key = "CN", reset = 5}, -- Thursday
}
local REGION_BY_KEY = {}
for id, info in pairs(REGIONS) do
	info.id = id
	REGION_BY_KEY[info.key] = info
end

local function DetectRegion()
	if GetCurrentRegion then
		local ok, id = pcall(GetCurrentRegion)
		if ok and type(id) == "number" and REGIONS[id] then return REGIONS[id] end
	end
	if GetCurrentRegionName then
		local ok, name = pcall(GetCurrentRegionName)
		if ok and type(name) == "string" and REGION_BY_KEY[string.upper(name)] then
			return REGION_BY_KEY[string.upper(name)]
		end
	end
	return REGIONS[1] -- unknown: US
end

gra.region = DetectRegion()
gra.RAID_LOCKOUTS_RESET = gra.region.reset

-- {key = "US"/"KR"/"EU"/"TW"/"CN", id = GetCurrentRegion(), reset = weekday}
function GRA:GetRegionInfo()
	return gra.region
end

-- Displayed dates (retail fix-up): month/day on US clients, day.month everywhere else.
-- (date("%x") in the game's C locale was always the US form 12/19/26.)
gra.usDates = gra.region.key == "US"
local DATE_SHORT = gra.usDates and "%m/%d/%y" or "%d.%m.%y"
local DATE_LONG = gra.usDates and "%m/%d/%Y" or "%d.%m.%Y"

-- t: seconds, a "YYYYMMDD" string, or nil for today; long = four-digit year
function GRA:FormatDate(t, long)
	if type(t) == "string" then t = GRA:DateToSeconds(t) end
	return date(long and DATE_LONG or DATE_SHORT, t)
end
-- gra.CLASS_ORDER = {"WARRIOR", "HUNTER", "SHAMAN", "MONK", "ROGUE", "MAGE", "DRUID", "DEATHKNIGHT", "PALADIN", "PRIEST", "WARLOCK", "DEMONHUNTER"}
gra.CLASS_ORDER = {"DEATHKNIGHT", "DEMONHUNTER", "DRUID", "EVOKER", "HUNTER", "MAGE", "MONK", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR"}

-----------------------------------------
-- color
-----------------------------------------
gra.colors = {
	grey = {s = "|cCCB2B2B2", t = {.7, .7, .7, .8}},
	yellow = {s = "|cFFFFD100", tf = {1, .82, 0}},
	orange = {s = "|cFFFFC0CB", tf = {1, .65, 0}},
	firebrick = {s = "|cFFFF3030", t = {1, .19, .19, .7}, tf = {1, .19, .19}},
	skyblue = {s = "|cFF00CCFF", t = {0, .8, 1, 1}, tf = {0, .8, 1}},
	chartreuse = {s = "|cFF80FF00", t = {.5, 1, 0, 1}},
	-- labels and highlights: chartreuse, Blizzard gold in the Blizzard style (Widgets/Style.lua)
	accent = {s = "|cFF80FF00", t = {.5, 1, 0, 1}},
}

-----------------------------------------
-- size
-----------------------------------------
gra.sizes = {
	normal = {
		fontSize = 11,
		height = 20,
		-- button_main = {100, 20},
		-- button_track = {60, 22},
		-- button_close = {16, 16},
		grid_name = 95,
		grid_others = 50,
		grid_dates = 30,
		mainFrame = {620, 445},
		raidLogsFrame = {720, 445},
		archivedLogsFrame = {720, 445},
	},
	large = {
		fontSize = 13,
		height = 24,
		button_main = {120, 24},
		button_track = {80, 26},
		button_close = {20, 20},
		button_raidLogs = {84, 24},
		button_attendanceEditor = {122, 22},
		button_datePicker = {84, 24},
		button_datePicker_inner = {34, 24},
		button_datePicker_outter = {232, 183},
		button_refresh = {66, 24},
		grid_name = 90,
		grid_others = 54,
		grid_dates = 36,
		mainFrame = {770, 497},
		attendanceFrame = {-34, 422}, -- point, height
		raidLogsFrame = {-34, 429}, -- point, height
		raidLogsFrame_list = {-20, 28, 87}, -- top, bottom, width
	},
	extraLarge = {
		fontSize = 15,
		height = 28,
	}
}
gra.size = gra.sizes.normal

-----------------------------------------
-- font
-----------------------------------------
GRA_FORCE_ENGLISH = false
-----------------------------------------
-- All text uses one of the game's own fonts. Two choices follow the game's font objects (the UI and
-- the chat font): UI addons such as Details or EllesmereUI often replace those with their own font, and
-- these choices then follow it. The others name the game's font files, which no addon can change; they
-- are offered for the alphabets they cover (none on Chinese and Korean clients, whose files differ).
-- GRA_A_Variables["font"]: key of gra.gameFonts, GRA_A_Variables["fontSizeOffset"]: -2..3
gra.gameFonts = {
	{key = "ui", label = "UI font (addons)", object = "GameFontNormal"},
	{key = "chat", label = "Chat font (addons)", object = "ChatFontNormal"},
}
do
	local locale = GetLocale()
	local files
	if locale == "ruRU" then
		files = {
			{"friz", "Friz Quadrata", "Fonts\\FRIZQT___CYR.TTF"},
			{"arialn", "Arial Narrow", "Fonts\\ARIALN.TTF"},
			{"morpheus", "Morpheus", "Fonts\\MORPHEUS_CYR.TTF"},
			{"skurri", "Skurri", "Fonts\\SKURRI_CYR.TTF"},
		}
	elseif locale ~= "zhCN" and locale ~= "zhTW" and locale ~= "koKR" then
		files = {
			{"friz", "Friz Quadrata", "Fonts\\FRIZQT__.TTF"},
			{"arialn", "Arial Narrow", "Fonts\\ARIALN.TTF"},
			{"morpheus", "Morpheus", "Fonts\\MORPHEUS.TTF"},
			{"skurri", "Skurri", "Fonts\\skurri.ttf"},
		}
	end
	for _, f in ipairs(files or {}) do
		table.insert(gra.gameFonts, {key = f[1], label = f[2], file = f[3]})
	end
end
gra.DEFAULT_FONT = "ui"

-- keys saved by the first test builds (font object names)
local OLD_FONT_KEYS = {
	GameFontNormal = "ui", ChatFontNormal = "chat", Fancy16Font = "morpheus",
	NumberFontNormal = "ui", QuestFont = "ui", SystemFont_Med1 = "ui",
}
function GRA:NormalizeFontKey(key)
	key = OLD_FONT_KEYS[key] or key
	for _, f in ipairs(gra.gameFonts) do
		if f.key == key then return key end
	end
	return gra.DEFAULT_FONT
end

-- font file of a gra.gameFonts key; falls back to the game's UI font
function GRA:GetFontFile(key)
	for _, f in ipairs(gra.gameFonts) do
		if f.key == key then
			if f.file then return f.file end
			local fontObject = _G[f.object]
			local file = fontObject and fontObject.GetFont and fontObject:GetFont()
			if file then return file end
		end
	end
	return (GameFontNormal:GetFont())
end

-- {name, size offset from gra.size.fontSize, flags, r, g, b, justifyH}
local fontObjects = {
	{"GRA_FONT_TEXT", 0, "", 1, 1, 1, "LEFT"},
	{"GRA_FONT_TEXT2", 1, "", 1, 1, 1, "LEFT"},
	{"GRA_FONT_TEXT3", 2, "", .5, .9, 0, "LEFT"},
	{"GRA_FONT_SMALL", 0, "", 1, 1, 1, "CENTER"},                 -- small button
	{"GRA_FONT_SMALL_DISABLED", 0, "", .4, .4, .4, "CENTER"},
	{"GRA_FONT_SMALL_GOLD", 0, "", 1, .82, 0, "CENTER"},          -- button text, Blizzard style
	{"GRA_FONT_NORMAL", 2, "", .5, 1, 0, "CENTER"},               -- header
	{"GRA_FONT_TITLE", 2, "", .5, 1, 0, "CENTER"},
	{"GRA_FONT_BUTTON", 4, "", 1, 1, 1, "CENTER"},                -- large button
	{"GRA_FONT_GRID", 0, "", 1, 1, 1, "CENTER"},                  -- grid text
	{"GRA_FONT_PIXEL", -3, "OUTLINE", 1, 1, 1, "CENTER"},         -- progress bars, TRACK button
}

local startFile = GameFontNormal:GetFont()
for _, def in ipairs(fontObjects) do
	local f = CreateFont(def[1])
	f:SetFont(startFile, 11 + def[2], def[3])
	f:SetTextColor(def[4], def[5], def[6], 1)
	f:SetShadowColor(0, 0, 0)
	f:SetShadowOffset(1, -1)
	f:SetJustifyH(def[7])
end

-- tooltip: always the tooltip font, only the size follows
local font_tooltip_normal = CreateFont("GRA_FONT_TOOLTIP_NORMAL")
font_tooltip_normal:SetFont(GameTooltipText:GetFont(), 13, "")
font_tooltip_normal:SetTextColor(1, 1, 1, 1)
font_tooltip_normal:SetShadowColor(0, 0, 0)
font_tooltip_normal:SetShadowOffset(1, -1)
font_tooltip_normal:SetJustifyH("LEFT")
font_tooltip_normal:SetJustifyV("MIDDLE")

local font_tooltip_small = CreateFont("GRA_FONT_TOOLTIP_SMALL")
font_tooltip_small:SetFont(GameTooltipText:GetFont(), 11, "")
font_tooltip_small:SetTextColor(1, 1, 1, 1)
font_tooltip_small:SetShadowColor(0, 0, 0)
font_tooltip_small:SetShadowOffset(1, -1)
font_tooltip_small:SetJustifyH("LEFT")
font_tooltip_small:SetJustifyV("MIDDLE")

-- Applies the chosen font and size to every GRA font object. Font strings that inherit
-- them change at once, so this needs no reload.
function GRA:UpdateFont()
	local file = GRA:GetFontFile(GRA_A_Variables and GRA_A_Variables["font"])
	local base = gra.size.fontSize + (GRA_A_Variables and GRA_A_Variables["fontSizeOffset"] or 0)
	for _, def in ipairs(fontObjects) do
		_G[def[1]]:SetFont(file, math.max(base + def[2], 6), def[3])
	end
	GRA_FONT_TOOLTIP_NORMAL:SetFont(GRA_FONT_TOOLTIP_NORMAL:GetFont(), base + 2, "")
	GRA_FONT_TOOLTIP_SMALL:SetFont(GRA_FONT_TOOLTIP_SMALL:GetFont(), base, "")
end

-----------------------------------------
-- LDB
-----------------------------------------
local icon = LibStub("LibDBIcon-1.0")
local graLDB = LibStub("LibDataBroker-1.1"):NewDataObject("GuildRaidAttendance", {
	type = "data source",
	text = "GuildRaidAttendance",
	icon = "Interface\\AddOns\\GuildRaidAttendance\\Media\\minimap",
	OnClick = function()
		if gra.mainFrame:IsVisible() then
			gra.mainFrame:Hide()
		else
			gra.mainFrame:Show()
		end
	end,
})

-----------------------------------------
-- event
-----------------------------------------
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")

-- initialize!
function frame:ADDON_LOADED(arg1)
	if arg1 == addonName then
		frame:UnregisterEvent("ADDON_LOADED")
		if type(GRA_A_Variables) ~= "table" then GRA_A_Variables = {} end
		if type(GRA_Variables) ~= "table" then GRA_Variables = {} end
		-- global saved variables
		if type(GRA_A_RaidLogs) ~= "table" then GRA_A_RaidLogs = {} end
		if type(GRA_A_Archived) ~= "table" then GRA_A_Archived = {} end
		if type(GRA_A_Roster) ~= "table" then GRA_A_Roster = {} end
		if type(GRA_A_Config) ~= "table" then GRA_A_Config = {} end
		-- character saved variables
		if type(GRA_RaidLogs) ~= "table" then GRA_RaidLogs = {} end
		if type(GRA_Archived) ~= "table" then GRA_Archived = {} end
		if type(GRA_Roster) ~= "table" then GRA_Roster = {} end
		if type(GRA_Config) ~= "table" then GRA_Config = {} end

		if type(GRA_Variables["useAccountProfile"]) ~= "boolean" then GRA_Variables["useAccountProfile"] = false end
		-- init RUNTIME tables
		if GRA_Variables["useAccountProfile"] then
			GRA_R_RaidLogs = "GRA_A_RaidLogs"
			GRA_R_Archived = "GRA_A_Archived"
			GRA_R_Roster = "GRA_A_Roster"
			GRA_R_Config = "GRA_A_Config"
		else
			GRA_R_RaidLogs = "GRA_RaidLogs"
			GRA_R_Archived = "GRA_Archived"
			GRA_R_Roster = "GRA_Roster"
			GRA_R_Config = "GRA_Config"
		end

		-- help viewed
		if type(GRA_A_Variables["helpViewed"]) ~= "boolean" then GRA_A_Variables["helpViewed"] = false end
		
		-- what's new in current version
		if type(GRA_A_Variables["whatsNewViewed"]) ~= "string" then GRA_A_Variables["whatsNewViewed"] = "" end

		-- font (the bundled fonts and the "useGameFont" option are gone)
		GRA_A_Variables["useGameFont"] = nil
		GRA_A_Variables["font"] = GRA:NormalizeFontKey(GRA_A_Variables["font"])
		if type(GRA_A_Variables["fontSizeOffset"]) ~= "number" then GRA_A_Variables["fontSizeOffset"] = 0 end

		-- look: modern or blizzard (Widgets/Style.lua), applied once; a change needs a /reload
		if GRA_A_Variables["style"] ~= "blizzard" then GRA_A_Variables["style"] = "modern" end
		if type(GRA_A_Variables["styleBackground"]) ~= "string" then GRA_A_Variables["styleBackground"] = gra.DEFAULT_STYLE_BACKGROUND end
		if type(GRA_A_Variables["styleBackgroundDim"]) ~= "number" then GRA_A_Variables["styleBackgroundDim"] = 0 end
		GRA:ApplyStyle(GRA_A_Variables["style"])

		-- window size, set by dragging the corner of the main window (Frames/Main.lua)
		if type(GRA_A_Variables["frameSize"]) ~= "table" then GRA_A_Variables["frameSize"] = {} end

		-- scale
		if type(GRA_A_Variables["scaleFactor"]) ~= "number" then GRA_A_Variables["scaleFactor"] = 1 end
		GRA:SetScale(GRA_A_Variables["scaleFactor"])

		-- size
		if type(GRA_A_Variables["size"]) ~= "string" then GRA_A_Variables["size"] = "normal" end
		if GRA_A_Variables["size"] ~= "normal" then
			gra.size = gra.sizes[GRA_A_Variables["size"]]
			for name, f in pairs(gra) do
				if gra.size[name] then
					-- TODO: add GRA:Resize() in Appearance.lua
					f:Resize()
					GRA:Debug("Resized " .. name)
				end
			end
		end

		-- minimap
		if type(GRA_A_Variables["minimap"]) ~= "table" then GRA_A_Variables["minimap"] = {["hide"] = false} end
		icon:Register("GuildRaidAttendance", graLDB, GRA_A_Variables["minimap"])

		if type(_G[GRA_R_Config]["raidInfo"]) ~= "table" then
			_G[GRA_R_Config]["raidInfo"] = {
				["days"] = {gra.RAID_LOCKOUTS_RESET},
				["startTime"] = "19:30",
				["endTime"] = "23:00",
				["system"] = "",
			}
		end
		-- this build has no EPGP/DKP: always loot-council mode (attendance only)
		_G[GRA_R_Config]["raidInfo"]["system"] = ""

		-- disable minimal mode by default
		if type(GRA_Variables["minimalMode"]) ~= "boolean" then GRA_Variables["minimalMode"] = false end
		
		-- sheet columns
		if type(GRA_Variables["columns"]) ~= "table" then
			GRA_Variables["columns"] = {
				["AR_30"] = false,
				["AR_60"] = false,
				["AR_90"] = false,
				["AR_Lifetime"] = false,
				["Sit_Out"] = false,
			}
		end
		if type(GRA_Variables["columns"]["AR_Season"]) ~= "boolean" then GRA_Variables["columns"]["AR_Season"] = false end

		-- sort
		if type(GRA_Variables["sortKey"]) ~= "string" then GRA_Variables["sortKey"] = "name" end

		if type(_G[GRA_R_Config]["startDate"]) ~= "string" then _G[GRA_R_Config]["startDate"] = GRA:GetLockoutsResetDate() end -- this lockouts reset day
		-- GRA:Debug("startDate: " .. _G[GRA_R_Config]["startDate"])

		-- attendance rate calculation method
		if type(_G[GRA_R_Config]["arCalculationMethod"]) ~= "string" then
			_G[GRA_R_Config]["arCalculationMethod"] = "A"
		end

		gra.version = C_AddOns.GetAddOnMetadata(addonName, "Version")
		if not gra.version or gra.version:find("^@") then gra.version = "dev" end -- unpackaged checkout: @project-version@ is set by the packager

		GRA:UpdateFont()
	end
end

frame:SetScript("OnEvent", function(self, event, ...)
	self[event](self, ...)
end)

-----------------------------------------
-- slash command
-----------------------------------------
SLASH_GUILDRAIDATTENDANCE1 = "/gra"
function SlashCmdList.GUILDRAIDATTENDANCE(msg, editbox)
	local command, rest = msg:match("^(%S*)%s*(.-)$")
	if command == "" then
		gra.mainFrame:Show()
	elseif command == "anchor" then
		GRA:ShowHidePopupsAnchor()
	elseif command == "exportlocale" then
		local f = GRA:CreateFrame("Export Locale", nil, UIParent, 300, 400)
		f:SetPoint("CENTER")
		
		local eb = CreateFrame("EditBox", nil, f)
		GRA:StylizeFrame(eb, {.1, .1, .1, .9})
		eb:SetFontObject("GRA_FONT_TEXT")
		eb:SetMultiLine(true)
		eb:SetMaxLetters(0)
		eb:SetJustifyH("LEFT")
		eb:SetJustifyV("TOP")
		eb:SetTextInsets(5, 30, 0, 0)
		eb:SetAutoFocus(false)
		eb:SetSize(300, 400)

		local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", 5, -5)
		scroll:SetPoint("BOTTOMRIGHT", -25, 5)
		scroll:SetScrollChild(eb)

		local text = ""
		for k, v in pairs(E.L) do
			text = text .. "L[\"" .. k .. "\"] = \"" .. v .. "\"\n"
		end
		eb:SetText(text)
		f:Show()
	elseif command == "minimap" then
		GRA_A_Variables.minimap.hide = not GRA_A_Variables.minimap.hide
		if GRA_A_Variables.minimap.hide then
			icon:Hide("GuildRaidAttendance")
		else
			icon:Show("GuildRaidAttendance")
		end
	elseif command == "resetposition" then
		gra.mainFrame:Hide()
		gra.mainFrame:ClearAllPoints()
		gra.mainFrame:SetPoint("CENTER")
		gra.mainFrame:Show()
	elseif command == "resetscale" then
		GRA_A_Variables["scaleFactor"] = 1
		GRA_A_Variables["frameSize"] = {}
		GRA:SetScale(1)
		gra.mainFrame:Hide()
		gra.mainFrame:ClearAllPoints()
		gra.mainFrame:SetPoint("CENTER")
		gra.mainFrame:Show()
	--@debug@
	elseif command == "testadmin" then
		GRA_Variables["testAdmin"] = not GRA_Variables["testAdmin"]
		if GRA_Variables["testAdmin"] then
			GRA:Print(E.L["Test admin mode is |cff00ff00on|r for this character. Type /gra testadmin again to turn it off."])
			GRA:IsAdmin()
		else
			GRA:Print(E.L["Test admin mode is |cffff0000off|r. Admin rights come from the #GRA: line in the guild info again. Type /reload to hide the admin buttons."])
			gra.isAdmin = nil
			if IsInGuild() then
				GRA:CheckPermissions()
			else
				gra.admins = {}
				gra.isAdmin = false
				GRA:FireEvent("GRA_PERMISSION", false)
			end
		end
	elseif command == "testlogs" then
		if rest == "clear" then GRA:ClearTestLogs() else GRA:GenerateTestLogs() end
	--@end-debug@
	elseif command == "resetsize" then
		-- TODO: 
	else
		GRA:Print(gra.colors.firebrick.s .. "Unknown command.")
	end
end
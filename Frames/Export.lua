local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

local HEIGHT_NORMAL, HEIGHT_EXPAND = 150, 400
local date1, date2 = nil, nil
local isCalculating = false
local Shrink, Reset

local exportFrame = GRA:CreateMovableFrame(L["Export"] .. " (Beta)", "GRA_ExportFrame", 400, HEIGHT_NORMAL, nil, "DIALOG")
exportFrame:SetToplevel(true)
gra.exportFrame = exportFrame

local text = exportFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
text:SetText(gra.colors.chartreuse.s .. "Submit a ticket on GitHub, if this doesn't meet your needs.")
text:SetPoint("TOPLEFT", 5, -5)

-----------------------------------------
-- period
-----------------------------------------
local periodText = exportFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
periodText:SetText(gra.colors.chartreuse.s .. L["Period"] .. ": ")
periodText:SetPoint("TOPLEFT", 5, -25)

local fromDropDown = GRA:CreateScrollDropDownMenu(exportFrame, 80)
fromDropDown:SetPoint("TOPLEFT", 50, -21)

local periodToText = exportFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
periodToText:SetText(gra.colors.chartreuse.s .. L["to"])
periodToText:SetPoint("LEFT", fromDropDown, "RIGHT", 5, 0)
periodToText:Hide()

local toDropDown = GRA:CreateScrollDropDownMenu(exportFrame, 80)
toDropDown:SetPoint("LEFT", fromDropDown, "RIGHT", 20, 0)
toDropDown:Hide()

-----------------------------------------
-- columns
-----------------------------------------
local columns, dateColumns = {}, {}
local cbs = {}

local columnsText = exportFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
columnsText:SetText(gra.colors.chartreuse.s .. L["Columns"] .. ": ")
columnsText:SetPoint("TOPLEFT", 5, -50)

-- create cbs
local function CreateCheckButtons()
    columns = {"AR", "AR30", "AR60", "AR90", "ARSeason", "SR", "Present", "Late/LeaveEarly", "Absent", "OnLeave", "SitOut", "Notes", "DailyAttendance"}
    for _, c in ipairs(columns) do
        cbs[c] = GRA:CreateCheckButton(exportFrame, L[c], nil, function(checked)
            if checked then
                table.insert(columns, c)
            else
                GRA:Remove(columns, c)
            end
            -- shrink
            Shrink()
        end, "GRA_FONT_SMALL")
    end
end

-----------------------------------------
-- copy box
-----------------------------------------
local resultFrame = CreateFrame("EditBox", nil, exportFrame, "BackdropTemplate")
resultFrame:SetPoint("TOPLEFT", 5, - HEIGHT_NORMAL + 25)
resultFrame:SetPoint("BOTTOMRIGHT", -5, 5)
GRA:StylizeFrame(resultFrame)
GRA:CreateScrollEditBox(resultFrame)
resultFrame:Hide()

resultFrame:SetScript("OnHide", function()
    resultFrame:Hide()
    resultFrame.scrollFrame:ResetScroll()
    resultFrame.editBox:SetText("")
end)

-----------------------------------------
-- function
-----------------------------------------
Shrink = function()
    fromDropDown:Close()
    toDropDown:Close()
    -- reset height
    if floor(exportFrame:GetHeight() + .5) ~= HEIGHT_NORMAL then
        resultFrame:Hide()
        GRA:ChangeSizeWithAnimation(exportFrame, nil, HEIGHT_NORMAL, function() exportFrame.generateBtn:SetEnabled(false) end, function() exportFrame.generateBtn:SetEnabled(true) end)
        exportFrame.generateBtn:Show()
    end
end

Reset = function()
    -- reset dropdown, dropdown items and selected will be reset when SetItems called
    toDropDown:Hide()
    periodToText:Hide()
    fromDropDown:Close()
    -- reset cbs
    for _, cb in pairs(cbs) do
        cb:SetChecked(false)
        cb:Hide()
        cb:ClearAllPoints()
    end
end

local function SetWidgetsEnabled(enabled)
    for _, cb in pairs(cbs) do
        cb:SetEnabled(enabled)
    end
    
    fromDropDown:SetEnabled(enabled)
    fromDropDown:Close()
    -- toDropDown:SetEnabled(enabled) -- TODO:
    toDropDown:Close()
end

local function ShowOverallLayout()
    Shrink()
    Reset()

    columns = {"AR", "SR", "Present", "Late/LeaveEarly", "Absent", "OnLeave", "SitOut", "Notes"}
    for _, c in ipairs(columns) do
        cbs[c]:SetChecked(true)
    end
    
    cbs["AR"]:Show()    cbs["AR"]:SetPoint("LEFT", columnsText, 65, 0)
    cbs["AR30"]:Show()  cbs["AR30"]:SetPoint("LEFT", cbs["AR"], 65, 0)
    cbs["AR60"]:Show()  cbs["AR60"]:SetPoint("LEFT", cbs["AR30"], 65, 0)
    cbs["AR90"]:Show()  cbs["AR90"]:SetPoint("LEFT", cbs["AR60"], 65, 0)
    cbs["SR"]:Show()    cbs["SR"]:SetPoint("LEFT", cbs["AR90"], 65, 0)

    cbs["Present"]:Show()   cbs["Present"]:SetPoint("TOP", cbs["AR"], 0, -20)
    cbs["Absent"]:Show()    cbs["Absent"]:SetPoint("LEFT", cbs["Present"], 65, 0)
    cbs["OnLeave"]:Show()   cbs["OnLeave"]:SetPoint("LEFT", cbs["Absent"], 65, 0)
    cbs["SitOut"]:Show()    cbs["SitOut"]:SetPoint("LEFT", cbs["OnLeave"], 65, 0)
    
    cbs["Late/LeaveEarly"]:Show()   cbs["Late/LeaveEarly"]:SetPoint("TOP", cbs["Present"], 0, -20)
    cbs["Notes"]:Show()             cbs["Notes"]:SetPoint("LEFT", cbs["Late/LeaveEarly"], 130, 0)
    cbs["ARSeason"]:Show()          cbs["ARSeason"]:SetPoint("LEFT", cbs["Notes"], 65, 0)
end

local function ShowSingleDayLayout()
    Shrink()
    Reset()

    toDropDown:Show()
    toDropDown:SetSelected("(WIP)")
    toDropDown:SetEnabled(false)
    periodToText:Show()
    fromDropDown:Close()
    toDropDown:Close()

    columns = {"AR", "SR", "Notes", "DailyAttendance"}
    for _, c in ipairs(columns) do
        cbs[c]:SetChecked(true)
    end
    
    cbs["AR"]:Show()                cbs["AR"]:SetPoint("LEFT", columnsText, 65, 0)
    cbs["SR"]:Show()                cbs["SR"]:SetPoint("LEFT", cbs["AR"], 65, 0)
    cbs["Notes"]:Show()             cbs["Notes"]:SetPoint("LEFT", cbs["SR"], 65, 0)
    cbs["DailyAttendance"]:Show()   cbs["DailyAttendance"]:SetPoint("LEFT", cbs["Notes"], 65, 0)
end

local function ShowMultiDaysLayout()
    Shrink()
    Reset()
    toDropDown:Show()
    periodToText:Show()
end

local function LoadDropDown()
    local fromItems = {
        {
            ["text"] = L["Overall"],
            ["onClick"] = function()
                date1, date2 = nil, nil
                ShowOverallLayout()
            end,
        },
    }
    local toItems = {}

    -- dates
    local dates = {}
    for d, _ in pairs(_G[GRA_R_RaidLogs]) do
        table.insert(dates, d)
    end
    table.sort(dates)

    for _, d in ipairs(dates) do
        table.insert(fromItems, {
            ["text"] = date("%x", GRA:DateToSeconds(d)),
            ["onClick"] = function()
                date1 = d
                ShowSingleDayLayout() -- TODO: check toDropDown
            end,
        })
        -- TODO:
        -- table.insert(toItems, {
        --     ["text"] = date("%x", GRA:DateToSeconds(d)),
        --     ["onClick"] = function()

        --     end,
        -- })
    end

    -- from
    fromDropDown:SetItems(fromItems)
    wipe(fromItems)
    -- to
    -- toDropDown:SetItems(toItems)
    -- wipe(toItems)
end

local COLUMN_ORDER = {"AR", "AR30", "AR60", "AR90", "ARSeason", "SR", "Present", "Late/LeaveEarly", "Absent", "OnLeave", "SitOut", "Notes", "DailyAttendance"}
local function SortColumn()
    table.sort(columns, function(a, b)
		return GRA:GetIndex(COLUMN_ORDER, a) < GRA:GetIndex(COLUMN_ORDER, b)
	end)
end

-- notes (reasons, docked time) a member and their alts have in the raid logs of the given dates
local function GetNotes(name, dates, withDate)
    local names = {name}
    if gra.mainAlt and gra.mainAlt[name] then
        for _, altName in pairs(gra.mainAlt[name]) do
            table.insert(names, altName)
        end
    end
    local notes = {}
    for _, d in ipairs(dates) do
        local log = _G[GRA_R_RaidLogs][d]
        if log then
            for _, n in ipairs(names) do
                local att = log["attendances"][n]
                if att and att[2] and att[2] ~= "" then
                    local note = att[2]
                    if n ~= name then note = note .. " (" .. GRA:GetShortName(n) .. ")" end
                    if withDate then note = date("%x", GRA:DateToSeconds(d)) .. ": " .. note end
                    table.insert(notes, note)
                end
            end
        end
    end
    return table.concat(notes, "; ")
end

local function AllDates()
    local dates = {}
    for d in pairs(_G[GRA_R_RaidLogs]) do
        table.insert(dates, d)
    end
    table.sort(dates)
    return dates
end

-- quote a CSV field when it holds a comma, quote or line break
local function CSV(v)
    v = tostring(v == nil and "" or v)
    if v:find('[,"\r\n]') then
        v = '"' .. v:gsub('"', '""') .. '"'
    end
    return v
end

local result = {}
local function PrepareResult()
    isCalculating = true
    wipe(result)
    -- disable
    SetWidgetsEnabled(false)
    
    exportFrame.generateBtn:Hide()
    exportFrame.progressBar:Show()

    if date1 and date2 then -- multi days
        GRA:Debug("|cff00FF7FShowExportFrame_PrepareResult:|r " .. date1 .. " to " .. date2)

    elseif date1 then -- single day
        GRA:Debug("|cff00FF7FShowExportFrame_PrepareResult:|r " .. date1)
        local playerAtts, playerLoots, dates = GRA:CalcAtendanceRateAndLoots(date1, date1, exportFrame.progressBar)
        dateColumns = dates

        for name, t in pairs(_G[GRA_R_Roster]) do
            if not t["altOf"] then
                result[name] = {
                    ["AR"] = tonumber(format("%.1f", t["attLifetime"][5])) .. "%",
                    ["SR"] = t["attLifetime"][6] == 0 and "0%" or (tonumber(format("%.1f", t["attLifetime"][6] / t["attLifetime"][1] * 100)) .. "%"),
                    ["Notes"] = GetNotes(name, {date1}),
                    ["DailyAttendance"] = playerAtts[name]["dailyAttendance"],
                }
            end
        end

    else -- overall
        GRA:Debug("|cff00FF7FShowExportFrame_PrepareResult:|r Overall")
        GRA:CalcAtendanceRateAndLoots(nil, nil, exportFrame.progressBar, true)
        local allDates = AllDates()
        for name, t in pairs(_G[GRA_R_Roster]) do
            if not t["altOf"] then
                result[name] = {
                    ["AR"] = tonumber(format("%.1f", t["attLifetime"][5])) .. "%",
                    ["AR30"] = tonumber(format("%.1f", t["att30"][5])) .. "%",
                    ["AR60"] = tonumber(format("%.1f", t["att60"][5])) .. "%",
                    ["AR90"] = tonumber(format("%.1f", t["att90"][5])) .. "%",
                    ["ARSeason"] = tonumber(format("%.1f", (t["attSeason"] or {0, 0, 0, 0, 0})[5])) .. "%",
                    ["SR"] = t["attLifetime"][6] == 0 and "0%" or (tonumber(format("%.1f", t["attLifetime"][6] / t["attLifetime"][1] * 100)) .. "%"),
                    ["Present"] = t["attLifetime"][1],
                    ["Absent"] = t["attLifetime"][2],
                    ["Late/LeaveEarly"] = t["attLifetime"][3],
                    ["OnLeave"] = t["attLifetime"][4],
                    ["SitOut"] = t["attLifetime"][6],
                    ["Notes"] = GetNotes(name, allDates, true),
                }
            end
        end
    end
end

local function ShowResult()
    SortColumn()
    -- localized header
    for i, c in ipairs(columns) do
        if i == 1 then
            resultFrame.editBox:Insert(L["Name"] .. "," .. L[c])
        else
            if c ~= "DailyAttendance" then
                resultFrame.editBox:Insert("," .. L[c])
            end
        end
    end
    -- date columns
    if cbs["DailyAttendance"]:GetChecked() then
        for i, d in ipairs(dateColumns) do
            resultFrame.editBox:Insert("," .. date("%x", GRA:DateToSeconds(d)))
        end
    end

    for name, t in pairs(_G[GRA_R_Roster]) do
        if not t["altOf"] then
            resultFrame.editBox:Insert("\n" .. CSV(GRA:GetShortName(name)))
            for _, c in ipairs(columns) do
                -- concat selected columns
                if cbs[c]:GetChecked() then
                    if c == "DailyAttendance" then
                        for _, d in ipairs(dateColumns) do
                            if result[name]["DailyAttendance"][d] then -- player has attendance on d
                                resultFrame.editBox:Insert("," .. (GRA:SecondsToTime(result[name]["DailyAttendance"][d][1]) .. "-" .. GRA:SecondsToTime(result[name]["DailyAttendance"][d][2])))
                            else
                                resultFrame.editBox:Insert(",")
                            end
                        end
                    else
                        resultFrame.editBox:Insert("," .. CSV(result[name][c]))
                    end
                end
            end
        end
    end

    for _, c in ipairs(columns) do
        
    end

    resultFrame:Show()
end

function GRA:ShowExportFrame(d)
    GRA:Debug("|cff00FF7FShowExportFrame:|r " .. (d or "Overall"))
    if isCalculating then
        GRA:Print(L["Calculating...Please wait."])
        return
    end

    if GRA:Getn(cbs) == 0 then CreateCheckButtons() end
    LoadDropDown()

    if d then
        date1 = d
        fromDropDown:SetSelected(date("%x", GRA:DateToSeconds(d)))
        ShowSingleDayLayout()
    else
        fromDropDown:SetSelected(L["Overall"])
        ShowOverallLayout()
    end
    exportFrame:Show()
end

-----------------------------------------
-- generate button
-----------------------------------------
local generateBtn = GRA:CreateButton(exportFrame, L["Generate!"], "red", {exportFrame:GetWidth()-10, 20}, "GRA_FONT_SMALL")
exportFrame.generateBtn = generateBtn
generateBtn:SetPoint("BOTTOM", 0, 5)
generateBtn:SetScript("OnClick", function()
    PrepareResult()
end)

-----------------------------------------
-- progress bar
-----------------------------------------
local progressBar
progressBar = GRA:CreateProgressBar(exportFrame, generateBtn:GetWidth(), generateBtn:GetHeight(), 0, function()
    progressBar.fadeOut:Play()
end, true, [[Interface\AddOns\GuildRaidAttendance\Media\bar.tga]])
exportFrame.progressBar = progressBar
progressBar:Hide()
progressBar:SetAllPoints(generateBtn)

progressBar.fadeOut = progressBar:CreateAnimationGroup()
progressBar.fadeOut:SetScript("OnFinished", function()
    progressBar:Hide()
    progressBar:Reset()
    GRA:ChangeSizeWithAnimation(exportFrame, nil, HEIGHT_EXPAND, function() generateBtn:SetEnabled(false) end, function() generateBtn:SetEnabled(true) end)
    -- re-enable
    SetWidgetsEnabled(true)
    ShowResult()
    isCalculating = false
end)

local fadeOutAlpha = progressBar.fadeOut:CreateAnimation("Alpha")
fadeOutAlpha:SetFromAlpha(1)
fadeOutAlpha:SetToAlpha(0)
fadeOutAlpha:SetDuration(.3)
fadeOutAlpha:SetStartDelay(.5)

-----------------------------------------
-- script
-----------------------------------------
exportFrame:SetScript("OnShow", function()
    LPP:PixelPerfectPoint(exportFrame)
end)

exportFrame:SetScript("OnHide", function()
    isCalculating = false
    -- reset height
    exportFrame:SetHeight(HEIGHT_NORMAL)
    -- reset button and bar
    generateBtn:Show()
    progressBar:Hide()
    progressBar:Reset()
    -- reset dropdown, cbs
    Reset()
    -- reset others
    date1, date2 = nil, nil
    wipe(columns)
    wipe(dateColumns)
    wipe(result)
end)
-----------------------------------------------------------------------------
-- CSV attendance import (private retail fix-up)
-- Paste rows from a spreadsheet: Date, Name, Status, Note, Join, Leave, Docked, Bench
-- (header row optional; comma, semicolon or tab separated)
-----------------------------------------------------------------------------
local STATUS_MAP = {
    ["present"] = "PRESENT", ["p"] = "PRESENT", ["yes"] = "PRESENT", ["x"] = "PRESENT", ["1"] = "PRESENT", ["da"] = "PRESENT", ["anwesend"] = "PRESENT",
    ["late"] = "PARTIAL", ["partial"] = "PARTIAL", ["early"] = "PARTIAL", ["left early"] = "PARTIAL", ["late/leaveearly"] = "PARTIAL", ["teilweise"] = "PARTIAL", ["zu spät"] = "PARTIAL",
    ["absent"] = "ABSENT", ["a"] = "ABSENT", ["no"] = "ABSENT", ["0"] = "ABSENT", ["abwesend"] = "ABSENT", ["no show"] = "ABSENT",
    ["onleave"] = "ONLEAVE", ["on leave"] = "ONLEAVE", ["leave"] = "ONLEAVE", ["excused"] = "ONLEAVE", ["vacation"] = "ONLEAVE", ["abgemeldet"] = "ONLEAVE", ["urlaub"] = "ONLEAVE", ["entschuldigt"] = "ONLEAVE",
    ["bench"] = "BENCH", ["sitout"] = "BENCH", ["sit out"] = "BENCH", ["benched"] = "BENCH", ["ersatz"] = "BENCH",
}

local HEADER_MAP = {
    ["date"] = "date", ["datum"] = "date", ["day"] = "date",
    ["name"] = "name", ["player"] = "name", ["member"] = "name", ["spieler"] = "name", ["character"] = "name", ["char"] = "name",
    ["status"] = "status", ["attendance"] = "status", ["state"] = "status",
    ["note"] = "note", ["notes"] = "note", ["reason"] = "note", ["notiz"] = "note", ["grund"] = "note", ["comment"] = "note",
    ["join"] = "join", ["joined"] = "join", ["join time"] = "join", ["from"] = "join", ["von"] = "join",
    ["leave"] = "leave", ["left"] = "leave", ["leave time"] = "leave", ["to"] = "leave", ["bis"] = "leave",
    ["docked"] = "docked", ["docked minutes"] = "docked", ["minutes docked"] = "docked", ["docked (min)"] = "docked", ["abzug"] = "docked",
    ["bench"] = "bench", ["sitout"] = "bench", ["sit out"] = "bench",
}
local DEFAULT_ORDER = {"date", "name", "status", "note", "join", "leave", "docked", "bench"}

local function SplitCSVLine(line, sep)
    local fields, i, n = {}, 1, #line
    while i <= n + 1 do
        if line:sub(i, i) == '"' then
            local value, j = "", i + 1
            while j <= n do
                local c = line:sub(j, j)
                if c == '"' then
                    if line:sub(j + 1, j + 1) == '"' then value = value .. '"' j = j + 2
                    else j = j + 1 break end
                else value = value .. c j = j + 1 end
            end
            fields[#fields + 1] = value
            local nextSep = line:find(sep, j, true)
            i = nextSep and nextSep + 1 or n + 2
        else
            local nextSep = line:find(sep, i, true)
            if nextSep then
                fields[#fields + 1] = line:sub(i, nextSep - 1)
                i = nextSep + 1
            else
                fields[#fields + 1] = line:sub(i)
                i = n + 2
            end
        end
    end
    for k, v in ipairs(fields) do fields[k] = strtrim(v) end
    return fields
end

-- "18.12.2026", "18.12.26", "2026-12-18", "12/18/26" (slash = month/day/year like GRA's export) -> "20261218"
function GRA:ParseImportDate(s)
    s = strtrim(s or "")
    local y, m, d = s:match("^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$")
    if not y then
        d, m, y = s:match("^(%d%d?)%.(%d%d?)%.(%d%d%d?%d?)$")
    end
    if not y then
        m, d, y = s:match("^(%d%d?)/(%d%d?)/(%d%d%d?%d?)$")
    end
    if not y then
        y, m, d = s:match("^(%d%d%d%d)(%d%d)(%d%d)$")
    end
    if not y then return end
    y = tonumber(y)
    if y < 100 then y = 2000 + y end
    local r = string.format("%04d%02d%02d", y, tonumber(m), tonumber(d))
    if GRA:IsValidDate(r) then return r end
end

-- "20:15" / "20.15" / "2015" -> minutes after midnight
-- split text into records; a newline inside a quoted field stays part of the record
local function SplitCSVRecords(text)
    text = (text or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
    local records, start, inQuote = {}, 1, false
    for i = 1, #text + 1 do
        local c = text:sub(i, i)
        if c == '"' then
            inQuote = not inQuote -- an escaped "" toggles twice
        elseif (c == "\n" and not inQuote) or c == "" then
            local rec = text:sub(start, i - 1)
            if strtrim(rec) ~= "" then records[#records + 1] = rec end
            start = i + 1
        end
    end
    return records
end

local function ParseClock(s)
    s = strtrim(s or "")
    if s == "" then return end
    local h, mi = s:match("^(%d%d?)[:%.](%d%d)$")
    if not h then h, mi = s:match("^(%d%d)(%d%d)$") end
    if not h then return false end
    h, mi = tonumber(h), tonumber(mi)
    if h > 24 or mi > 59 then return false end
    return h * 60 + mi
end

local function FindRosterName(name)
    if _G[GRA_R_Roster][name] then return name end
    local lower, found = name:lower(), nil
    for full in pairs(_G[GRA_R_Roster]) do
        local fl = full:lower()
        if fl == lower or GRA:GetShortName(full):lower() == lower then
            if found and found ~= full then return nil, true end -- ambiguous
            found = full
        end
    end
    return found
end

-- returns rows, errors, unknown names
function GRA:ParseAttendanceCSV(text)
    local rows, errors, unknown = {}, {}, {}
    local lines = SplitCSVRecords(text)
    if #lines == 0 then return rows, errors, unknown end

    local first = lines[1]
    local sep = first:find("\t", 1, true) and "\t" or (select(2, first:gsub(";", "")) > select(2, first:gsub(",", "")) and ";" or ",")

    local order, startLine = DEFAULT_ORDER, 1
    local head = SplitCSVLine(first, sep)
    local isHeader = false
    for _, h in ipairs(head) do
        if HEADER_MAP[h:lower()] == "name" or HEADER_MAP[h:lower()] == "date" then isHeader = true end
    end
    if isHeader then
        order = {}
        for i, h in ipairs(head) do order[i] = HEADER_MAP[h:lower()] or ("_" .. i) end
        startLine = 2
    end

    for ln = startLine, #lines do
        local f = SplitCSVLine(lines[ln], sep)
        local r = {line = ln}
        for i, key in ipairs(order) do r[key] = f[i] end
        local d = GRA:ParseImportDate(r.date)
        local status = STATUS_MAP[(r.status or ""):lower()]
        local join, leave = ParseClock(r.join), ParseClock(r.leave)
        -- nil = empty, false = not a number (reported below)
        local docked
        if r.docked and strtrim(r.docked) ~= "" then
            docked = tonumber(strtrim(r.docked))
            if not docked or docked < 0 then docked = false end
        end
        local bench = r.bench and (STATUS_MAP[r.bench:lower()] == "PRESENT" or STATUS_MAP[r.bench:lower()] == "BENCH")
        if not status and (r.status or "") == "" and (join or docked ~= nil) then status = "PRESENT" end

        if not d then
            errors[#errors + 1] = L["line %d: date \"%s\" not understood"]:format(ln, r.date or "")
        elseif not r.name or r.name == "" then
            errors[#errors + 1] = L["line %d: no name"]:format(ln)
        elseif not status then
            errors[#errors + 1] = L["line %d: status \"%s\" not understood"]:format(ln, r.status or "")
        elseif join == false or leave == false or docked == false then
            errors[#errors + 1] = L["line %d: time or docked minutes not understood"]:format(ln)
        else
            local fullName, ambiguous = FindRosterName(r.name)
            if not fullName then
                unknown[#unknown + 1] = r.name .. (ambiguous and " (?)" or "")
            else
                if status == "BENCH" then status, bench = "PRESENT", true end
                rows[#rows + 1] = {date = d, name = fullName, status = status, note = (r.note ~= "" and r.note or nil),
                    join = join, leave = leave, docked = docked, bench = bench and true or nil, line = ln}
            end
        end
    end
    return rows, errors, unknown
end

local function ClockToSeconds(d, minutes, startSec)
    local sec = GRA:DateToSeconds(d) + minutes * 60
    -- raid runs past midnight: early-morning times belong to the next day
    if sec < startSec - 6 * 3600 then sec = sec + 24 * 3600 end
    return sec
end

-- writes rows into raid logs; returns created, updated (dates) and entries
function GRA:ApplyAttendanceImport(rows)
    local created, updated, entries = {}, {}, 0
    for _, r in ipairs(rows) do
        local d = r.date
        local log = _G[GRA_R_RaidLogs][d]
        if not log then
            local startSec = GRA:DateToSeconds(d .. _G[GRA_R_Config]["raidInfo"]["startTime"], true)
            local endSec = GRA:DateToSeconds(d .. _G[GRA_R_Config]["raidInfo"]["endTime"], true)
            if endSec <= startSec then endSec = endSec + 24 * 3600 end
            log = {["attendances"] = {}, ["details"] = {}, ["bosses"] = {}, ["note"] = L["Imported"],
                ["startTime"] = startSec, ["endTime"] = endSec}
            -- like a tracked raid: everyone starts as absent, listed rows fill in
            for n in pairs(_G[GRA_R_Roster]) do log["attendances"][n] = {"ABSENT"} end
            _G[GRA_R_RaidLogs][d] = log
            created[d] = true
        elseif not created[d] then
            updated[d] = true
        end

        local startSec = select(2, GRA:GetRaidStartTime(d))
        local endSec = select(2, GRA:GetRaidEndTime(d))
        local entry
        if r.status == "ABSENT" or r.status == "ONLEAVE" then
            entry = {r.status, r.note}
        else
            local join = r.join and ClockToSeconds(d, r.join, startSec) or startSec
            local leave = r.leave and ClockToSeconds(d, r.leave, startSec) or nil
            if r.docked and r.docked > 0 and not r.join then
                if r.leave then join = startSec else join = startSec + r.docked * 60 end
                if r.leave then leave = leave - r.docked * 60 end
            end
            local att = GRA:CheckAttendanceStatus(join, startSec, leave, endSec)
            if r.status == "PARTIAL" then att = "PARTIAL" end -- "late" without times stays late
            entry = {att, r.note, join, leave, r.bench}
        end
        log["attendances"][r.name] = entry
        -- alts count for their main: make sure the main has an entry in this log
        local main = GRA:IsAlt(r.name)
        if main and not log["attendances"][main] then log["attendances"][main] = {"ABSENT"} end
        entries = entries + 1
    end
    return created, updated, entries
end

-- import window
local importCSVFrame = GRA:CreateMovableFrame(L["Import Attendance (CSV)"], "GRA_ImportCSVFrame", 460, 400, nil, "DIALOG")
importCSVFrame:SetToplevel(true)
gra.importCSVFrame = importCSVFrame

local importHelp = importCSVFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
importHelp:SetJustifyH("LEFT")
importHelp:SetSpacing(2)
importHelp:SetPoint("TOPLEFT", 5, -5)
importHelp:SetPoint("TOPRIGHT", -5, -5)
importHelp:SetText(gra.colors.chartreuse.s .. L["Paste rows from a spreadsheet (comma, semicolon or tab separated):"] .. "|r\n"
    .. "|cffFFD100Date, Name, Status, Note, Join, Leave, Docked, Bench|r\n"
    .. L["A header row with these names may be in any order. Status: present, late, absent, leave, bench. Dates: 18.12.2026 or 2026-12-18. Times: 20:15. Docked: minutes taken off the rate. Members missing from a new raid day count as absent."])
importHelp:SetWordWrap(true)

local importBox = CreateFrame("Frame", nil, importCSVFrame, "BackdropTemplate")
GRA:StylizeFrame(importBox)
importBox:SetPoint("TOPLEFT", 5, -78)
importBox:SetPoint("BOTTOMRIGHT", -12, 80)
GRA:CreateScrollEditBox(importBox)
importBox.editBox:SetScript("OnMouseUp", nil)
importBox.editBox:SetScript("OnEditFocusGained", nil)
importBox.editBox:SetAutoFocus(false)

local resultText = importCSVFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
resultText:SetJustifyH("LEFT")
resultText:SetJustifyV("TOP")
resultText:SetPoint("TOPLEFT", importBox, "BOTTOMLEFT", 0, -4)
resultText:SetPoint("BOTTOMRIGHT", -5, 30)
resultText:SetWordWrap(true)

local parsedRows
local function Summarize(rows, errors, unknown)
    local dates, newDates = {}, 0
    for _, r in ipairs(rows) do
        if not dates[r.date] then
            dates[r.date] = true
            if not _G[GRA_R_RaidLogs][r.date] then newDates = newDates + 1 end
        end
    end
    local nDates = GRA:Getn(dates)
    local s = L["%d rows for %d raid days (%d new, %d existing)."]:format(#rows, nDates, newDates, nDates - newDates)
    if #unknown > 0 then
        s = s .. "\n" .. gra.colors.firebrick.s .. L["Not in roster (skipped)"] .. ":|r " .. table.concat(unknown, ", ")
    end
    if #errors > 0 then
        s = s .. "\n" .. gra.colors.firebrick.s .. table.concat(errors, "; ", 1, math.min(#errors, 4)) .. (#errors > 4 and " ..." or "") .. "|r"
    end
    return s
end

local importBtn, previewBtn
previewBtn = GRA:CreateButton(importCSVFrame, L["Check"], "blue", {(importCSVFrame:GetWidth() - 15) / 2, 20}, "GRA_FONT_SMALL")
previewBtn:SetPoint("BOTTOMLEFT", 5, 5)
previewBtn:SetScript("OnClick", function()
    local rows, errors, unknown = GRA:ParseAttendanceCSV(importBox.editBox:GetText())
    parsedRows = rows
    resultText:SetText(Summarize(rows, errors, unknown))
    importBtn:SetEnabled(#rows > 0 and gra.isAdmin and true or false)
end)

importBtn = GRA:CreateButton(importCSVFrame, L["Import"], "red", {(importCSVFrame:GetWidth() - 15) / 2, 20}, "GRA_FONT_SMALL")
importBtn:SetPoint("BOTTOMRIGHT", -5, 5)
importBtn:SetEnabled(false)
importBtn:SetScript("OnClick", function()
    if not parsedRows or #parsedRows == 0 then return end
    local created, updated, entries = GRA:ApplyAttendanceImport(parsedRows)
    local msg = L["Imported %d entries: %d new raid days, %d updated."]:format(entries, GRA:Getn(created), GRA:Getn(updated))
    GRA:Print(msg)
    resultText:SetText(gra.colors.chartreuse.s .. msg)
    parsedRows = nil
    importBtn:SetEnabled(false)
    if GRA.ReloadRaidLogsList then GRA:ReloadRaidLogsList() end
    if GRA.RecalcAttendanceRates then GRA:RecalcAttendanceRates() end
end)

importBox.editBox:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
        parsedRows = nil
        importBtn:SetEnabled(false)
        resultText:SetText(L["Click \"Check\" to read the rows."])
    end
end)

function GRA:ShowImportCSVFrame()
    importCSVFrame:ClearAllPoints()
    importCSVFrame:SetPoint("CENTER")
    resultText:SetText(L["Click \"Check\" to read the rows."])
    importBtn:SetEnabled(false)
    importCSVFrame:Show()
end

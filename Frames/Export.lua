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
            ["text"] = GRA:FormatDate(d),
            ["onClick"] = function()
                date1 = d
                ShowSingleDayLayout() -- TODO: check toDropDown
            end,
        })
        -- TODO:
        -- table.insert(toItems, {
        --     ["text"] = GRA:FormatDate(d),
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
                    -- ISO date: unambiguous in every Excel locale, and the CSV import reads it
                    if withDate then note = date("%Y-%m-%d", GRA:DateToSeconds(d)) .. ": " .. note end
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

-- a CSV field: text that a spreadsheet would read as a formula (= + - @, tab, CR at the start) gets a
-- leading ', then the field is quoted when it holds a comma, quote or line break.
-- Numbers ("12", "-3", "85.5%") stay numbers.
local function CSV(v)
    if type(v) == "number" then return tostring(v) end
    v = tostring(v == nil and "" or v)
    if v:find("^[=+%-@\t\r]") and not v:find("^[+%-]?%d+%.?%d*%%?$") then
        v = "'" .. v
    end
    if v:find('[,"\r\n]') then
        v = '"' .. v:gsub('"', '""') .. '"'
    end
    return v
end
GRA.CSVField = CSV -- for tests

-- rates saved by the last overall calculation; members imported since then have none
local NO_RATES = {0, 0, 0, 0, 0, 0}
local function Rates(t, key)
    return type(t[key]) == "table" and t[key] or NO_RATES
end
local function Percent(n)
    return tonumber(format("%.1f", tonumber(n) or 0)) .. "%"
end
local function SitOutRate(lt)
    local present, sitOut = tonumber(lt[1]) or 0, tonumber(lt[6]) or 0
    if sitOut == 0 or present == 0 then return "0%" end
    return Percent(sitOut / present * 100)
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
                local lt = Rates(t, "attLifetime")
                result[name] = {
                    ["AR"] = Percent(lt[5]),
                    ["SR"] = SitOutRate(lt),
                    ["Notes"] = GetNotes(name, {date1}),
                    ["DailyAttendance"] = playerAtts[name] and playerAtts[name]["dailyAttendance"] or {},
                }
            end
        end

    else -- overall
        GRA:Debug("|cff00FF7FShowExportFrame_PrepareResult:|r Overall")
        GRA:CalcAtendanceRateAndLoots(nil, nil, exportFrame.progressBar, true)
        local allDates = AllDates()
        for name, t in pairs(_G[GRA_R_Roster]) do
            if not t["altOf"] then
                local lt = Rates(t, "attLifetime")
                result[name] = {
                    ["AR"] = Percent(lt[5]),
                    ["AR30"] = Percent(Rates(t, "att30")[5]),
                    ["AR60"] = Percent(Rates(t, "att60")[5]),
                    ["AR90"] = Percent(Rates(t, "att90")[5]),
                    ["ARSeason"] = Percent(Rates(t, "attSeason")[5]),
                    ["SR"] = SitOutRate(lt),
                    ["Present"] = lt[1] or 0,
                    ["Absent"] = lt[2] or 0,
                    ["Late/LeaveEarly"] = lt[3] or 0,
                    ["OnLeave"] = lt[4] or 0,
                    ["SitOut"] = lt[6] or 0,
                    ["Notes"] = GetNotes(name, allDates, true),
                }
            end
        end
    end
end

local function ShowResult()
    SortColumn()
    -- localized header (DailyAttendance has one column per date instead of its own)
    resultFrame.editBox:Insert(CSV(L["Name"]))
    for _, c in ipairs(columns) do
        if c ~= "DailyAttendance" then
            resultFrame.editBox:Insert("," .. CSV(L[c]))
        end
    end
    -- date columns
    if cbs["DailyAttendance"]:GetChecked() then
        for i, d in ipairs(dateColumns) do
            resultFrame.editBox:Insert("," .. date("%Y-%m-%d", GRA:DateToSeconds(d)))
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

    -- the frame may still be open on another day: don't keep its dates
    date1, date2 = nil, nil
    if d then
        date1 = d
        fromDropDown:SetSelected(GRA:FormatDate(d))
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
-- CSV attendance import (retail fix-up)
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

-- separator: tab if the first line has one, else whichever of ; and , it has more of
local function DetectSeparator(text)
    local first = text:match("^[^\n]*")
    if first:find("\t", 1, true) then return "\t" end
    return select(2, first:gsub(";", "")) > select(2, first:gsub(",", "")) and ";" or ","
end

-- split text into records: {text, line} with the physical line the record starts on.
-- Like SplitCSVLine, a quote is special only at the start of a field, so a stray " inside a note
-- doesn't swallow the following lines; a newline inside a quoted field stays part of the record.
-- Returns records and, if a quoted field is never closed, the line where it was opened.
local function SplitCSVRecords(text, sep)
    local records = {}
    local start, startLine, line = 1, 1, 1
    local inQuote, quoteLine, fieldStart = false, nil, true
    local i, n = 1, #text
    while i <= n + 1 do
        local c = text:sub(i, i)
        if inQuote then
            if c == '"' then
                if text:sub(i + 1, i + 1) == '"' then i = i + 1 -- escaped ""
                else inQuote = false end
            elseif c == "\n" then
                line = line + 1
            elseif c == "" then
                break -- unclosed quote: the rest is one record
            end
        elseif c == '"' and fieldStart then
            inQuote, quoteLine, fieldStart = true, line, false
        elseif c == sep then
            fieldStart = true
        elseif c == "\n" or c == "" then
            local rec = text:sub(start, i - 1)
            if strtrim(rec) ~= "" then records[#records + 1] = {rec, startLine} end
            line = line + 1
            start, startLine, fieldStart = i + 1, line, true
        else
            fieldStart = false
        end
        i = i + 1
    end
    if inQuote then
        local rec = text:sub(start)
        if strtrim(rec) ~= "" then records[#records + 1] = {rec, startLine} end
        return records, quoteLine
    end
    return records
end

-- "20:15" / "20.15" / "2015" -> minutes after midnight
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

-- returns rows, errors, unknown names (one per skipped row), warnings (don't block the import)
function GRA:ParseAttendanceCSV(text)
    local rows, errors, unknown, warnings = {}, {}, {}, {}
    text = (text or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
    local sep = DetectSeparator(text)
    local lines, openQuoteLine = SplitCSVRecords(text, sep)
    if openQuoteLine then
        errors[#errors + 1] = L["line %d: quote \" is never closed"]:format(openQuoteLine)
    end
    if #lines == 0 then return rows, errors, unknown, warnings end

    local order, startLine = DEFAULT_ORDER, 1
    local head = SplitCSVLine(lines[1][1], sep)
    local isHeader = false
    for _, h in ipairs(head) do
        if HEADER_MAP[h:lower()] == "name" or HEADER_MAP[h:lower()] == "date" then isHeader = true end
    end
    if isHeader then
        order = {}
        for i, h in ipairs(head) do order[i] = HEADER_MAP[h:lower()] or ("_" .. i) end
        startLine = 2
    end

    local seen = {} -- date .. name -> index in rows
    for rec = startLine, #lines do
        local ln = lines[rec][2] -- physical line number
        local f = SplitCSVLine(lines[rec][1], sep)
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
        -- nil = empty or no bench column (keep what the log has), true/false = set
        local bench
        if r.bench and r.bench ~= "" then
            local b = STATUS_MAP[r.bench:lower()]
            bench = (b == "PRESENT" or b == "BENCH")
        end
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
                local row = {date = d, name = fullName, status = status, note = (r.note ~= "" and r.note or nil),
                    join = join, leave = leave, docked = docked, bench = bench, line = ln}
                -- the same member twice on one day: the last row wins, counted once
                local key = d .. "\0" .. fullName
                local prev = seen[key]
                if prev then
                    warnings[#warnings + 1] = L["line %d: %s on %s again, replaces line %d"]:format(ln, GRA:GetShortName(fullName), r.date, rows[prev].line)
                    rows[prev] = row
                else
                    rows[#rows + 1] = row
                    seen[key] = #rows
                end
            end
        end
    end
    return rows, errors, unknown, warnings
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
            -- former members (marked as left) are not added to new logs
            for n in pairs(_G[GRA_R_Roster]) do
                if not GRA:IsFormerMember(n) then log["attendances"][n] = {"ABSENT"} end
            end
            _G[GRA_R_RaidLogs][d] = log
            created[d] = true
        elseif not created[d] then
            updated[d] = true
        end

        local startSec = select(2, GRA:GetRaidStartTime(d))
        local endSec = select(2, GRA:GetRaidEndTime(d))
        -- start from what the log has; a row only changes the fields it has a value for
        local old = log["attendances"][r.name] or {}
        local note = r.note or old[2]
        local entry
        if r.status == "ABSENT" or r.status == "ONLEAVE" then
            entry = {r.status, note}
        else
            local hadTimes = old[3] ~= nil
            local join = r.join and ClockToSeconds(d, r.join, startSec) or old[3] or startSec
            local leave
            if r.leave then leave = ClockToSeconds(d, r.leave, startSec)
            elseif hadTimes then leave = old[4] end
            if r.docked and r.docked > 0 and not r.join then
                -- docked minutes: off the end if a leave time is given, else a later join (as before)
                if r.leave then
                    join = startSec
                    leave = leave - r.docked * 60
                else
                    join = startSec + r.docked * 60
                end
            end
            local att
            if r.join or r.leave or r.docked or not hadTimes then
                -- times changed (or new): status from the times, but "late" without times stays late
                att = GRA:CheckAttendanceStatus(join, startSec, leave, endSec)
                if r.status == "PARTIAL" then att = "PARTIAL" end
            else
                att = r.status
            end
            local bench = old[5]
            if r.bench ~= nil then bench = r.bench or nil end
            entry = {att, note, join, leave, bench}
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

local parsedRows, skippedRows
local MAX_SHOWN = 4
local function ListSome(list)
    local s = table.concat(list, "; ", 1, math.min(#list, MAX_SHOWN))
    if #list > MAX_SHOWN then s = s .. "; " .. L["... %d more"]:format(#list - MAX_SHOWN) end
    return s
end

local function Summarize(rows, errors, unknown, warnings)
    local dates, newDates = {}, 0
    for _, r in ipairs(rows) do
        if not dates[r.date] then
            dates[r.date] = true
            if not _G[GRA_R_RaidLogs][r.date] then newDates = newDates + 1 end
        end
    end
    local nDates = GRA:Getn(dates)
    local s = L["%d rows for %d raid days (%d new, %d existing)."]:format(#rows, nDates, newDates, nDates - newDates)
    if #errors > 0 then
        s = s .. "\n" .. gra.colors.firebrick.s .. L["%d errors, fix them and click \"Check\" again"]:format(#errors) .. ":|r " .. ListSome(errors)
    end
    if #unknown > 0 then
        s = s .. "\n" .. gra.colors.firebrick.s .. L["Not in roster (%d rows skipped)"]:format(#unknown) .. ":|r " .. table.concat(unknown, ", ")
    end
    if #warnings > 0 then
        s = s .. "\n" .. gra.colors.chartreuse.s .. L["%d duplicate rows (the last one wins)"]:format(#warnings) .. ":|r " .. ListSome(warnings)
    end
    return s
end

local importBtn, previewBtn
previewBtn = GRA:CreateButton(importCSVFrame, L["Check"], "blue", {(importCSVFrame:GetWidth() - 15) / 2, 20}, "GRA_FONT_SMALL")
previewBtn:SetPoint("BOTTOMLEFT", 5, 5)
local function HideConfirm()
    if importCSVFrame.confirmPopup then importCSVFrame.confirmPopup:Hide() end
end

previewBtn:SetScript("OnClick", function()
    HideConfirm()
    local rows, errors, unknown, warnings = GRA:ParseAttendanceCSV(importBox.editBox:GetText())
    -- nothing is written while any row has an error: no partial imports
    parsedRows = (#errors == 0 and #rows > 0) and rows or nil
    skippedRows = #unknown
    resultText:SetText(Summarize(rows, errors, unknown, warnings))
    importBtn:SetEnabled(parsedRows and gra.isAdmin and true or false)
end)

local function DoImport()
    if not parsedRows or #parsedRows == 0 then return end
    local created, updated, entries = GRA:ApplyAttendanceImport(parsedRows)
    local msg = L["Imported %d entries: %d new raid days, %d updated."]:format(entries, GRA:Getn(created), GRA:Getn(updated))
    GRA:Print(msg)
    resultText:SetText(gra.colors.chartreuse.s .. msg)
    parsedRows = nil
    importBtn:SetEnabled(false)
    if GRA.ReloadRaidLogsList then GRA:ReloadRaidLogsList() end
    if GRA.RecalcAttendanceRates then GRA:RecalcAttendanceRates() end
end

importBtn = GRA:CreateButton(importCSVFrame, L["Import"], "red", {(importCSVFrame:GetWidth() - 15) / 2, 20}, "GRA_FONT_SMALL")
importBtn:SetPoint("BOTTOMRIGHT", -5, 5)
importBtn:SetEnabled(false)
importBtn:SetScript("OnClick", function()
    if not parsedRows or #parsedRows == 0 then return end
    if skippedRows and skippedRows > 0 then
        -- names not in the roster: import the rest only after a yes
        local confirm = GRA:CreateConfirmPopup(importCSVFrame, 260,
            gra.colors.firebrick.s .. L["%d rows are skipped (names not in the roster)."]:format(skippedRows) .. "|r\n"
            .. L["Import the other %d rows?"]:format(#parsedRows), DoImport)
        confirm:SetPoint("CENTER")
    else
        DoImport()
    end
end)

importBox.editBox:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
        HideConfirm()
        parsedRows = nil
        importBtn:SetEnabled(false)
        resultText:SetText(L["Click \"Check\" to read the rows."])
    end
end)

function GRA:ShowImportCSVFrame()
    importCSVFrame:ClearAllPoints()
    importCSVFrame:SetPoint("CENTER")
    resultText:SetText(L["Click \"Check\" to read the rows."])
    parsedRows = nil
    HideConfirm()
    importBtn:SetEnabled(false)
    importCSVFrame:Show()
end

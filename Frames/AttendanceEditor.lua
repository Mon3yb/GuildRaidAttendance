local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L

function GRA:CreateAttendanceEditor(parent)
    -- create editor
    local attendanceEditor = CreateFrame("Frame", parent:GetName() .. "_AttendanceEditor", parent)
    parent.attendanceEditor = attendanceEditor
    attendanceEditor:Hide()
    
    -- init
    -- attendances: _G[GRA_R_RaidLogs] data
    -- changes: changed data
    -- rows: row buttons, used for highlighting and discarding changes
    attendanceEditor.attendances, attendanceEditor.changes, attendanceEditor.rows = {}, {}, {}
    -- attendanceEditor.dateString
    
    local tipText1 = attendanceEditor:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
    tipText1:SetPoint("TOPLEFT", 5, -8)
    tipText1:SetText(gra.colors.accent.s .. L["Double-click on the second column: "] .. gra.colors.grey.s .. L["Select attendance status."])
    local tipText2 = attendanceEditor:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
    tipText2:SetPoint("TOPLEFT", tipText1, "BOTTOMLEFT", 0, -3)
    tipText2:SetText(gra.colors.accent.s .. L["Click on the last column: "] .. gra.colors.grey.s .. L["Set notes (not available for alts)."])

    -- raid end time
    local raidStartTimeEditBox, raidEndTimeEditBox, rstConfirmBtn, retConfirmBtn = GRA:CreateRaidHoursEditBox(attendanceEditor,
    function(startTime)
        _G[GRA_R_RaidLogs][attendanceEditor.dateString]["startTime"] = GRA:DateToSeconds(attendanceEditor.dateString .. startTime, true)
        -- recalculate PRESENT/PARTIAL for the new raid hours, then update attendance sheet column
        GRA:UpdateAttendanceStatus(attendanceEditor.dateString)
        attendanceEditor:RefreshStatusLabels()
        GRA:FireEvent("GRA_RH_UPDATE", attendanceEditor.dateString)
    end, function(endTime)
        if GRA:GetRaidStartTime(attendanceEditor.dateString) > endTime then
            _G[GRA_R_RaidLogs][attendanceEditor.dateString]["endTime"] = GRA:DateToSeconds((attendanceEditor.dateString + 1) .. endTime, true)
        else
            _G[GRA_R_RaidLogs][attendanceEditor.dateString]["endTime"] = GRA:DateToSeconds(attendanceEditor.dateString .. endTime, true)
        end
    
        -- recalculate PRESENT/PARTIAL for the new raid hours, then update attendance sheet column
        GRA:UpdateAttendanceStatus(attendanceEditor.dateString)
        attendanceEditor:RefreshStatusLabels()
        GRA:FireEvent("GRA_RH_UPDATE", attendanceEditor.dateString)
    end)

    attendanceEditor.raidStartTimeEditBox = raidStartTimeEditBox
    attendanceEditor.raidEndTimeEditBox = raidEndTimeEditBox
    
    raidEndTimeEditBox:SetWidth(70)
    raidEndTimeEditBox:SetPoint("TOPRIGHT", attendanceEditor, -5, -11)
    retConfirmBtn:ClearAllPoints()
    retConfirmBtn:SetPoint("RIGHT")
    
    -- raid start time
    raidStartTimeEditBox:SetWidth(70)
    raidStartTimeEditBox:SetPoint("RIGHT", raidEndTimeEditBox, "LEFT", -5, 0)
    rstConfirmBtn:ClearAllPoints()
    rstConfirmBtn:SetPoint("RIGHT")
    
    local raidHours = attendanceEditor:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
    raidHours:SetPoint("RIGHT", raidStartTimeEditBox, "LEFT", -3, 0)
    raidHours:SetText(gra.colors.accent.s .. L["Raid Hours"] .. ": ")

    -- the tips stop before "Raid Hours" (the game font is wider than the old one)
    local function FitTips()
        local left, right = tipText1:GetLeft(), raidHours:GetLeft()
        if not (left and right) then return end
        for _, tip in ipairs({tipText1, tipText2}) do
            tip:SetWordWrap(false)
            tip:SetJustifyH("LEFT")
            tip:SetWidth(math.max(right - left - 8, 10))
        end
    end
    attendanceEditor:HookScript("OnShow", FitTips)
    attendanceEditor:HookScript("OnSizeChanged", FitTips)
    
    local scroll = GRA:CreateScrollFrame(attendanceEditor, -41)
    GRA:StylizeFrame(scroll, {0, 0, 0, 0})
    scroll:SetScrollStep(19)

    -- rows are pooled (REVIEW.md M22): scroll:Reset() puts them back, rowPool:Acquire() reuses them.
    -- Their scripts are set once and read row.name and attendanceEditor.dateString when they run.
    attendanceEditor.rowPool = scroll:CreatePool(function(content)
        local row = GRA:CreateRow_AttendanceEditor(content, attendanceEditor:GetWidth())
        -- raid start/end of the day shown, for the "Late" / "Left early" label
        row.GetRaidTimes = function()
            local d = attendanceEditor.dateString
            if not (d and _G[GRA_R_RaidLogs][d]) then return end
            return select(2, GRA:GetRaidStartTime(d)), select(2, GRA:GetRaidEndTime(d))
        end

        -- set attendance
        row.attendanceGrid:SetScript("OnDoubleClick", function()
            local items = {
                {
                    ["text"] = L["Present"],
                    ["color"] = "green",
                    ["onClick"] = function()
                        row:SetRowInfo("PRESENT", row.note, row.joinTime or select(2, GRA:GetRaidStartTime(attendanceEditor.dateString)), row.leaveTime or select(2, GRA:GetRaidEndTime(attendanceEditor.dateString)), false)
                        attendanceEditor:CheckChanges(row)
                    end
                },
                {
                    ["text"] = L["Sit Out"],
                    ["color"] = "blue",
                    ["onClick"] = function()
                        row:SetRowInfo("PRESENT", row.note, row.joinTime or select(2, GRA:GetRaidStartTime(attendanceEditor.dateString)), row.leaveTime or select(2, GRA:GetRaidEndTime(attendanceEditor.dateString)), true)
                        attendanceEditor:CheckChanges(row)
                    end
                },
                {
                    ["text"] = L["Absent"],
                    ["color"] = "red",
                    ["onClick"] = function()
                        row:SetRowInfo("ABSENT", row.note)
                        attendanceEditor:CheckChanges(row)
                    end
                },
                {
                    ["text"] = L["On Leave"],
                    ["color"] = "magenta",
                    ["onClick"] = function()
                        row:SetRowInfo("ONLEAVE", row.note)
                        attendanceEditor:CheckChanges(row)
                    end
                },
                {
                    ["text"] = L["Ignored"],
                    ["color"] = "yellow",
                    ["onClick"] = function()
                        row:SetRowInfo("IGNORED")
                        attendanceEditor:CheckChanges(row)
                    end
                },
            }
            local selector = GRA:CreatePopupSelector(row.attendanceGrid, 60, items)
            selector:SetPoint("TOPLEFT")
        end)

        -- joinTime
        row.joinTimeEditBox:SetScript("OnTextChanged", function(self, userInput)
            if not userInput then return end
            if row.attendance == "PRESENT" then
                local h, m = string.split(":", self:GetText())
                h, m = tonumber(h), tonumber(m)
                if h and m and h >= 0 and h <= 23 and m >= 0 and m <= 59 then
                    self:SetTextColor(1, 1, 1, 1)
                    local joinTime = string.format("%02d", h) .. ":" .. string.format("%02d", m)
                    -- convert to seconds, update joinTime
                    row.joinTime = GRA:DateToSeconds(attendanceEditor.dateString..joinTime, true)
                else
                    self:SetTextColor(1, .12, .12, 1)
                    row.joinTime = nil
                end
                row:UpdateStatusLabel()
                attendanceEditor:CheckChanges(row)
            end
        end)

        -- leaveTime
        row.leaveTimeEditBox:SetScript("OnTextChanged", function(self, userInput)
            if not userInput then return end
            if row.attendance == "PRESENT" then
                local h, m = string.split(":", self:GetText())
                h, m = tonumber(h), tonumber(m)
                if h and m and h >= 0 and h <= 23 and m >= 0 and m <= 59 then
                    self:SetTextColor(1, 1, 1, 1)
                    local leaveTime = string.format("%02d", h) .. ":" .. string.format("%02d", m)
                    local joinTime = row.joinTime and GRA:SecondsToTime(row.joinTime) or GRA:GetRaidStartTime(attendanceEditor.dateString)
                    -- convert to seconds, update leaveTime
                    if joinTime > leaveTime then
                        row.leaveTime = GRA:DateToSeconds((attendanceEditor.dateString+1)..leaveTime, true)
                    else
                        row.leaveTime = GRA:DateToSeconds(attendanceEditor.dateString..leaveTime, true)
                    end
                else
                    self:SetTextColor(1, .12, .12, 1)
                    row.leaveTime = nil
                end
                row:UpdateStatusLabel()
                attendanceEditor:CheckChanges(row)
            end
        end)

        row.noteEditBox:SetScript("OnTextChanged", function(self, userInput)
            if not userInput then return end
            row.note = self:GetText()
            if row.note == "" then row.note = nil end
            attendanceEditor:CheckChanges(row)
        end)

        return row
    end, function(row)
        row.joinTimeEditBox:ClearFocus()
        row.leaveTimeEditBox:ClearFocus()
        row.noteEditBox:ClearFocus()
        row:SetChanged(false)
        if attendanceEditor.rows[row.name] == row then
            attendanceEditor.rows[row.name] = nil
        end
        row.name = nil
    end)

    attendanceEditor.saveBtn = GRA:CreateButton(attendanceEditor, L["Save All Changes"], "green", {115, 20})
    attendanceEditor.saveBtn:SetScript("OnClick", function()
        if attendanceEditor:SaveChanges() then
            attendanceEditor:Sort()
        end
    end)

    attendanceEditor.discardBtn = GRA:CreateButton(attendanceEditor, L["Discard All Changes"], "red", {115, 20})
    attendanceEditor.discardBtn:SetScript("OnClick", function()
        attendanceEditor:DiscardChanges()
    end)

    -- functions
    function attendanceEditor:CheckAttendances()
        wipe(attendanceEditor.attendances)
        local d = attendanceEditor.dateString

        for n, _ in pairs(_G[GRA_R_Roster]) do
            if _G[GRA_R_RaidLogs][d]["attendances"][n] then -- present/absent/partial/onleave
                if _G[GRA_R_RaidLogs][d]["attendances"][n][3] then -- present/partial -> present
                    local isSitOut
                    if _G[GRA_R_RaidLogs][d]["attendances"][n][5] then isSitOut = true else isSitOut = false end
                    attendanceEditor.attendances[n] = {"PRESENT", _G[GRA_R_RaidLogs][d]["attendances"][n][2], _G[GRA_R_RaidLogs][d]["attendances"][n][3], _G[GRA_R_RaidLogs][d]["attendances"][n][4] or select(2, GRA:GetRaidEndTime(d)), isSitOut}
                else -- absent/onleave
                    attendanceEditor.attendances[n] = {_G[GRA_R_RaidLogs][d]["attendances"][n][1], _G[GRA_R_RaidLogs][d]["attendances"][n][2]}
                end
            elseif not GRA:IsFormerMember(n) then -- ignored (former members only appear in logs they are in)
                attendanceEditor.attendances[n] = {"IGNORED"}
            end
        end
    end

    -- check and save to changes(table)
    function attendanceEditor:CheckChanges(row)
        local changed = false
        local name = row.name
        -- attendance/note/joinTime changed
        if row.attendance ~= attendanceEditor.attendances[name][1] or row.note ~= attendanceEditor.attendances[name][2] or row.joinTime ~= attendanceEditor.attendances[name][3] or row.leaveTime ~= attendanceEditor.attendances[name][4] or row.isSitOut ~= attendanceEditor.attendances[name][5] then 
            if not attendanceEditor.changes[name] then attendanceEditor.changes[name] = {} end
            attendanceEditor.changes[name][1] = row.attendance
            attendanceEditor.changes[name][2] = row.note
            attendanceEditor.changes[name][3] = row.joinTime
            attendanceEditor.changes[name][4] = row.leaveTime
            attendanceEditor.changes[name][5] = row.isSitOut
            changed = true
        else
            attendanceEditor.changes[name] = nil
            changed = false
        end

        row:SetChanged(changed)
        attendanceEditor:UpdateSaveButton()
        -- texplore(attendanceEditor.changes)
    end

    -- scroll to a member's row and flash it (double-click on the sheet)
    function attendanceEditor:FocusMember(name)
        local row = name and attendanceEditor.rows[name]
        if not row then return end
        if not row.focusTex then
            row.focusTex = row:CreateTexture(nil, "OVERLAY")
            row.focusTex:SetAllPoints(row)
            row.focusTex:SetColorTexture(1, .82, 0, .3)
            row.focusTex:Hide()
            local ag = row.focusTex:CreateAnimationGroup()
            local fade = ag:CreateAnimation("Alpha")
            fade:SetFromAlpha(1)
            fade:SetToAlpha(0)
            fade:SetStartDelay(1.5)
            fade:SetDuration(1)
            ag:SetScript("OnFinished", function() row.focusTex:Hide() end)
            row.focusAnim = ag
        end
        -- rows are placed by Sort(); positions are final on the next frame
        C_Timer.After(0.05, function()
            if attendanceEditor.rows[name] ~= row or not row:IsVisible() then return end
            local top, rowTop = scroll.content:GetTop(), row:GetTop()
            if top and rowTop then
                scroll:SetScrollClamped(top - rowTop - row:GetHeight() * 3) -- a few rows of context above
            end
            row.focusAnim:Stop()
            row.focusTex:SetAlpha(1)
            row.focusTex:Show()
            row.focusAnim:Play()
        end)
    end

    -- raid hours or late grace changed: re-label present rows ("Present" / "Late" / "Left early")
    function attendanceEditor:RefreshStatusLabels()
        for _, row in pairs(attendanceEditor.rows) do
            row:UpdateStatusLabel()
        end
    end

    function attendanceEditor:HasChanges()
        return next(attendanceEditor.changes) ~= nil
    end

    -- PRESENT rows need a valid join and leave time (REVIEW.md M20)
    function attendanceEditor:GetInvalidRows()
        local invalid = {}
        for n, row in pairs(attendanceEditor.rows) do
            if row.attendance == "PRESENT" and (not row.joinTime or not row.leaveTime) then
                table.insert(invalid, n)
            end
        end
        table.sort(invalid)
        return invalid
    end

    function attendanceEditor:UpdateSaveButton()
        attendanceEditor.saveBtn:SetEnabled(#attendanceEditor:GetInvalidRows() == 0)
    end

    -- sort & set point
    function attendanceEditor:Sort()
        local sorted ={}
        for n, row in pairs(attendanceEditor.rows) do
            local att
            if row.attendance == "PRESENT" then
                att = 1
            elseif row.attendance == "ONLEAVE" then
                att = 2
            elseif row.attendance == "ABSENT" then
                att = 3
            else -- IGNORED
                att = 4
            end
            local class = _G[GRA_R_Roster][n] and _G[GRA_R_Roster][n]["class"] -- nil if removed from the roster meanwhile
            table.insert(sorted, {n, att, row.isSitOut and 1 or 0, row.joinTime, row.leaveTime, class})
        end
        -- join/leave times can be nil (invalid input): those rows go last (REVIEW.md M20)
        table.sort(sorted, function(a, b)
            if a[2] ~= b[2] then
                return a[2] < b[2]
            elseif a[3] ~= b[3] then
                return a[3] < b[3]
            elseif a[4] ~= b[4] then -- earlier join first
                if a[4] == nil then return false elseif b[4] == nil then return true end
                return a[4] < b[4]
            elseif a[5] ~= b[5] then -- later leave first
                if a[5] == nil then return false elseif b[5] == nil then return true end
                return a[5] > b[5]
            elseif a[6] ~= b[6] then
                return (GRA:GetIndex(gra.CLASS_ORDER, a[6]) or 99) < (GRA:GetIndex(gra.CLASS_ORDER, b[6]) or 99)
            else
                return a[1] < b[1]
            end 
        end)
    
        local last
        for _, t in pairs(sorted) do
            attendanceEditor.rows[t[1]]:ClearAllPoints()
            if last then
                attendanceEditor.rows[t[1]]:SetPoint("TOP", last, "BOTTOM", 0, 1)
            else
                attendanceEditor.rows[t[1]]:SetPoint("TOP")
            end
            last = attendanceEditor.rows[t[1]]
        end
        -- rows are 20 high and overlap by 1 (REVIEW.md M23: no measuring)
        scroll:SetContentHeight(#sorted * 19 + 1)
        wipe(sorted)
    end

    -- returns true if the changes were saved
    function attendanceEditor:SaveChanges()
        if not attendanceEditor:HasChanges() then return end
        local d = attendanceEditor.dateString

        if not _G[GRA_R_RaidLogs][d] then -- the log was deleted or archived meanwhile
            attendanceEditor:DiscardChanges()
            return
        end

        -- validate all rows, not only the one edited last (REVIEW.md M20)
        local invalid = attendanceEditor:GetInvalidRows()
        if #invalid ~= 0 then
            attendanceEditor:UpdateSaveButton()
            GRA:Print(gra.colors.firebrick.s .. L["Not saved. Enter a valid join and leave time (HH:MM) for: %s"]:format(table.concat(invalid, ", ")))
            return
        end

        for n, t in pairs(attendanceEditor.changes) do
            if t[1] == "IGNORED" then -- delete
                _G[GRA_R_RaidLogs][d]["attendances"] = GRA:RemoveElementsByKeys(_G[GRA_R_RaidLogs][d]["attendances"], {n})
            elseif t[1] == "PRESENT" then -- PRESENT
                if t[5] then
                    _G[GRA_R_RaidLogs][d]["attendances"][n] = {GRA:CheckAttendanceStatus(t[3], select(2, GRA:GetRaidStartTime(d)), t[4], select(2, GRA:GetRaidEndTime(d))), t[2], t[3], t[4], true}
                else
                    _G[GRA_R_RaidLogs][d]["attendances"][n] = {GRA:CheckAttendanceStatus(t[3], select(2, GRA:GetRaidStartTime(d)), t[4], select(2, GRA:GetRaidEndTime(d))), t[2], t[3], t[4]}
                end
            else -- ABSENT, ONLEAVE
                if t[2] then
                    _G[GRA_R_RaidLogs][d]["attendances"][n] = {t[1], t[2]}
                else
                    _G[GRA_R_RaidLogs][d]["attendances"][n] = {t[1]}
                end
            end
    
            local row = attendanceEditor.rows[n]
            if row then
                row.joinTimeEditBox:ClearFocus()
                row.leaveTimeEditBox:ClearFocus()
                row.noteEditBox:ClearFocus()
                row:SetChanged(false)
            end
        end
    
        wipe(attendanceEditor.changes)
        GRA:Print(L["Saved all attendance changes on %s."]:format(GRA:FormatDate(d)))
        -- re-check attendances
        attendanceEditor:CheckAttendances()
        -- update attendance sheet & raid logs (the raid logs frame rebuilds this editor if it shows this day)
        GRA:FireEvent("GRA_RAIDLOGS", d)
        -- rows of other members may be outdated if a refresh was skipped while there were unsaved changes
        if attendanceEditor.stale and attendanceEditor.dateString == d then
            GRA:ShowAttendanceEditor(attendanceEditor:GetParent(), d)
        end
        return true
    end
    
    function attendanceEditor:DiscardChanges()
        if not attendanceEditor:HasChanges() then return end
        for n, _ in pairs(attendanceEditor.changes) do
            local row, t = attendanceEditor.rows[n], attendanceEditor.attendances[n]
            if row then
                if t and _G[GRA_R_Roster][n] then -- SetRowInfo reads the roster entry
                    row:SetRowInfo(t[1], t[2], t[3], t[4], t[5])
                end
                row.joinTimeEditBox:ClearFocus()
                row.leaveTimeEditBox:ClearFocus()
                row.noteEditBox:ClearFocus()
                row:SetChanged(false)
            end
        end
    
        wipe(attendanceEditor.changes)
        attendanceEditor:UpdateSaveButton()
        GRA:Print(L["Discarded all attendance changes on %s."]:format(GRA:FormatDate(attendanceEditor.dateString)))
        -- show the current data if a refresh was skipped while there were unsaved changes
        if attendanceEditor.stale and _G[GRA_R_RaidLogs][attendanceEditor.dateString] then
            GRA:ShowAttendanceEditor(attendanceEditor:GetParent(), attendanceEditor.dateString)
        end
    end

    return attendanceEditor
end

function GRA:ShowAttendanceEditor(parent, d, readOnly) -- TODO: readOnly
    if not parent.attendanceEditor then GRA:CreateAttendanceEditor(parent) end
    local editor = parent.attendanceEditor

    -- unsaved changes (REVIEW.md H6): they belong to editor.dateString, so that day stays in the
    -- editor until they are saved or discarded, and an editor with unsaved changes is never rebuilt
    if editor:HasChanges() then
        local editedDate = editor.dateString
        if not _G[GRA_R_RaidLogs][editedDate] then
            -- the edited log was deleted or archived: nothing left to save them into
            editor:DiscardChanges()
        elseif editedDate == d then
            -- refresh of the same day (tracking, raid hours, roster): keep the unsaved rows on screen
            editor.stale = true
            if not editor.raidStartTimeEditBox:HasFocus() then
                editor.raidStartTimeEditBox:SetText((GRA:GetRaidStartTime(d)))
            end
            if not editor.raidEndTimeEditBox:HasFocus() then
                editor.raidEndTimeEditBox:SetText((GRA:GetRaidEndTime(d)))
            end
            editor:Show()
            return
        else
            -- another day was picked: ask, then discard
            local editedText = GRA:FormatDate(editedDate)
            local confirm = GRA:CreateConfirmPopup(editor, 220,
                gra.colors.firebrick.s .. L["Unsaved attendance changes on %s."]:format(editedText) .. "|r\n"
                .. L["Discard them and show %s?"]:format(GRA:FormatDate(d)),
                function()
                    editor.stale = nil -- rebuilt for the new day right below
                    editor:DiscardChanges()
                    GRA:ShowAttendanceEditor(parent, d, readOnly)
                end, true,
                function()
                    -- keep editing the edited day
                    if editor.onKeepEditing then editor.onKeepEditing(editedDate) end
                end)
            confirm:SetPoint("CENTER")
            editor:Show()
            return
        end
    end

    editor.stale = nil
    parent.attendanceEditor.dateString = d

    local raidStartTime, raidStartSeconds = GRA:GetRaidStartTime(d)
    local raidEndTime, raidEndSeconds = GRA:GetRaidEndTime(d)
    parent.attendanceEditor.raidStartTimeEditBox:SetText(raidStartTime)
    parent.attendanceEditor.raidEndTimeEditBox:SetText(raidEndTime)

    parent.attendanceEditor.scrollFrame:Reset()
    wipe(parent.attendanceEditor.rows)

    -- check attendances from _G[GRA_R_RaidLogs][d]
    parent.attendanceEditor:CheckAttendances()
    for n, t in pairs(parent.attendanceEditor.attendances) do
        local row = parent.attendanceEditor.rowPool:Acquire()
        row:SetWidth(parent.attendanceEditor.scrollFrame:GetWidth())
        row:SetName(n)
        row:SetRowInfo(t[1], t[2], t[3], t[4], t[5])
        parent.attendanceEditor.scrollFrame:SetWidgetAutoWidth(row)
        parent.attendanceEditor.rows[n] = row
    end

    parent.attendanceEditor:Sort()
    parent.attendanceEditor:UpdateSaveButton()
    parent.attendanceEditor:Show()
end
local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L

local raidLogsArchiveFrame
local raidDates

-- selected dates (that still have a log) which the archive already has
local function GetConflicts(archiveTo)
    local conflicts = {}
    local archive = archiveTo and _G[GRA_R_Archived][archiveTo]
    if not archive then return conflicts end
    for _, d in ipairs(raidDates or {}) do
        if _G[GRA_R_RaidLogs][d] and archive[d] then
            table.insert(conflicts, d)
        end
    end
    table.sort(conflicts)
    return conflicts
end

-- "11/19/26, 11/26/26 and 2 more"
local function FormatDates(dates)
    local shown = {}
    for i = 1, math.min(#dates, 3) do
        shown[i] = GRA:FormatDate(dates[i])
    end
    local text = table.concat(shown, ", ")
    if #dates > 3 then
        text = text .. " " .. L["and %d more"]:format(#dates - 3)
    end
    return text
end

-- frame height: edit box row (new archive) and the warning line take extra space
local function Layout()
    local h = raidLogsArchiveFrame.archiveToEditBox:IsShown() and 115 or 90
    if raidLogsArchiveFrame.warning:IsShown() then
        h = h + raidLogsArchiveFrame.warning:GetStringHeight() + 6
    end
    raidLogsArchiveFrame:SetHeight(h)
end

-- a red line above the Archive button explains why it is disabled (nil = hide it)
local function SetWarning(text)
    if text then
        raidLogsArchiveFrame.warning:SetText(text)
        raidLogsArchiveFrame.warning:Show()
    else
        raidLogsArchiveFrame.warning:Hide()
    end
    Layout()
end

-- archive button status
local function CheckChanges()
    if raidLogsArchiveFrame.archiveToDropdown.selected == L["New Archive"] then
        local archiveTo = raidLogsArchiveFrame.archiveToEditBox:GetText()
        if archiveTo ~= "" and _G[GRA_R_Archived][archiveTo] then
            raidLogsArchiveFrame.archiveBtn:SetEnabled(false)
            SetWarning(L["An archive named %s already exists. Pick it in the list above or choose another name."]:format(archiveTo))
        elseif archiveTo ~= "" and archiveTo ~= L["New Archive"] then
            raidLogsArchiveFrame.archiveBtn:SetEnabled(true)
            SetWarning(nil)
        else
            raidLogsArchiveFrame.archiveBtn:SetEnabled(false)
            SetWarning(nil)
        end
    else
        local archiveTo = raidLogsArchiveFrame.archiveToDropdown.selected
        local conflicts = GetConflicts(archiveTo)
        if #conflicts ~= 0 then
            raidLogsArchiveFrame.archiveBtn:SetEnabled(false)
            SetWarning(L["%s already has the logs of %s. Deselect them or pick another archive."]:format(archiveTo, FormatDates(conflicts)))
        else
            raidLogsArchiveFrame.archiveBtn:SetEnabled(true)
            SetWarning(nil)
        end
    end
end

local function CreateRaidLogsArchiveFrame(parent)
    raidLogsArchiveFrame = CreateFrame("Frame", "GRA_RaidLogsArchiveFrame", parent, "BackdropTemplate")
	GRA:StylizeFrame(raidLogsArchiveFrame)
	raidLogsArchiveFrame:EnableMouse(true)
	raidLogsArchiveFrame:SetFrameStrata("DIALOG")
    raidLogsArchiveFrame:SetSize(170,115)
    
    local closeBtn = GRA:CreateButton(raidLogsArchiveFrame, "×", "red", {16, 16}, "GRA_FONT_BUTTON")
    closeBtn:SetPoint("TOPRIGHT", -5, -5)
    closeBtn:SetScript("OnClick", function() raidLogsArchiveFrame:Hide() end)

    -- archive to
	local archiveToSection = raidLogsArchiveFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
	archiveToSection:SetText(gra.colors.accent.s ..L["Archive To"].."|r")
	archiveToSection:SetPoint("TOPLEFT", 5, -20)
    GRA:CreateSeparator(raidLogsArchiveFrame, archiveToSection)
    
    -- dropdown
    local archiveToDropdown = GRA:CreateDropDownMenu(raidLogsArchiveFrame, 160)
    raidLogsArchiveFrame.archiveToDropdown = archiveToDropdown
    archiveToDropdown:SetPoint("TOPLEFT", 5, -40)

    -- editbox
    local archiveToEditBox = GRA:CreateEditBox(raidLogsArchiveFrame, raidLogsArchiveFrame:GetWidth()-10, 20, false, "GRA_FONT_SMALL")
    raidLogsArchiveFrame.archiveToEditBox = archiveToEditBox
	archiveToEditBox:SetPoint("TOPLEFT", archiveToDropdown, "BOTTOMLEFT", 0, -5)
    archiveToEditBox:SetPoint("RIGHT", archiveToDropdown)
    archiveToEditBox:SetScript("OnShow", function()
        if raidLogsArchiveFrame.warning then Layout() end
    end)
    archiveToEditBox:SetScript("OnHide", function()
        if raidLogsArchiveFrame.warning then Layout() end
    end)
    archiveToEditBox:SetScript("OnTextChanged", function()
        CheckChanges()
    end)

    -- archive button
    local archiveBtn = GRA:CreateButton(raidLogsArchiveFrame, L["Archive"], "green", {raidLogsArchiveFrame:GetWidth()-10, 20})
	raidLogsArchiveFrame.archiveBtn = archiveBtn
	archiveBtn:SetPoint("BOTTOM", 0, 5)
	archiveBtn:SetEnabled(false)

    -- why the button is disabled (existing name, dates the archive already has)
    local warning = raidLogsArchiveFrame:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
    raidLogsArchiveFrame.warning = warning
    warning:SetTextColor(1, .19, .19, 1)
    warning:SetJustifyH("LEFT")
    warning:SetWordWrap(true)
    warning:SetPoint("BOTTOMLEFT", archiveBtn, "TOPLEFT", 0, 4)
    warning:SetPoint("BOTTOMRIGHT", archiveBtn, "TOPRIGHT", 0, 4)
    warning:Hide()
    -- all or nothing (REVIEW.md M19): check everything first, copy, then move. Selected dates whose log
    -- is gone (deleted, /gra testlogs clear) are skipped; a date the archive already has stops it all.
    archiveBtn:SetScript("OnClick", function()
        local archiveTo, isNew
        if raidLogsArchiveFrame.archiveToDropdown.selected == L["New Archive"] then
            archiveTo = archiveToEditBox:GetText()
            if archiveTo == "" or archiveTo == L["New Archive"] or _G[GRA_R_Archived][archiveTo] then return end
            isNew = true
        else
            archiveTo = raidLogsArchiveFrame.archiveToDropdown.selected
            if not archiveTo or not _G[GRA_R_Archived][archiveTo] then return end
        end

        local toMove, conflicts = {}, {}
        for _, d in ipairs(raidDates or {}) do
            if _G[GRA_R_RaidLogs][d] then
                table.insert(toMove, d)
                if not isNew and _G[GRA_R_Archived][archiveTo][d] then
                    table.insert(conflicts, d)
                end
            end
        end
        if #toMove == 0 then
            GRA:Print(L["Nothing archived: the selected raid logs no longer exist."])
            raidLogsArchiveFrame:Hide()
            return
        end
        if #conflicts ~= 0 then
            table.sort(conflicts)
            archiveBtn:SetEnabled(false)
            SetWarning(L["%s already has the logs of %s. Deselect them or pick another archive."]:format(archiveTo, FormatDates(conflicts)))
            return
        end

        -- copy first: an error here leaves the saved data as it was
        local copies = {}
        for _, d in ipairs(toMove) do
            copies[d] = GRA:Copy(_G[GRA_R_RaidLogs][d])
        end

        -- then move
        if isNew then _G[GRA_R_Archived][archiveTo] = {} end
        for d, t in pairs(copies) do
            _G[GRA_R_Archived][archiveTo][d] = t
            _G[GRA_R_RaidLogs][d] = nil
        end
        raidLogsArchiveFrame:Hide()
        GRA:FireEvent("GRA_LOGS_ACV", toMove, archiveTo)
    end)
end

function GRA:ShowRaidLogsArchiveFrame(parent, dates)
    if not raidLogsArchiveFrame then CreateRaidLogsArchiveFrame(parent) end

    raidLogsArchiveFrame:SetParent(parent)
    raidLogsArchiveFrame:ClearAllPoints()
    raidLogsArchiveFrame:SetPoint("BOTTOM", parent, "TOP", 0, 1)
    raidLogsArchiveFrame:Show()
    
    raidDates = dates
    
    local items = {
        {
            ["text"] = L["New Archive"],
            ["onClick"] = function()
                raidLogsArchiveFrame.archiveToEditBox:Show()
                CheckChanges()
            end,
        },
    }

    for archiveName, archiveTable in pairs(_G[GRA_R_Archived]) do
        tinsert(items, {
            ["text"] = archiveName,
            ["onClick"] = function()
                raidLogsArchiveFrame.archiveToEditBox:SetText("")
                raidLogsArchiveFrame.archiveToEditBox:Hide()
                CheckChanges()
            end,
        })
    end

    raidLogsArchiveFrame.archiveToDropdown:SetItems(items)
    raidLogsArchiveFrame.archiveToDropdown:SetSelected(L["New Archive"])
    raidLogsArchiveFrame.archiveToEditBox:Show()
    CheckChanges()

    if GRA_RaidLogsEditFrame then GRA_RaidLogsEditFrame:Hide() end

	return raidLogsArchiveFrame
end
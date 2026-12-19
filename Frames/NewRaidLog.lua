local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L
local LPP = LibStub:GetLibrary("LibPixelPerfect")

local newRaidLogFrame, datePicker, newBtn, cancelBtn, newLogDate

-- create an empty raid log for d ("YYYYMMDD") with the configured raid hours; members are added in the editor.
-- Also used by a double-click on an empty sheet cell.
function GRA:CreateRaidLog(d)
    if not d or _G[GRA_R_RaidLogs][d] then return false end
    _G[GRA_R_RaidLogs][d] = {["attendances"]={}, ["details"]={}, ["bosses"]={}}
    _G[GRA_R_RaidLogs][d]["startTime"] = select(2, GRA:GetRaidStartTime(d))
    _G[GRA_R_RaidLogs][d]["endTime"] = select(2, GRA:GetRaidEndTime(d))
    GRA:FireEvent("GRA_RAIDLOGS", d)
    GRA:Print(L["New raid log"] .. ": " .. GRA:FormatDate(d))
    return true
end

local function ValidateDate()
    if _G[GRA_R_RaidLogs][newLogDate] then -- exists
        newBtn:SetEnabled(false)
    else
        newBtn:SetEnabled(true)
    end
end

function GRA:NewRaidLog(parent)
    if not newRaidLogFrame then
        newRaidLogFrame = CreateFrame("Frame", "GRA_NewRaidLogFrame", parent, "BackdropTemplate")
        newRaidLogFrame:Hide()
        -- gra.newRaidLogFrame = newRaidLogFrame
        GRA:StylizeFrame(newRaidLogFrame)
        newRaidLogFrame:EnableMouse(true)
        newRaidLogFrame:SetFrameStrata("DIALOG")
        newRaidLogFrame:SetFrameLevel(1)
        newRaidLogFrame:SetSize(158, 20)

        datePicker = GRA:CreateDatePicker(newRaidLogFrame, 70, 20, function(d)
            newLogDate = tostring(d)
            ValidateDate()
        end)
        datePicker:SetPoint("LEFT")

        newBtn = GRA:CreateButton(newRaidLogFrame, L["Create"], "green", {45, 20})
        newBtn:SetPoint("LEFT", datePicker, "RIGHT", -1, 0)
        newBtn:SetScript("OnClick", function()
            newRaidLogFrame:Hide()
            GRA:CreateRaidLog(newLogDate) -- manually edit attendance later
        end)
        
        cancelBtn = GRA:CreateButton(newRaidLogFrame, L["Cancel"], "red", {45, 20})
        cancelBtn:SetPoint("LEFT", newBtn, "RIGHT", -1, 0)
        cancelBtn:SetScript("OnClick", function() newRaidLogFrame:Hide() end)

        newRaidLogFrame:SetScript("OnHide", function(self) self:Hide() end)
        newRaidLogFrame:SetScript("OnShow", function(self) 
            newLogDate = tostring(datePicker:GetDate())
            ValidateDate()
        end)
    end

    newRaidLogFrame:SetParent(parent)
    newRaidLogFrame:ClearAllPoints()
    newRaidLogFrame:SetPoint("BOTTOM", parent, "TOP", 0, 1)
    newRaidLogFrame:Show()
end
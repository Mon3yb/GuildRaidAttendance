local GRA, gra = unpack(select(2, ...))
local L = select(2, ...).L

local CLASS_ROLES = {
    ["DEATHKNIGHT"] = {"TANK", "DPS"},
    ["DEMONHUNTER"] = {"TANK", "DPS"},
    ["DRUID"] = {"TANK", "HEALER", "DPS"},
    ["EVOKER"] = {"HEALER", "DPS"},
    ["HUNTER"] = {"DPS"},
    ["MAGE"] = {"DPS"},
    ["MONK"] = {"TANK", "HEALER", "DPS"},
    ["PALADIN"] = {"TANK", "HEALER", "DPS"},
    ["PRIEST"] = {"HEALER", "DPS"},
    ["ROGUE"] = {"DPS"},
    ["SHAMAN"] = {"HEALER", "DPS"},
    ["WARLOCK"] = {"DPS"},
    ["WARRIOR"] = {"TANK", "DPS"},
}

----------------------------------------------------------------------------------
-- roster editor
----------------------------------------------------------------------------------
local rosterEditorFrame = GRA:CreateFrame(L["Roster Editor"], "GRA_RosterEditorFrame", gra.mainFrame, 190, gra.mainFrame:GetHeight())
gra.rosterEditorFrame = rosterEditorFrame
rosterEditorFrame:SetPoint("TOPLEFT", gra.mainFrame, "TOPRIGHT", 2, 0)
rosterEditorFrame.header.closeBtn:SetText("←")
local fontName = GRA_FONT_BUTTON:GetFont()
rosterEditorFrame.header.closeBtn:GetFontString():SetFont(fontName, 11)
rosterEditorFrame.header.closeBtn:SetScript("OnClick", function() rosterEditorFrame:Hide() gra.configFrame:Show() end)


local tip = CreateFrame("Frame", nil, rosterEditorFrame)
tip:SetSize(rosterEditorFrame:GetWidth()-10, 15)
tip:SetPoint("TOP", 0, -4)
tip:SetScript("OnEnter", function()
    GRA_Tooltip:SetOwner(rosterEditorFrame.header, "ANCHOR_TOPRIGHT", 0, 1)
    GRA_Tooltip:AddLine(L["Roster Editor"])
    GRA_Tooltip:AddLine(L["Double-Click: "] .. "|cffffffff" .. L["Edit fullname (must contain realm name)."])
    GRA_Tooltip:AddLine(L["Right-Click: "] .. "|cffffffff" .. L["Set main."])
    GRA_Tooltip:AddLine(L["Shift Right-Click: "] .. "|cffffffff" .. L["Set class"] .. ".")
    GRA_Tooltip:AddLine(L["Ctrl Right-Click: "] .. "|cffffffff" .. L["Rename to a guild member, or mark as left."])
    -- guild check status
    local state = gra.guildCheckState
    if state == "ok" then
        local n = 0
        for name in pairs(_G[GRA_R_Roster]) do
            if GRA:IsNotInGuild(name) then n = n + 1 end
        end
        GRA_Tooltip:AddLine(L["Guild check: "] .. "|cffffffff" .. L["%d member(s) not in the guild (marked with !)."]:format(n))
    elseif state == "offline" then
        GRA_Tooltip:AddLine(L["Guild check: "] .. "|cffffffff" .. L["off. Turn on \"Show Offline Members\" in the guild roster."])
    elseif state == "noguild" then
        GRA_Tooltip:AddLine(L["Guild check: "] .. "|cffffffff" .. L["off (not in a guild)."])
    else
        GRA_Tooltip:AddLine(L["Guild check: "] .. "|cffffffff" .. L["waiting for the guild roster."])
    end
    GRA_Tooltip:Show()
end)
tip:SetScript("OnLeave", function() GRA_Tooltip:Hide() end)

local rosterText = tip:CreateFontString(nil, "OVERLAY", "GRA_FONT_SMALL")
rosterText:SetText(gra.colors.chartreuse.s .. L["Hover for more information."])
rosterText:SetPoint("LEFT")

-- pending changes, keyed by the member's current (saved) name:
-- deleted[n] = grid; renamed[n] = {newName}; roleChanged[n] = {role, roleButtons};
-- mainChanged[n] = {main} ({} = becomes a main); classChanged[n] = {class};
-- leftChanged[n] = {["date"] = "YYYYMMDD", ["note"] = text} (mark as left) or false (undo)
local deleted, renamed, roleChanged, mainChanged, classChanged, leftChanged = {}, {}, {}, {}, {}, {}
local grids = {} -- [name] = grid
local scroll = GRA:CreateScrollFrame(rosterEditorFrame, -20, 55)
local LoadRoster

local function HasChanges()
    return (next(deleted) or next(renamed) or next(roleChanged) or next(mainChanged) or next(classChanged) or next(leftChanged)) and true or false
end

--------------------------------------------------
-- effective state (saved data plus pending changes)
--------------------------------------------------
local function DisplayName(n)
    return renamed[n] and renamed[n][1] or n
end

local function DisplayClass(n)
    if classChanged[n] then return classChanged[n][1] end
    return _G[GRA_R_Roster][n] and _G[GRA_R_Roster][n]["class"]
end

local function EffectiveMain(n)
    if mainChanged[n] then return mainChanged[n][1] end
    return _G[GRA_R_Roster][n] and _G[GRA_R_Roster][n]["altOf"]
end

local function EffectiveLeft(n)
    if leftChanged[n] ~= nil then return leftChanged[n] or nil end
    return _G[GRA_R_Roster][n] and _G[GRA_R_Roster][n]["left"]
end

-- members (not pending deletion) whose main is n
local function HasAlts(n)
    for x in pairs(_G[GRA_R_Roster]) do
        if x ~= n and not deleted[x] and EffectiveMain(x) == n then return true end
    end
    return false
end

-- not in the guild (H5 guild check), judged by the pending new name if there is one
local function IsFlagged(n)
    if not gra.guildMembers or EffectiveLeft(n) then return false end
    return not gra.guildMembers[GRA:GetFullName(DisplayName(n))]
end

local function ColoredName(n)
    return GRA:GetClassColoredName(DisplayName(n), DisplayClass(n))
end

--------------------------------------------------
-- rename checks (M8)
--------------------------------------------------
-- returns the normalised new name (name itself = no rename), or nil after printing why it's refused
local function CheckNewName(name, text)
    text = string.gsub(text or "", "%s", "")
    if text == "" or text == name then return name end
    if not string.match(text, "^[^%-]+%-.+$") then
        GRA:Print(L["Rename refused: use the full name with realm (Name-Realm)."])
        return
    end
    local newName = GRA:GetFullName(text)
    if newName == name then return name end
    local lower = string.lower(newName)
    -- an existing member (also refuses swaps and chains: their old names are still in the roster)
    for x in pairs(_G[GRA_R_Roster]) do
        if x ~= name and string.lower(GRA:GetFullName(x)) == lower then
            GRA:Print(L["Rename refused: %s is already in the roster."]:format(x))
            return
        end
    end
    -- the new name of another pending rename
    for x, t in pairs(renamed) do
        if x ~= name and string.lower(t[1]) == lower then
            GRA:Print(L["Rename refused: %s is already the new name of %s."]:format(t[1], x))
            return
        end
    end
    return newName
end

local function SetRename(name, newName)
    if newName == name then
        renamed[name] = nil
    else
        renamed[name] = {newName}
    end
    grids[name]:Refresh()
end

--------------------------------------------------
-- Discard
--------------------------------------------------
local function DiscardChanges()
    if gra.popupEditBox then gra.popupEditBox:Hide() end
    wipe(deleted)
    wipe(renamed)
    wipe(roleChanged)
    wipe(mainChanged)
    wipe(classChanged)
    wipe(leftChanged)
    for n, g in pairs(grids) do
        g:SetAlpha(1)
        for roleName, roleBtn in pairs(g.roles) do
            roleBtn:SetAlpha(roleName == _G[GRA_R_Roster][n]["role"] and 1 or .2)
        end
        g:Refresh()
    end
end

local discardBtn = GRA:CreateButton(rosterEditorFrame, L["Discard All Changes"], "red", {rosterEditorFrame:GetWidth()-10, 20})
discardBtn:SetPoint("BOTTOMLEFT", 5, 5)
discardBtn:SetScript("OnClick", function()
    DiscardChanges()
end)

--------------------------------------------------
-- Delete
--------------------------------------------------
local function Delete()
    local names = {}
    for n, g in pairs(deleted) do
        table.insert(names, n)
    end
    if #names == 0 then return end
    for d, t in pairs(_G[GRA_R_RaidLogs]) do
        -- delete
        t["attendances"] = GRA:RemoveElementsByKeys(t["attendances"], names)

        -- delete details
        for _, name in pairs(names) do
            -- GRA:Debug(name)
            -- 倒序删除！ details
            for i = #t["details"], 1, -1 do
                local detail = t["details"][i]
                -- if d == "20170824" then GRA:Debug(d .. ": (" .. i .. ") " .. detail[3]) end
                if detail[1] == "EP" or detail[1] == "PGP" or detail[1] == "PEP" or detail[1] == "DKP_A" or detail[1] == "DKP_P" then
                    GRA:Remove(detail[4], name)
                    if #detail[4] == 0 then
                        table.remove(t["details"], i)
                    end
                elseif detail[1] == "GP" or detail[1] == "DKP_C" then -- GP/DKP_C
                    if detail[4] == name then
                        -- just delete this entry
                        table.remove(t["details"], i)
                    end
                else -- LOOT
                    if detail[3] == name then
                        -- just delete this entry
                        table.remove(t["details"], i)
                    end
                end
            end
        end
    end

    -- check main-alt
    for n, t in pairs(_G[GRA_R_Roster]) do
        if t["altOf"] then
            if GRA:GetIndex(names, t["altOf"]) then -- main is deleted
                t["altOf"] = nil
            end
        end
    end

    _G[GRA_R_Roster] = GRA:RemoveElementsByKeys(_G[GRA_R_Roster], names)
end

--------------------------------------------------
-- Rename (H5): moves the roster entry, every log entry (archived logs included) and the alts' links
--------------------------------------------------
local function RenameInLog(log, map)
    -- attendance (two steps, so a new name never overwrites an entry that is moved itself)
    local atts = log["attendances"]
    if type(atts) == "table" then
        local moved = {}
        for oldName, newName in pairs(map) do
            if atts[oldName] then
                moved[newName] = atts[oldName]
                atts[oldName] = nil
            end
        end
        for newName, a in pairs(moved) do
            atts[newName] = a
        end
    end
    -- details
    if type(log["details"]) == "table" then
        for _, detail in pairs(log["details"]) do
            if detail[1] == "EP" or detail[1] == "PGP" or detail[1] == "PEP" or detail[1] == "DKP_A" or detail[1] == "DKP_P" then
                if type(detail[4]) == "table" then
                    for i, n in ipairs(detail[4]) do
                        if map[n] then detail[4][i] = map[n] end
                    end
                end
            elseif detail[1] == "GP" or detail[1] == "DKP_C" then -- GP/DKP_C
                if map[detail[4]] then detail[4] = map[detail[4]] end
            else -- LOOT
                if map[detail[3]] then detail[3] = map[detail[3]] end
            end
        end
    end
    -- boss kills: {[group] = {playerName, ...}}
    if type(log["bosses"]) == "table" then
        for _, boss in pairs(log["bosses"]) do
            if type(boss[7]) == "table" then
                for _, group in pairs(boss[7]) do
                    if type(group) == "table" then
                        for i, n in ipairs(group) do
                            if map[n] then group[i] = map[n] end
                        end
                    end
                end
            end
        end
    end
end

local function Rename()
    -- renamed[old fullname] = {new fullname}
    local map = {}
    for oldName, t in pairs(renamed) do
        if _G[GRA_R_Roster][oldName] then map[oldName] = t[1] end
    end
    if not next(map) then return end

    for _, log in pairs(_G[GRA_R_RaidLogs]) do
        RenameInLog(log, map)
    end
    for _, archive in pairs(_G[GRA_R_Archived] or {}) do
        if type(archive) == "table" then
            for d, log in pairs(archive) do
                if type(log) == "table" then RenameInLog(log, map) end
            end
        end
    end

    -- roster entries (two steps, as above)
    local entries = {}
    for oldName, newName in pairs(map) do
        entries[newName] = _G[GRA_R_Roster][oldName]
        _G[GRA_R_Roster][oldName] = nil
    end
    for newName, entry in pairs(entries) do
        _G[GRA_R_Roster][newName] = entry
    end
    -- alts of a renamed main follow it
    for _, t in pairs(_G[GRA_R_Roster]) do
        if t["altOf"] and map[t["altOf"]] then
            t["altOf"] = map[t["altOf"]]
        end
    end
end

--------------------------------------------------
-- Set role
--------------------------------------------------
local function SetRole()
    for n, t in pairs(roleChanged) do
        if _G[GRA_R_Roster][n] then _G[GRA_R_Roster][n]["role"] = t[1] end
    end
end

--------------------------------------------------
-- Set main
--------------------------------------------------
local function SetMain()
    for n, t in pairs(mainChanged) do
        if _G[GRA_R_Roster][n] then
            _G[GRA_R_Roster][n]["altOf"] = t[1] -- nil: becomes a main
        end
    end
end

-- M9: an alt's main must exist and be a main itself. Repairs chains and cycles (also old ones):
-- such a link is removed, the character becomes a main. Returns the names that were changed.
local function RepairMainAlt()
    local fixed = {}
    for n, t in pairs(_G[GRA_R_Roster]) do
        local main = t["altOf"]
        if main and (main == n or not _G[GRA_R_Roster][main] or _G[GRA_R_Roster][main]["altOf"]) then
            t["altOf"] = nil
            table.insert(fixed, GRA:GetClassColoredName(n))
        end
    end
    return fixed
end

--------------------------------------------------
-- Set class
--------------------------------------------------
local function SetClass()
    for n, t in pairs(classChanged) do
        if _G[GRA_R_Roster][n] then _G[GRA_R_Roster][n]["class"] = t[1] end
    end
end

--------------------------------------------------
-- Mark as left (H5): the entry and its history stay
--------------------------------------------------
local function SetLeft()
    for n, v in pairs(leftChanged) do
        if _G[GRA_R_Roster][n] then
            _G[GRA_R_Roster][n]["left"] = v and {["date"] = v["date"], ["note"] = v["note"]} or nil
        end
    end
end

--------------------------------------------------
-- Save
--------------------------------------------------
local function SaveChanges()
    if gra.popupEditBox then gra.popupEditBox:Hide() end
    if not HasChanges() then return end

    -- nothing is changed before the popup is accepted
    local deletedDetails, renamedDetails, roleChangedDetails, mainChangedDetails, classChangedDetails, leftDetails = {}, {}, {}, {}, {}, {}
    for n in pairs(deleted) do
        table.insert(deletedDetails, GRA:GetClassColoredName(n))
    end
    for n, t in pairs(renamed) do
        if not deleted[n] then
            table.insert(renamedDetails, ColoredName(n) .. "(" .. GRA:GetClassColoredName(n) .. ")")
        end
    end
    for n, t in pairs(roleChanged) do
        if not deleted[n] then
            table.insert(roleChangedDetails, ColoredName(n) .. GRA:GetRoleIconMarkup(t[1]))
        end
    end
    for n, t in pairs(mainChanged) do
        if not deleted[n] then
            table.insert(mainChangedDetails, ColoredName(n) .. "(" .. (t[1] and ColoredName(t[1]) or L["none"]) .. ")")
        end
    end
    for n, t in pairs(classChanged) do
        if not deleted[n] then
            table.insert(classChangedDetails, ColoredName(n))
        end
    end
    for n, v in pairs(leftChanged) do
        if not deleted[n] then
            table.insert(leftDetails, ColoredName(n) .. (v and "" or (" (" .. L["undone"] .. ")")))
        end
    end

    local confirm = GRA:CreateConfirmPopup(rosterEditorFrame, rosterEditorFrame:GetWidth()-10, gra.colors.firebrick.s .. L["Apply changes to roster?"] .. "|r\n" .. L["All related logs will be updated."], function()
        -- drop pending changes of deleted members, and main changes onto deleted members
        for n in pairs(deleted) do
            renamed[n], roleChanged[n], mainChanged[n], classChanged[n], leftChanged[n] = nil, nil, nil, nil, nil
        end
        for n, t in pairs(mainChanged) do
            if t[1] and deleted[t[1]] then mainChanged[n] = nil end
        end
        local mainAltChanged = next(mainChanged) and true or false

        -- delete first, rename last: every other change still uses the old names
        Delete()
        SetRole()
        SetMain()
        SetClass()
        SetLeft()
        Rename()
        local repaired = RepairMainAlt()
        GRA:UpdateMainAlt()

        -- show msg
        if #deletedDetails ~= 0 then
            GRA:Print(L["Deleted: "] .. GRA:TableToString(deletedDetails))
        end
        if #renamedDetails ~= 0 then
            GRA:Print(L["Renamed: "] .. GRA:TableToString(renamedDetails))
        end
        if #roleChangedDetails ~= 0 then
            GRA:Print(L["Primary Role Changed: "] .. GRA:TableToString(roleChangedDetails))
        end
        if #mainChangedDetails ~= 0 then
            GRA:Print(L["Main Changed: "] .. GRA:TableToString(mainChangedDetails))
        end
        if #classChangedDetails ~= 0 then
            GRA:Print(L["Class Changed: "] .. GRA:TableToString(classChangedDetails))
        end
        if #leftDetails ~= 0 then
            GRA:Print(L["Marked as left: "] .. GRA:TableToString(leftDetails))
        end
        if #repaired ~= 0 then
            GRA:Print(L["Alt link removed (its main is missing or an alt itself): "] .. GRA:TableToString(repaired))
        end

        wipe(deleted)
        wipe(renamed)
        wipe(roleChanged)
        wipe(mainChanged)
        wipe(classChanged)
        wipe(leftChanged)

        -- load and show
        LoadRoster()
        -- update sheet and log (rebuild the sheet first, then recalculate rates on the new rows)
        GRA:FireEvent("GRA_ROSTER")
        if mainAltChanged or #repaired ~= 0 then
            GRA:FireEvent("GRA_MAINALT")
        end
    end, true)
    confirm:SetPoint("LEFT", 5, 0)
end

local saveBtn = GRA:CreateButton(rosterEditorFrame, L["Save All Changes"], "green", {rosterEditorFrame:GetWidth()-10, 20})
saveBtn:SetPoint("BOTTOMLEFT", discardBtn, "TOPLEFT", 0, 5)
saveBtn:SetScript("OnClick", function()
    SaveChanges()
end)

--------------------------------------------------
-- menus
--------------------------------------------------
local function SortedNames()
    local sorted = {}
    for n in pairs(_G[GRA_R_Roster]) do table.insert(sorted, n) end
    table.sort(sorted, function(a, b) return DisplayName(a) < DisplayName(b) end)
    return sorted
end

-- "Alt of": only mains are offered (pending changes included), M9
local function ShowAltOfMenu(name)
    if HasAlts(name) then
        GRA:Print(L["%s has alts. Make them mains or set another main for them first."]:format(ColoredName(name)))
        return
    end
    local items = {}
    -- clear: cancels a pending main change, or makes a saved alt a main
    table.insert(items, {
        ["text"] = gra.colors.firebrick.s .. L["Clear"],
        ["onClick"] = function()
            if _G[GRA_R_Roster][name]["altOf"] then
                mainChanged[name] = {}
            else
                mainChanged[name] = nil
            end
            grids[name]:Refresh()
        end,
    })
    for _, x in ipairs(SortedNames()) do
        if x ~= name and not deleted[x] and not EffectiveMain(x) and not EffectiveLeft(x) then
            table.insert(items, {
                ["text"] = ColoredName(x),
                ["highlight"] = EffectiveMain(name) == x,
                ["onClick"] = function()
                    if _G[GRA_R_Roster][name]["altOf"] == x then
                        mainChanged[name] = nil
                    else
                        mainChanged[name] = {x}
                    end
                    grids[name]:Refresh()
                end,
            })
        end
    end
    GRA:ShowContextMenu(rosterEditorFrame, 120, L["Alt of"], 10, items)
end

-- rename a flagged member to a guild member who isn't in the roster yet (same class)
local function ShowGuildRenameMenu(name)
    if not gra.guildMembers then
        GRA:Print(L["The guild roster isn't loaded yet."])
        return
    end
    local class = DisplayClass(name)
    local taken = {}
    for x in pairs(_G[GRA_R_Roster]) do taken[string.lower(GRA:GetFullName(x))] = true end
    for _, t in pairs(renamed) do taken[string.lower(t[1])] = true end
    local list = {}
    for guildName, guildClass in pairs(gra.guildMembers) do
        if not taken[string.lower(guildName)] and (not class or guildClass == true or guildClass == class) then
            table.insert(list, guildName)
        end
    end
    if #list == 0 then
        GRA:Print(L["No guild member of this class is missing from the roster."])
        return
    end
    table.sort(list)
    local items = {}
    for _, guildName in ipairs(list) do
        local guildClass = gra.guildMembers[guildName]
        table.insert(items, {
            ["text"] = GRA:GetClassColoredName(guildName, guildClass ~= true and guildClass or class),
            ["onClick"] = function()
                local newName = CheckNewName(name, guildName)
                if newName then SetRename(name, newName) end
            end,
        })
    end
    GRA:ShowContextMenu(rosterEditorFrame, 140, L["Rename to"], 12, items)
end

local function MarkAsLeft(name)
    local g = grids[name]
    local p = GRA:CreatePopupEditBox(g, g:GetWidth(), g:GetHeight(), function(text)
        leftChanged[name] = {["date"] = GRA:Date(), ["note"] = (text and text ~= "") and text or nil}
        g:Refresh()
    end)
    p:SetText(L["Left the guild"])
    p:SetPoint("LEFT")
    p.editBox:SetFocus()
    p.editBox:HighlightText()
    GRA:Print(L["Mark %s as left: enter a note and press Enter."]:format(ColoredName(name)))
end

-- members flagged by the guild check, former members, or Ctrl Right-Click
local function ShowMemberMenu(name)
    local items = {}
    if EffectiveLeft(name) then
        table.insert(items, {
            ["text"] = L["Undo mark as left"],
            ["onClick"] = function()
                if _G[GRA_R_Roster][name]["left"] then
                    leftChanged[name] = false
                else
                    leftChanged[name] = nil
                end
                grids[name]:Refresh()
            end,
        })
    else
        if gra.guildMembers then
            table.insert(items, {
                ["text"] = L["Rename to guild member"] .. "...",
                ["onClick"] = function() ShowGuildRenameMenu(name) end,
            })
        end
        table.insert(items, {
            ["text"] = L["Mark as left"] .. "...",
            ["onClick"] = function() MarkAsLeft(name) end,
        })
    end
    table.insert(items, {
        ["text"] = L["Alt of"] .. "...",
        ["onClick"] = function() ShowAltOfMenu(name) end,
    })
    GRA:ShowContextMenu(rosterEditorFrame, 140, ColoredName(name), nil, items)
end

--------------------------------------------------
-- grid
--------------------------------------------------
local function CreatePlayerGrid(name)
    -- local g = CreateFrame("Frame", nil, rosterEditorFrame.scrollFrame.content)
    local g = CreateFrame("Button", nil, rosterEditorFrame.scrollFrame.content, "BackdropTemplate")
    GRA:StylizeFrame(g)
    g:SetSize(rosterEditorFrame:GetWidth()-15, 20)
    g:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    grids[name] = g

    local s = g:CreateFontString(nil, "OVERLAY", "GRA_FONT_TEXT")
    g.s = s
    s:SetWordWrap(false)
    s:SetJustifyH("LEFT")
    s:SetPoint("LEFT", 5, 0)
    s:SetPoint("RIGHT", -25, 0)

    local b = GRA:CreateButton(g, "×", nil, {20, 20}, "GRA_FONT_BUTTON")
    g.b = b
    b:SetPoint("RIGHT")
    b:SetScript("OnClick", function()
        if not deleted[name] then
            deleted[name] = g
            g:SetAlpha(.35)
        else
            deleted[name] = nil
            g:SetAlpha(1)
        end
        g:Refresh()
    end)

    g.roles = {}
    local roles = CLASS_ROLES[_G[GRA_R_Roster][name]["class"]] or {"TANK", "HEALER", "DPS"} -- unknown/new class
    for i = #roles, 1, -1 do
        g.roles[roles[i]] = GRA:CreateButton(g, "", "none", {16, 16})
        g.roles[roles[i]]:SetAlpha(.2)
        GRA:SetRoleIcon(g.roles[roles[i]], roles[i])
        g.roles[roles[i]]:SetScript("OnClick", function()
            for roleName, roleBtn in pairs(g.roles) do
                if roleName ~= roles[i] then
                    roleBtn:SetAlpha(.2)
                else
                    roleBtn:SetAlpha(1)
                    if _G[GRA_R_Roster][name]["role"] == roleName then
                        roleChanged[name] = nil
                    else
                        roleChanged[name] = {roleName, g.roles}
                    end
                end
            end
            g:Refresh()
        end)

        if roles[i + 1] then
            g.roles[roles[i]]:SetPoint("RIGHT", g.roles[roles[i + 1]], "LEFT", 1, 0)
        else
            g.roles[roles[i]]:SetPoint("RIGHT", b, "LEFT", -1, 0)
        end
    end

    -- no role, set to "DPS"
    if not _G[GRA_R_Roster][name]["role"] then
        _G[GRA_R_Roster][name]["role"] = "DPS"
        g.roles["DPS"]:SetAlpha(1)
    else
        local rb = g.roles[_G[GRA_R_Roster][name]["role"]] or g.roles["DPS"]
        if rb then rb:SetAlpha(1) end
    end

    g:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" then return end
        if g:GetAlpha() ~= 1 then return end -- pending deletion
        if IsShiftKeyDown() then
            local items = {}
            for _, class in ipairs(gra.CLASS_ORDER) do
                table.insert(items, {
                    ["text"] = GRA:GetClassColoredName(GRA:GetLocalizedClassName(class), class),
                    ["onClick"] = function()
                        if class ~= _G[GRA_R_Roster][name]["class"] then
                            classChanged[name] = {class}
                        else
                            classChanged[name] = nil
                        end
                        g:Refresh()
                    end,
                    ["highlight"] = class == DisplayClass(name),
                })
            end
            GRA:ShowContextMenu(rosterEditorFrame, 100, L["Set class"], 12, items)
        elseif IsControlKeyDown() or IsFlagged(name) or EffectiveLeft(name) then
            ShowMemberMenu(name)
        else
            ShowAltOfMenu(name)
        end
    end)

    g:SetScript("OnDoubleClick", function(self, button)
        if button ~= "LeftButton" then return end
        if g:GetAlpha() ~= 1 then return end
        local p = GRA:CreatePopupEditBox(g, g:GetWidth(), g:GetHeight(), function(text)
            local newName = CheckNewName(name, text)
            if newName then SetRename(name, newName) end
        end)
        p:SetText(DisplayName(name))
        p:SetPoint("LEFT")
        p.editBox:SetCursorPosition(0)
    end)

    -- tooltip for flagged and former members
    g:SetScript("OnEnter", function(self)
        local left = EffectiveLeft(name)
        local flagged = IsFlagged(name)
        if not left and not flagged and not renamed[name] then return end
        GRA_Tooltip:SetOwner(self, "ANCHOR_RIGHT", 1, 0)
        GRA_Tooltip:AddLine(ColoredName(name))
        if renamed[name] then
            GRA_Tooltip:AddLine(L["Renamed from %s (not saved yet)."]:format(name), 1, 1, 1)
        end
        if left then
            local d = left["date"] and GRA:FormatDate(left["date"]) or "?"
            GRA_Tooltip:AddLine(L["Former member, left on %s."]:format(d), .6, .6, .6)
            if left["note"] then GRA_Tooltip:AddLine(left["note"], 1, 1, 1, true) end
        elseif flagged then
            GRA_Tooltip:AddLine(L["Not in guild: renamed, transferred or left."], 1, .5, 0)
            GRA_Tooltip:AddLine(L["Right-Click: "] .. "|cffffffff" .. L["Rename to a guild member, or mark as left."])
        end
        GRA_Tooltip:Show()
    end)
    g:SetScript("OnLeave", function() GRA_Tooltip:Hide() end)

    function g:Highlight()
        b:SetBackdropBorderColor(1, 0, 0, 1)
        g:SetBackdropBorderColor(1, 0, 0, 1)
    end

    function g:Unhighlight()
        b:SetBackdropBorderColor(0, 0, 0, 1)
        g:SetBackdropBorderColor(0, 0, 0, 1)
    end

    -- label and border from saved data plus pending changes
    function g:Refresh()
        local text
        if EffectiveLeft(name) then
            text = "|cff909090" .. GRA:GetShortName(DisplayName(name)) .. " (" .. L["left"] .. ")|r"
        else
            text = ColoredName(name)
            if EffectiveMain(name) then
                text = text .. gra.colors.grey.s .. " (" .. L["alt"] .. ")|r"
            end
            if IsFlagged(name) then
                text = text .. " |cffff8000!|r"
            end
        end
        s:SetText(text)

        if deleted[name] or renamed[name] or roleChanged[name] or mainChanged[name] or classChanged[name] or leftChanged[name] ~= nil then
            g:Highlight()
        else
            g:Unhighlight()
        end
    end

    g:Refresh()
    return g
end

LoadRoster = function()
    scroll:Reset()
    wipe(grids)

    -- sort: former members last, then by class and name
    local sorted = {}
    for name, t in pairs(_G[GRA_R_Roster]) do
        table.insert(sorted, {name, t["class"], t["left"] and 1 or 0})
    end

    table.sort(sorted, function(a, b)
        if a[3] ~= b[3] then
            return a[3] < b[3]
        elseif a[2] ~= b[2] then
            return (GRA:GetIndex(gra.CLASS_ORDER, a[2]) or 99) < (GRA:GetIndex(gra.CLASS_ORDER, b[2]) or 99)
        else
            return a[1] < b[1]
        end
    end)

    local last
    for k, t in ipairs(sorted) do
        local g = CreatePlayerGrid(t[1])
        if last then
            g:SetPoint("TOP", last, "BOTTOM", 0, -5)
        else
            g:SetPoint("TOPLEFT", 5, 0)
        end
        last = g
    end
end

-- guild check result changed: update the marks, keep pending changes
GRA:RegisterEvent("GRA_GUILDCHECK", "RosterEditor_GuildCheck", function()
    if not rosterEditorFrame:IsShown() then return end
    for _, g in pairs(grids) do g:Refresh() end
end)

rosterEditorFrame:SetScript("OnShow", function()
    wipe(deleted)
    wipe(renamed)
    wipe(roleChanged)
    wipe(mainChanged)
    wipe(classChanged)
    wipe(leftChanged)
    LoadRoster()
    GRA:RequestGuildCheck()
end)

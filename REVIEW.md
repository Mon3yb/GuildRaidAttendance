# Code review: GuildRaidAttendance r97-retail.13 (2026-12-19)

Read-only review of the `.toc`, all Lua in the repo root, `Frames/`, `Widgets/` and `Locales/`
(`Libs/` and `Media/` skipped). APIs were checked against the wow-data retail cache
(`tools/api.py --game retail show`, BlizzardInterfaceResources `live`, 12.1.7). Nothing was tested in game.

## Summary

The addon loads cleanly on 12.1.7. It uses no secure templates, Blizzard dropdowns or hooks, so taint
and combat lockdown are not a problem. The weak spots are attendance correctness and data integrity.
When tracking starts after the scheduled start time, the whole raid is marked late. Members from other
realms are logged as "left early". Several roster and editor paths silently overwrite or orphan saved
data: Import resets existing members, Rename orphans alts, the attendance editor writes changes into
the wrong day, and receiving logs replaces the roster. Internally, every UI refresh goes through addon
whispers to yourself. Anyone can spoof these whispers, and Midnight drops them during encounters. The
largest non-code issue: the GitHub repository is public, although the license and README forbid
publishing.

Severity: **critical** = must act now; **high** = wrong or lost attendance data in normal use;
**medium** = wrong data or Lua errors in plausible but less common paths; **low** = polish, performance, dead code.

## Decisions (Marco, 2026-12-19)

What the fix sessions should implement. Where a decision and the finding's own "Fix" text differ,
the decision wins.

- **C1:** keep the repository public for now. The plan is to replace the original media, keep fixing
  the code and credit the original author. No action in the fix sessions.
- **H1:** do both of these, and don't add an earlier track prompt:
  - **Clamp:** members already in the group when tracking starts or resumes get
    `joinTime = min(time(), raid start)`. Only joins seen later by `GROUP_ROSTER_UPDATE` use `time()`.
  - **Grace period:** a new Config setting "late grace" in minutes, default 0. A join within that many
    minutes after the start counts as on time, both live and when statuses are recalculated.
- **H2 + M1, one change:**
  - Build every name as full `Name-Realm` with the normalised realm (`GetNormalizedRealmName()`).
  - Detect leaves by comparing against the set of names from the raid roster scan, never with
    `UnitInRaid`/`UnitInParty` by short name.
  - Skip leave detection for a scan that returned secret names.
- **H3 + M17:**
  - **Local events:** keep `GRA:RegisterEvent` / `UnregisterEvent` / `FireEvent`, but dispatch locally
    through CallbackHandler-1.0 (already in `Libs/`): synchronous, no addon messages.
  - **Copies:** pass copies of table arguments.
  - **Recalculation:** move the status recalculation out of the `GRA_RH_UPDATE` listener into the
    places that edit raid hours.
  - **Real messages between players (`Comm.lua`):**
    - Queue them while `C_ChatInfo.InChatMessagingLockdown()` is true, and flush on
      `ADDON_RESTRICTION_STATE_CHANGED`. Both are verified on 12.1.7.
    - Check `didSend`, and show a failed transfer instead of a stuck progress popup.
- **H4:** Import only adds members:
  - Members already in the roster are shown ticked and greyed out and are never changed.
  - Removing members happens only through the roster editor's Delete, which also cleans up alts (fixes M10).
- **H5 + M8/M9:**
  - **Rename:**
    - Update `altOf` on alts and pending main changes.
    - Require `Name-Realm`.
    - Refuse names that already exist, and swaps.
    - Offer only mains as "Alt of" targets.
  - **Guild check:** once the guild roster has loaded, flag roster members not found in the guild on
    the sheet and in the roster editor: "not in guild: renamed, transferred or left". Skip the check
    when not in a guild (test admin).
  - **Admin actions on a flagged member:**
    - **Rename:** pick from guild members who aren't in the roster yet; moves all data.
    - **Mark as left:** keep the entry and its history; store the date and a note. Hidden from the
      sheet by default ("show former members" switch). Not added to new logs. Still exported.
- **H6:** when the editor's date changes and there are unsaved changes, ask, then discard. Never rebuild
  an editor that has unsaved changes.
- **H7:** selectable share, as Marco proposed (confirm the details at the start of that session):
  - **Sender:** a picker with roster, raid settings, attendance rates only, and raid logs (the selected dates).
  - **Format:** one header message with a protocol version, the parts and counts, then the data.
  - **Receiver:** a popup listing each part and what it will overwrite ("2 new, 2 replace your logs for
    …"), with a checkbox per part.
  - Logs no longer carry the roster; the sheet is rebuilt after receiving.

Suggested order (the parts share files):
1. **First, in parallel:** (A) H3 + M17 + H6 (`CustomEvents.lua`, `AttendanceEditor.lua`,
   `RaidLogsEditFrame.lua`, `Attendance.lua`) and (B) H1 + H2 + M1 (`Track.lua`, `Utils.lua`,
   `Import.lua:176`, Config).
2. **After those are merged:** (C) H4 + H5 + M8–M10 (`Import.lua`, `RosterEditor.lua`, sheet) and
   (D) H7 + the `Comm.lua` lockdown queue.

---

## Critical

### C1. The repository is public, but the license forbids publishing it
**Resolved (2026-12-19, r97-retail.15):** released under the MIT License with the original author's explicit
permission; the repository was recreated without the old history.
- **Where:** GitHub `Mon3yb/GuildRaidAttendance` (`gh repo view` → `"visibility":"PUBLIC"`), against
  `LICENSE.txt:3-10` and `README.md:7-10` / `RETAIL-FIXUP.md:3-5`.
- **What:** the original license allows modifications "for private use only" and reserves all other
  rights. The README itself says "Keep this repository private."
- **Why it matters:** publishing violates the author's license. The fix-up notes even say not to share it.
- **Fix:** set the repository to private (`gh repo edit Mon3yb/GuildRaidAttendance --visibility private
  --accept-visibility-change-consequences`) or delete the public copy. Check forks and the branch
  `origin/claude/project-thread-nog8qq`. This is Marco's call, so it was not done in this review.

---

## High

### H1. Everyone already in the raid is marked late when tracking starts after the start time
- **Where:** `Track.lua:24-31`, with `Utils.lua:658-668`.
- **What:** `RaidRosterUpdate` sets `joinTime = time()` for every roster member found in the group who
  has no join time yet. `CheckAttendanceStatus(joinTime, startTime)` returns `PARTIAL` as soon as
  `joinTime > startTime`. The track prompt only appears on `PLAYER_ENTERING_WORLD` inside a raid
  instance (`Track.lua:163-177`). So if the admin zones in or clicks "Track" at 19:31 for a 19:30 raid,
  every member present is saved as late, and their minute-based rate drops too (`Utils.lua:687-711`).
- **Why it matters:** this is the normal way a raid starts. The admin has to fix every row by hand in
  the editor.
- **Fix:** on the first scan after tracking starts (and on resume), give members who are already in
  the group `joinTime = min(time(), startTime)`. Only later `GROUP_ROSTER_UPDATE` joins should use `time()`.

### H2. Members from other realms are recorded as leaving the raid
- **Where:** `Track.lua:47-50`.
- **What:** leave detection calls `UnitInParty(GRA:GetShortName(playerName))` /
  `UnitInRaid(shortName)`. A unit lookup by name needs `Name-Realm` for a player from another realm.
  With only the short name the lookup fails, so on every `GROUP_ROSTER_UPDATE` the member gets a
  `leaveTime`. The join loop (`:36-41`) clears it again on the next update, and so on. The saved
  result is a leave time near the last roster change, so the status is `PARTIAL` and the rate is reduced.
  This hits every guild on connected realms.
- **Second problem:** `UnitInRaid` is `SecretWhenUnitIdentityRestricted` (api.py). The join loop skips
  secret names (`:21`), but the leave loop uses the unit result unguarded. If names turn secret, members
  are marked as left, or the boolean test errors (see Open questions).
- **Fix:** build a set of the full names found by the join loop (`GetRaidRosterInfo`, normalised as
  in M1) and treat "not in that set" as left. Don't call unit lookups by name at all. If the roster
  scan returned secret names, skip leave detection for that update.

### H3. Internal UI events are addon whispers to yourself: anyone can spoof them, and encounters drop them
- **Where:** `CustomEvents.lua:13-38` (`GRA:FireEvent` → `AceComm:SendCommMessage(..., "WHISPER", UnitName("player"))`).
- **Spoofing:** `distribute` checks neither the sender nor the channel. Any player can whisper, or
  send to guild/raid, a prefix such as `GRA_LOGS_DEL` with a serialized table. Concrete effects:
  - `GRA_LOGS_DEL {<today>}` calls `GRA:StopTracking(true)` (`Frames/RaidLogs.lua:577-579`), so
    tracking stops mid-raid.
  - Unknown dates hit `dates[d]:SetParent` on nil (`Frames/RaidLogs.lua:568`), a Lua error.
  - `GRA_PERMISSION true` shows the admin UI.
  - `GRA_RH_UPDATE <date>` re-runs `UpdateAttendanceStatus` on saved data (`Frames/Attendance.lua:996-1001`).
- **Lockdown:** ChatThrottleLib v32 retries only `AddonMessageThrottle`. Every other failure,
  including the encounter `AddonMessageLockdown`, is dropped (`Libs/AceComm-3.0/ChatThrottleLib.lua:379-430, 596-613`).
  Join/leave refreshes (`Track.lua:60`) fired during a boss are lost. `GRA_RH_UPDATE` is worse: the
  PRESENT/PARTIAL recalculation only happens inside its listener, so a lost event leaves wrong statuses
  in the SavedVariables.
- **Latency:** UI events queue behind running roster/log BULK transfers.
- **Fix:** replace the bus with a local dispatcher. `CallbackHandler-1.0` is already embedded:
  `GRA.callbacks = LibStub("CallbackHandler-1.0"):New(GRA, "RegisterEvent", "UnregisterEvent", "UnregisterAllEvents")`,
  then `FireEvent` = `GRA.callbacks:Fire(event, ...)`. Copy table arguments before firing (see M17).
  Move the data write from the `GRA_RH_UPDATE` listener to the places that change raid hours
  (`AttendanceEditor.lua:29/38`, `RaidLogsEditFrame.lua:141`).

### H4. Import resets existing roster members (role, alts, rates)
- **Where:** `Frames/Import.lua:247`.
- **What:** for every checked entry in `modified`, the code does
  `_G[GRA_R_Roster][n] = {class=..., role="DPS"}`, also for members already in the roster. "Select All"
  (`:267-273`) puts every group member into `modified`. Unchecking and re-checking a guild member does the same.
- **Why it matters:** existing raiders lose `role` (reset to DPS), `altOf` (alts turn into mains and
  appear as separate rows) and att30/60/90/Season/Lifetime, all silently.
- **Fix:** if `_G[GRA_R_Roster][n]` exists, update only `class`. Better: only put real changes into
  `modified` (checked ≠ currently in the roster).

### H5. Rename leaves the renamed main's alts pointing at a name that no longer exists
- **Where:** `Frames/RosterEditor.lua:176-218`.
- **What:** Rename moves the roster entry and the attendance of every log, but alts with
  `altOf == oldName` keep the old name.
- **Why it matters:** the alts disappear from the sheet (`Frames/Attendance.lua` shows only non-alts
  plus alts of existing mains). In the rate calculation, their attendance is redirected to a main that
  doesn't exist (`Utils.lua:834-839`, `playerAtts[main] == nil`) and dropped. Rename is the documented
  way to handle a name or realm change.
- **Fix:** in `Rename()`, set `altOf = newName` on every entry pointing at a renamed name, and remap
  pending `mainChanged` targets. Optionally rename names in `bosses[i][7]` too.

### H6. Unsaved attendance-editor changes are saved into a different day
- **Where:** `Frames/AttendanceEditor.lua:212-227` (`ShowAttendanceEditor`), `:160-178` (`SaveChanges`),
  with `Frames/RaidLogs.lua:551-559`.
- **What:** `ShowAttendanceEditor` rebuilds the rows and the snapshot but never clears
  `attendanceEditor.changes`. `SaveChanges` writes every entry into `_G[GRA_R_RaidLogs][<current dateString>]`.
  Edit member X on day A, switch to day B, change anything, Save: X's day-A edit (including day-A join
  and leave seconds) is written into day B. If X has no row on day B, `rows[n]:ClearFocus()` then errors
  part-way through the loop.
- **While tracking:** every join or leave fires `GRA_RAIDLOGS`, which rebuilds the open editor. Pending
  edits vanish from the screen but stay in `changes`, and the next Save can overwrite newer tracked times.
- **Fix:** `wipe(changes)` (after asking) when the date changes. Keep `changes` keyed by date, and don't
  rebuild an editor that has unsaved changes.

### H7. Receiving raid logs replaces the receiver's whole roster and breaks a loaded sheet
- **Where:** `Comm.lua:147-151`; `Frames/Attendance.lua:1004-1008`, `:533-537`.
- **What:** `OnLogsReceived` replaces existing logs for the same dates wholesale and sets
  `_G[GRA_R_Roster] = receivedLogs[2]`. On a co-admin, that throws away their own alts, roles and
  members. The `GRA_LOGS_DONE` listener only refreshes dates and calls `ShowAR` on the old rows. Any row
  whose member no longer exists errors at `_G[GRA_R_Roster][row.name]["att30"]`. New members and changed
  main/alt links stay stale (no `UpdateMainAlt`, no sheet rebuild).
- **Fix:** send only the rate fields (the code already has a TODO), or merge them into the existing
  entries. In the listener, call `GRA:UpdateMainAlt()` and `GRA:ShowAttendanceSheet()` as the
  `GRA_R_DONE` path does (`Frames/Config.lua:470`). Nil-guard `ShowAR`. Warn before overwriting logs
  that differ locally.

---

## Medium

### Attendance logic and data

- **M1. Home-realm suffix strips spaces but not hyphens.** `Utils.lua:387-389` is used at
  `Track.lua:22`, `Utils.lua:398` and `Frames/Import.lua:176`. `GRA:GetRealmName()` only removes spaces.
  Guild roster names (and therefore roster keys) use the normalised realm, which also drops hyphens. On a
  realm such as "Azjol-Nerub", same-realm raid members become "Kara-Azjol-Nerub", never match
  "Kara-AzjolNerub", and are never logged. Group import creates duplicates or fails `LGN:IsInGuild`.
  *Fix:* use `GetNormalizedRealmName()`, or take the name from `UnitFullName`/`GetRaidRosterInfo`
  and normalise it.
- **M2. A main is counted twice when two of their alts appear in a log without the main.**
  `Utils.lua:833-840` and `:872-879`. Each alt is redirected to the main, and each redirect calls
  `GetMainAltAttendance(d, main)` again. Logs created before the main was added to the roster contain
  only the alts, so present or absent counts double for those days. *Fix:* keep a per-log `counted[main]` set.
- **M3. Boss records can be truncated after a wipe.** `Track.lua:254`
  (`bosses[index] = {unpack(encounterInfo[id])}`). After a wipe `[3] = nil` (`:247`), and in the
  "disconnected" path `encounterInfo` is the SavedVariables table itself (`:223`). With a hole in the
  table, `#` (and so `unpack`) may stop at 2, dropping first-pull time, end time, wipes and the member
  list. *Fix:* build the table explicitly, `{t[1], t[2], t[3], t[4], t[5], t[6], t[7]}`, and don't alias
  the SavedVariables table.
- **M4. Received data is not checked before it is written.** `Comm.lua:51-53`, `:147-151`. A roster
  message whose `[2]` is not a table sets `raidInfo = nil`, then `raidInfo["system"]` errors and the
  config stays broken until the next load. Log keys and shapes are taken as they come. Senders are
  limited to `#GRA:` admins, but other GRA builds send without a version field. *Fix:* check the types
  (roster is a table of tables, raidInfo has `days`/`startTime`/`endTime` strings, dates match
  `^%d%d%d%d%d%d%d%d$`), add a protocol version to the ASK message, and reject on mismatch.
- **M5. The lockout reset day comes from the `portal` CVar.** `Core.lua:27-34`. `portal` defaults to
  `""` (`bir CVars.lua:1186`). When it is empty, EU clients fall through to the US Tuesday reset. That
  shifts `startDate` (`Core.lua:340`), the sheet weeks (`Utils.lua:579-590`), the test logs and the reset
  marker on the date bar (`Widgets/Widgets.lua:640`). `Seasons.lua:26` already uses `GetCurrentRegion()`.
  *Fix:* use `GetCurrentRegion()` (1 US, 2 KR, 3 EU, 4 TW, 5 CN) in both places, with one mapping.
- **M6. Writes into Blizzard's global day and month name tables.** `Utils.lua:497-521`.
  `GetWeekdayNames(true)` / `GetMonthNames(true)` truncate `CALENDAR_WEEKDAY_NAMES` /
  `CALENDAR_FULLDATE_MONTH_NAMES` in place with `string.sub(n, 1, 3)`. `DateToWeekday` calls this on
  every non-Chinese client. Blizzard's calendar and other addons then see 3-byte names (broken UTF-8 on
  ruRU/frFR), and the entries become addon-tainted. A `forceEnglish` call (`Widgets/Widgets.lua:639`
  always passes `true`) replaces the upvalue for good, so later calls return English. *Fix:* work on a
  copy (`CopyTable`) and cut whole UTF-8 characters.
- **M7. The `GUILD_MOTD` payload can be secret.** `Frames/Main.lua:301` (and `:45`, `:50`). api.py
  flags `GUILD_MOTD` as `SecretInChatMessagingLockdown`. The handler concatenates and compares the text.
  *Fix:* `if GRA:IsSecret(arg) then return end`, and re-read `C_GuildInfo.GetMOTD()` later (guard that too).

### Roster editing and import

- **M8. Rename input is not checked.** `Frames/RosterEditor.lua:547-551`, `:188`, `:215`. Any text is
  accepted: empty, no realm, or an existing member's name. Renaming onto an existing member overwrites
  that member's roster entry and every log entry. Swapping A↔B deletes both from the roster and from
  every log (`:211`, `:217`). *Fix:* require `^[^%-]+%-.+$`, reject existing names and overlapping
  pending renames.
- **M9. "Alt of" allows chains and cycles.** `Frames/RosterEditor.lua:507-535`, `:232-239`, `:611`.
  Mains can be chosen from all members, alts included. A→B→C drops A's raids. A↔B removes both from the
  sheet and the rates. *Fix:* offer only members without `altOf` (pending changes included). When a main
  that has alts becomes an alt, refuse, or move its alts to the new main.
- **M10. Removing a member through Import orphans their alts.** `Frames/Import.lua:251-252`. Delete in
  the roster editor clears `altOf` (`RosterEditor.lua:162-168`); Import doesn't. *Fix:* reuse that code.
- **M11. Guild import crashes when the selected rank is missing.** `Frames/Import.lua:88/142` →
  `Utils.lua:342`. The default rank is `guildRanks[4]` and the selection is kept by name. With fewer than
  4 ranks, no guild (test admin) or a renamed rank, `GetIndex` returns nil and `rank - 1` errors every
  time the frame opens. *Fix:* fall back to `#guildRanks` and store the rank index.
- **M12. Import leaves one stale ticked box on Guild→Group switch, and has a Debug concat.**
  `Frames/Import.lua:39-42`/`152-154`: `modified` is wiped after the group list was drawn from it, so
  checkboxes can show ticks that won't be imported. `:243`: the Debug string is built even with debug
  off, and `GetLocalizedClassName(nil)` concatenation errors mid-loop for a member whose class isn't
  known yet, leaving a half-applied import.

### CSV import and export (`Frames/Export.lua`)

- **M13. CSV import on an existing day replaces whole entries.** `:656-669`. A status-only correction
  row resets the tracked join/leave times (so the rate goes back to full) and erases the note and the
  sit-out flag. *Fix:* start from the existing entry and overwrite only the fields that have a value in the row.
- **M14. Import writes the valid rows even when other rows have errors.** `:736`, `:742`. The button is
  enabled whenever there is at least one valid row, only 4 errors are shown, and there is no undo. New
  days also mark everyone else absent. *Fix:* block Import while there are errors, or ask for
  confirmation that names the number of skipped rows.
- **M15. Export allows formula injection.** `:258-264`. `CSV()` doesn't neutralise a leading `= + - @`,
  tab or CR. Notes like "-15 min late" show `#NAME?` in Excel, and `=HYPERLINK(...)` becomes live. Notes
  can come from other admins or from the CSV import. *Fix:* prefix `'` when `v:find("^[=+%-@\t\r]")`.
- **M16. The single-day export crashes for members without saved rates.** `:287-288` reads
  `t["attLifetime"][5]`, which the from/to calculation never writes. Members imported since the last
  recalculation have none. *Fix:* `local lt = t["attLifetime"] or {0,0,0,0,0,0}`.

### Frames: state and refresh

- **M17. The sheet listener modifies the shared `GRA_LOGS_DEL/ACV` dates table.**
  `Frames/Attendance.lua:978-982` does `table.insert(dates, updateRequired)` on the event argument, which
  every listener receives. If it runs before the RaidLogs listener, today's date shows up as "deleted",
  so `StopTracking(true)` runs or a nil index errors (`Frames/RaidLogs.lua:565-582`). This depends on
  listener order (plausible). *Fix:* copy before modifying, and copy table arguments in `FireEvent`.
- **M18. Pending refreshes are lost.** `Frames/Attendance.lua:996-1001`: `updateRequired = true`
  discards queued dates. `Frames/RaidLogs.lua:503-528`: `updateRequired` holds one date, so a log
  created by tracking while the frame is hidden can be missing from the list. *Fix:* separate
  "rates dirty" flag plus a set of dirty dates; rebuild the list when the set of dates changed.
- **M19. Stale date buttons after `/gra testlogs clear` break Archive.** `Frames/RaidLogs.lua:380-455`
  (`UpdateList`/`LoadDateList` never remove buttons for deleted logs). Clicking a stale button indexes a
  nil log. `GetSelectedDates` returns removed dates, and Archive (`Frames/RaidLogsArchiveFrame.lua:72-79`)
  hits `GRA:Copy(nil)` part-way through: some logs are moved, `GRA_LOGS_ACV` never fires and the UI is
  out of sync. *Fix:* drop buttons for missing logs in `PrepareRaidLogs`, and skip missing dates in
  archive/delete.
- **M20. An invalid join time can still be saved.** `Frames/AttendanceEditor.lua:281-325`, `:130-146`.
  A valid edit in any row turns the shared Save button back on, so `{"PRESENT", note, nil, leave}` is
  saved (counted as absent). Then `Sort()` compares `nil < number` and errors. `:139` repeats `a[4]`
  where `a[5]` was meant. *Fix:* validate all rows on Save and make Sort nil-safe.
- **M21. One shared static popup: a new question silently replaces an open one.**
  `Widgets/Popups.lua:474-549`, callers `Track.lua:76/137` and `Comm.lua:99/195`. "Receive Raid Roster"
  arriving while "Track This Raid" is open discards the track question, so tracking never starts. The
  "Resume last raid" checkbox (`Track.lua:126-130`) stays on later popups, and a new one is created on
  every call. *Fix:* queue the requests; give the checkbox a slot that `CreateStaticPopup` resets.

### Performance

- **M22. Frames are recreated on every refresh and never reused.** `Widgets/ScrollFrame.lua:109-117`
  (`SetParent(nil)` + `Hide()`). `GRA:ShowAttendanceSheet` (`Frames/Attendance.lua:1060-1101`) creates
  about 20+ frames per member on every date-picker change, filter click, Refresh or `GRA_ROSTER`. The
  same happens for editor rows (`AttendanceEditor.lua:221-227`), boss buttons, member bars, dropdown
  items and the popup selector. `ShowAR` adds new `HookScript` handlers to 6 grids per row on every
  recalculation (`Frames/Attendance.lua:563-667`), so hovers run more and more closures. During a raid,
  `ShowAR` → `SortSheet` → `ResetScroll` jumps the sheet to the top after each change.
  *Fix:* pool rows and grids (`CreateFramePool`), set tooltip scripts once, keep the scroll position.
- **M23. Each scroll frame measures its whole content on every frame.** `Widgets/ScrollFrame.lua:80`.
  The OnUpdate calls `content:GetBoundsRect()` + `SetHeight` while visible (hundreds of children on the
  sheet). *Fix:* compute the height after each fill and remove the OnUpdate.

---

## Low (grouped)

**Tracking edge cases (`Track.lua`)**
- `:13`: if today's log is deleted while tracking, every roster update opens another track popup.
  `:211`: `ENCOUNTER_END` indexes the missing log.
- `:259`: after a kill, `wipe(encounterInfo[id])` leaves an empty table. A later pull of the same key
  does `[6] + 1` on nil.
- `:36-41`: re-joining clears `leaveTime`, so time away mid-raid is never counted.
- `:174`: only difficulty 17 (LFR) is excluded; legacy LFR (7), timewalking and story raids prompt too.
- `gra.isTracking` isn't saved. After a reload past midnight, the user must tick "Resume last raid" or
  the raid is split into two logs.
- Dates and raid hours use the admin PC's local time zone (`date()`/`time()`), not server time.
  Document this, or use `GetServerTime()` and the realm's time zone for date keys.

**Rates and dates (`Utils.lua`)**
- `:602-606`: `DateOffset` uses `abs()` and local midnights. Future logs count in AR30, and across a
  DST change the offset is 29.96/30.04, so a log exactly 30 days old can flip in or out of the window.
- `:687-711`: a log with `startTime > endTime` gives negative rates (only start == end is caught).
  The raid-hours widget accepts start == end.
- `Frames/AttendanceEditor.lua:290`, `:312-316`: join times after midnight land before the raid start
  and are clamped to full credit; a leave time before the join time becomes the next day.
- `Frames/RaidLogs.lua` (`NewRaidLog`): creates logs with no members, so everyone shows as IGNORED,
  unlike Track and CSV import (everyone absent). Under rate method B an unfilled log still lowers
  everyone's rate. Future dates are allowed.
- `Frames/Attendance.lua:729`: `CalcAR` returns early with 0 logs, so stale rates stay on screen.

**Permissions and comms**
- `Utils.lua:127-147`: after 10 failed tries the ticker isn't cleared, so `CheckPermissions` never
  retries until a reload (slow guild info at login means no admin UI).
- `Comm.lua:70-79`, `:174-183`: one ALERT progress message per BULK chunk doubles the traffic and
  delays the data. The callback ignores `didSend`, so dropped chunks go unnoticed.
- `Comm.lua:143/159/194`: send and receive share the `dates` upvalue.
- `Widgets/Popups.lua:196-320`: the transfer popup has no close button or timeout and can stay forever
  if the sender disconnects.
- `Frames/Import.lua:174`: `GetRaidRosterInfo` names are used without the `GRA:IsSecret` guard.
- `Frames/Main.lua:185-205`: Invite uses a stale online roster, matches cross-realm members by short
  name (re-invites them) and leaves its `GROUP_ROSTER_UPDATE` handler registered in one branch.

**UI behaviour**
- `Frames/RosterEditor.lua:495-504`: "Clear" in the Alt-of menu doesn't cancel a pending `mainChanged`.
- `Frames/Profiles.lua:65-67`, `:82-90`: Reset and "Switch And Override" ignore `GRA_R_Archived`, although
  the text says roster, logs and settings. (All ReloadUI calls are correctly inside click handlers.)
- `Frames/Config.lua:494-507`: minimal mode forces all rate columns on and overwrites the user's choice.
- `Frames/Main.lua:87-89`: the Config button doesn't hide the Seasons panel, so they overlap.
- `Frames/Attendance.lua:209-239`: Refresh button cooldown: `PLAYER_REGEN_ENABLED` re-enables it, and a
  second click starts a second ticker (negative countdown).
- `Frames/ArchivedLogs.lua`: `:305` wrong `ShowAttendanceEditor` signature (dead, button disabled);
  date buttons are shared across archives, so selections from archive A leak into Delete in archive B;
  empty archives can't be removed; no roster snapshot is stored, contrary to `DataStructure.txt`.
- `Frames/MemberAttendance.lua:120`: errors if the name is not in the roster; shows only the main's note.
- `Widgets/ScrollFrame.lua:255-257`: export/import text boxes auto-focus and have no Escape handler, so
  they take the keyboard.
- `Widgets/ScrollFrame.lua:181`, `:345`: the thumb drag ignores the UI scale.
- `Widgets/Widgets.lua:1438-1453`: boss fights of 60+ minutes show only leftover minutes; `sub(n, 1, 3)`
  cuts multi-byte names; groups listed in `pairs` order.
- `Widgets/Widgets.lua:153-160`: button groups without tooltips show an empty tooltip.
- `Widgets/ContextMenu.lua:23`: title frame reuses the global name `GRA_ContextMenu`; `:115-149` the
  `/cmtest` debug command is live (no packager strips `--@debug@` here).
- CSV parser (`Frames/Export.lua`): a stray `"` in an unquoted note merges all following lines
  (`:532-533`); "line %d" counts records, not lines (`:605-611`); slash dates are always M/D with no
  warning (`:513`); duplicate rows are both counted; docked minutes are ignored when a join time is
  given (`:661`); `18.12.2026 20:00` is rejected.
- Export uses `date("%x")` (`:192`, `:239`, `:335`), which is ambiguous for EU Excel; prefer `%Y-%m-%d`,
  which the import already reads. `:325`: an extra header cell when only DailyAttendance is checked.

**Performance (only while visible)**
- `Frames/Config.lua:460` (OnUpdate counts the roster every frame), `Frames/GetStarted.lua:30`,
  `Frames/Main.lua:63` (MOTD OnUpdate runs while not scrolling), `Frames/Main.lua:267-273` (with an empty
  MOTD the `GUILD_ROSTER_UPDATE` handler stays registered all session), `Widgets/Popups.lua:513-537`.
- `Utils.lua:335`: `SetGuildRosterShowOffline(true)` permanently changes the player's guild UI setting.
- Data growth is modest: each log stores every roster member plus one 40-name list per boss. But
  "Send logs" re-sends the full roster with every send.

**Localization**
- `Locales/enUS.lua:7` falls back to the key, so missing keys never error. 296 literal keys are used.
- zhCN is missing 91 literal keys (104 with dynamic ones: CSV import, Seasons, Credits, test-admin
  texts, "raid logs"). It has 123 unused entries, 89 of them EPGP/DKP/loot leftovers. No format-specifier
  mismatches.
- Export column IDs (`AR30`, `Late/LeaveEarly`, `SitOut`, `DailyAttendance`, …) are shown raw.
- Hard-coded English: `Frames/Main.lua:168/173` ("TRACK", "TRACKING...", "INVITE"), `Frames/Main.lua:10`,
  `Core.lua:434` ("Unknown command."), `Frames/RaidLogs.lua:361` and `Frames/ArchivedLogs.lua:293`
  ("Editing boss details is WIP."), `Frames/Attendance.lua:301-371` (header labels), `Frames/Export.lua:15`,
  Help "(OUTDATED)", Appearance "(WIP)".
- `Locales/zhCN.lua:1` loads only if the global `LOCALE_zhCN` exists (not confirmed on 12.x).
  `GetLocale() == "zhCN"` is safer. The `GRA_FORCE_ENGLISH` test there is always false at load.

**User-facing text, README and TOC**
- `Frames/Export.lua:15`: "Submit a ticket on GitHub..." contradicts the Credits page ("no longer maintained").
- Help: the ROSTER page names "Config > Modify"/"Send Roster" (the buttons are "Edit"/"Send");
  GET_STARTED says "no spaces" (allowed since retail.11); no page for CSV import or seasons; the profile
  path lacks `_retail_`.
- README: the original part still lists EPGP, loot distribution and `/gra loot` as features. The header
  says it is the original, but there is no list of current commands (`/gra testadmin`, `testlogs`,
  `testlogs clear`, `resetscale`, `anchor`, `minimap`, `resetposition`).
- `RETAIL-FIXUP.md` "Testing" refers to a `harness/` folder that is not in the repo.
- TOC: `Interface 120107`, `Category`, `IconTexture` are fine; load order is right (Locales before Utils).
  `X-Website`/`X-Issues`/`X-Email` still point to the original author's pages and mail, which invites bug
  reports there for a build they don't maintain. Consider removing them. (Resolved in r97-retail.15: they point to
  this repository now.)
- `Frames/RaidLogsEditFrame.lua:128/134/137`: leftover debug `print()` calls.

**Dead code**
- `Revise.lua` (whole body commented out but still loaded), `CustomEvents.lua:39-63`, `Utils.lua:166-184`
  (`GRA:Calc` with `loadstring`, unused), `Frames/Calender.lua` (never shown), `GRA_ENTRY*` listeners,
  loot counting (`Utils.lua:714-723`, `playerLoots`), `Widgets/Popups.lua` `CreatePopup*`, the scanning
  and shopping tooltips, dormant `DropDownMenu.lua:112-137`. Core size presets other than "normal"
  (`Core.lua:296-305`) are reachable only from old SavedVariables and lack the keys the resize code needs.

**Checked and fine**
- No secure templates, Blizzard dropdowns or `hooksecurefunc`, so no taint or combat-lockdown problems.
  Every `SetBackdrop` frame uses `BackdropTemplate`.
- `Utils.lua:6-12` `GRA:IsSecret` is used for raid roster names (`Utils.lua:396`, `Track.lua:21`) and the
  trusted-sender check (`Utils.lua:116`).
- `#GRA:` parsing with realms (`Utils.lua:76-123`) is correct; data is only accepted from listed admins.
- `NextDate`/`DateToWeekday`/`GetAbsMonthInfo` use `time()` without an hour (defaults to noon), so DST
  doesn't shift them.
- Every API used exists on 12.1.7 (`C_AddOns`, `C_GuildInfo`, `C_PartyInfo`, `C_MythicPlus`,
  `GetRaidRosterInfo`, `GetGuildRosterInfo`, `LocalizedClassList`, `GetCurrentRegion`, `GetInstanceInfo`,
  all registered events). `ReloadUI`/`GetCVar` are FrameXML globals. The removed globals
  `SendAddonMessage`/`RegisterAddonMessagePrefix` appear only in commented code.

---

## Facts to add to wow-data

Not added (the review is read-only). Suggested entries for `retail/FACTS.md` and `shared/addon-notes.md`:

- `GUILD_MOTD` payload is `SecretInChatMessagingLockdown=True`. [docs, api.py 2026-12-19]
- `UnitInRaid`, `UnitFullName`, `UnitIsGroupLeader`, `UnitClass` are `SecretWhenUnitIdentityRestricted`;
  `UnitName` is `SecretWhenUnitNameIdentityRestricted`. `GetRaidRosterInfo` and `GetGuildRosterInfo`
  are on the client but not in the API docs, so their secret flags are unknown. [docs/bir, 2026-12-19]
- `C_ChatInfo.SendAddonMessage` returns `SendAddonMessageResult`. ChatThrottleLib v32 (Ace3, Dec 2026)
  re-queues only `AddonMessageThrottle` and drops every other failure, including encounter lockdown, so
  AceComm messages sent during an encounter are lost, not delayed.
  [`Libs/AceComm-3.0/ChatThrottleLib.lua:379-430`, 2026-12-19] → addon-notes pitfall.
- The global `SendAddonMessage` and `RegisterAddonMessagePrefix` are gone on 12.x; use `C_ChatInfo.*`. [bir GlobalAPI]
- CVar `portal` has default `""` (`bir CVars.lua:1186`); use `GetCurrentRegion()` for the region.
  `C_CVar.GetCVar` takes no secret arguments. [bir, docs]
- `CHALLENGE_MODE_MAPS_UPDATE` and `MYTHIC_PLUS_CURRENT_AFFIX_UPDATE` exist on 12.1.7. [docs]
- Tooling (addon-notes): `api.py show` reports FrameXML Lua functions such as `ReloadUI` and `GetCVar`
  as "On the client: NO". They are listed in `cache/api-retail/bir/Resources/FrameXML.lua`, which api.py
  doesn't check. Global tables such as `CALENDAR_WEEKDAY_NAMES` aren't in any cache file.

## Open questions (need an in-game check)

1. Does `UnitInRaid("Name")` (short name) find a group member from another (connected) realm? H2 assumes not.
2. Does `GetNormalizedRealmName()` drop hyphens ("Azjol-Nerub" → "AzjolNerub"), and do
   `GetGuildRosterInfo` names use that form? (M1)
3. Is the `portal` CVar empty on a live EU retail client? (M5)
4. Are addon messages (including whispers to yourself) refused with `AddonMessageLockdown` during raid
   encounters on 12.1.7, and is the lockdown already lifted when `ENCOUNTER_END` fires? (H3; also the
   open question in FACTS.md)
5. When does `GetRaidRosterInfo` return secret names in a normal guild raid, and does a plain truthiness
   test (`if UnitInRaid(x) then`) on a secret value error? (H2)
6. Does concatenating or comparing a secret `GUILD_MOTD` payload error? (M7)
7. Is `LOCALE_zhCN` still defined on 12.x zhCN clients? (Localization)
8. Do the season start dates in `Seasons.lua:14-23` (Midnight S1 2026-03-17/18, S2 2026-08-18/19) match
   the real first reset days?
9. Does modifying `CALENDAR_WEEKDAY_NAMES` from addon code cause visible taint or secret-value errors in
   Blizzard's calendar? (M6)

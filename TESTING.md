# In-game test: 1.0.0 (fixes A–G from REVIEW.md)

One combined checklist from the seven fix sessions. None of these fixes has been tested in game yet; everything
below was only checked with syntax checks and stub tests outside the game. Tick each box, and note anything odd
next to it (with the Lua error text if there is one).

Legend: **[A]**–**[G]** = the fix session, the finding IDs refer to `REVIEW.md`. **(2)** = needs a second character
or a guild mate in your group, also on 1.0.0.

## 0. Setup

- [ ] **Back up the SavedVariables first**, because several fixes write to saved data:
  - `WTF/Account/<account>/SavedVariables/GuildRaidAttendance.lua`
  - `WTF/Account/<account>/<realm>/<character>/SavedVariables/GuildRaidAttendance.lua` for each admin character
- [ ] Copy the `review/2026-12` checkout into `Interface/AddOns/GuildRaidAttendance` (without `.git`).
- [ ] **Restart the client fully.** The TOC and the file list changed, so `/reload` is not enough.
- [ ] Turn on Lua errors: `/console scriptErrors 1`, or use BugSack.
- [ ] At login the What's New window shows **1.0.0** with the new section, and the addon list shows version 1.0.0.

## 1. Login, header, sheet (solo, as admin)

- [ ] **[A]** Open the sheet (`/gra`). Expect no Lua errors, the admin buttons visible and the rates calculated.
- [ ] **[E]** The header shows TRACK only (no INVITE), and nothing is misaligned.
- [ ] **[E] M5** On an EU client, the Wednesday checkbox in Config is highlighted red. The sheet weeks and the reset marker on
      the member attendance bar start on Wednesday. Also run `/run print(GetCVar("portal"))` and note the output (review
      question 3).
- [ ] **[E] M6** Open the GRA date picker, then Blizzard's calendar. Both show full month and day names; Blizzard's are not
      cut to 3 letters.
- [ ] **[E]** Config > Seasons: the start dates are unchanged.
- [ ] **[A]** Toggle minimal mode on and off, and `/gra testadmin` on and off. The sheet rebuilds in the right mode each time.
- [ ] **[G]** Hover tooltips on the rate columns, date cells and alt cells all show the right data.

## 2. Performance

- [ ] **[G] M22** With the sheet open, run `/run UpdateAddOnMemoryUsage() print(GetAddOnMemoryUsage("GuildRaidAttendance"))`.
      Click Refresh 20 times (it has a 10 s cooldown), then run the same line again. Memory stays about flat, apart from
      garbage that hasn't been collected yet.
- [ ] **[G] M23** With the main window open, the frame rate is not noticeably lower than with it closed.

## 3. Raid logs, attendance editor, archive

Use `/gra testlogs` to get data if needed.

- [ ] **[A] H6** Raid Logs > Attendances: edit a member on day A and Save. The sheet updates and chat says "Saved … on A".
- [ ] **[A] H6** Edit a member on A **without saving**, click day B, then Attendances. The question "Unsaved attendance changes
      on A…" appears.
  - [ ] **No:** A stays selected, and Save writes to A.
  - [ ] **Yes:** "Discarded" appears and B shows. A's edit was **not** written to B.
- [ ] **[A] M20** Type an invalid join time (`25:99`) in one row and a valid change in another. Save stays disabled. Set the
      bad row to Absent: Save works.
- [ ] **[G]** In the editor, double-click a status, edit a note, then Save and Discard. No errors.
- [ ] **[A]** Change raid hours, both in the editor and through Edit on several logs. Statuses switch between Present and
      Partial right away, and the rates update when the sheet is shown next.
- [ ] **[G] M19** Run `/gra testlogs`, Shift-select some test logs, then run `/gra testlogs clear`. No buttons for deleted
      logs remain.
- [ ] **[G] M19** Select the remaining logs and Archive. They archive without an error.
- [ ] **[G] M19** Archive to an archive that already has one of the dates. The "Nothing archived" message appears and
      nothing is moved. This is a deliberate change: before, it silently overwrote the archived log.
- [ ] **[G]** Archived Logs: select dates in one archive, switch to another archive and back. The selections don't
      carry over.

## 4. Roster: import, rename, guild check

- [ ] **[C] H4** Import (Guild tab): current members are ticked and greyed out. Tick one new member and Import. Only that
      member is added; existing roles and alts are unchanged.
- [ ] **[C] M12** Tick someone on the Guild tab, switch to Group, then Import. Nothing is added.
- [ ] **[C] M11** Pick each rank, `/reload`, reopen Import. The list loads without errors. Test admin outside a guild also
      loads without errors.
- [ ] **[C] M8** Double-click a member to rename them, and try each of these. Each must be refused with a chat message:
  - a name without a realm;
  - an existing member's name;
  - the same new name on two members.
- [ ] **[C] H5** Rename a main that has alts and Save. The alts stay under the renamed main on the sheet, and old logs show
      the new name.
- [ ] **[C] M9** "Alt of" (right-click) shows only mains. Making a main that has alts into an alt is refused with a message.
      "Clear" undoes an unsaved change.
- [ ] **[C]** Guild check: a member who left, was renamed or transferred shows an orange "!" within about 10 s of
      opening the roster editor. The hover tip at the top of the editor shows the check's status.
- [ ] **[C]** "Rename to guild member" on a flagged member, then Save. The "!" disappears, and their history and alts
      move to the new name.
- [ ] **[C]** "Mark as left" on a flagged member, with a note, then Save. Check that they:
  - [ ] disappear from the sheet and the member count;
  - [ ] come back in grey with the date and note when **Former members** is ticked;
  - [ ] get no entry in the next tracked raid (section 6) or in a CSV-imported new day (section 5);
  - [ ] still appear in the CSV export.
- [ ] **[C]** With "Show Offline Members" off in the guild roster, nobody is flagged. Note whether the guild roster then
      lists only online members (fix C assumed this).

## 5. CSV import and export

- [ ] **[F] M14** Paste a CSV with one row with a bad date and one row with a name not in the roster.
  - [ ] Import stays disabled, and the summary shows the error count.
  - [ ] Remove the bad row and click Check again. Import asks "1 rows are skipped…" before writing anything.
- [ ] **[F] M13** On a tracked day, paste `<date>,<name>,absent` for a member who has a note and times. The note stays.
- [ ] **[F] M13** Paste a row with only a join time for someone tracked as present. They turn late, or stay on time if the
      join is within the late grace. Their sit-out flag and note stay.
- [ ] **[F] M15** Export a day where a note reads "-15 min late". In Excel it's text, not `#NAME?`. A note starting with
      `=HYPERLINK(...)` stays plain text.
- [ ] **[F] M16** Import a row for a member who has no rates yet, then export that single day right away. There's no Lua
      error, and the member shows `0%,0%` and their times.
- [ ] **[F]** With the export window still open on that day, choose Overall. The Present and Absent columns are filled.
- [ ] **[F]** Exported dates read `YYYY-MM-DD`.

## 6. Raid tracking (in a raid group)

- [ ] **[B] H1** Start tracking (enter the raid instance, answer "Track This Raid") **after** the configured start time.
      Members already in the group are Present, not Partial or late, and their join time is the raid start.
- [ ] **[B] H1** Config: set **late grace** to e.g. 5 minutes. Someone joining within 5 minutes after the start is
      Present. Someone joining later is Partial. (The grace only affects the status; the minute-based rate still counts the
      real join time. Say if you want that changed.)
- [ ] **[B] H2** A member from **another realm** (connected realm) stays in the raid. They are **not** given a leave
      time, and stay Present at the end.
- [ ] **[B] H2** Someone leaves the group and rejoins. The leave time is set while they're gone and cleared when they
      rejoin.
- [ ] **[B] M1** If the realm name has a hyphen (or a guild mate is on one): that member is logged under the same
      name as in the roster. Note what `/run print(GetNormalizedRealmName())` prints (review question 2).
- [ ] **[A]/[B]** `/reload` inside the raid. The "Track This Raid" prompt appears again, with "Resume last raid" when the
      date changed.
- [ ] **[B] M3** Wipe on a boss, pull again, then kill it. Raid Logs > Bosses shows the boss with its wipe count, first-pull
      and end time, and the member list.
- [ ] **[A]** While tracking, delete or archive a log, including today's. The list updates, and tracking stops only if
      today's log was removed.
- [ ] **[G]** While tracking, scroll the sheet down. It stays where it is when the rates update.
- [ ] **[E] M2** Use a log where two alts of one main are present and the main isn't (`/gra testlogs` can produce this).
      After recalculating, that main gets one present for that day, not two. The same goes for absent.

## 7. Sharing data (2)

The sender must be listed in the guild info `#GRA:` line.

- [ ] **[D] H7** Send from Config. Roster, settings and rates are ticked by default, the size is shown, and logs are
      disabled with a hint.
- [ ] **[D]** The receiver gets a progress popup with ×, then the part popup once the transfer finishes. Check the counts
      ("new / removed / changed", settings differences, "yours …").
- [ ] **[D]** Partial accept: untick roster and accept the rest. The roster stays, settings change, seasons merge, and the
      chat line lists what was taken over.
- [ ] **[D]** Logs only, from Raid Logs: select dates you both have plus a new one. "Replace your logs for …" lists the right
      dates. After accepting, the roster is unchanged, the sheet rebuilds without errors and the rates recalculate.
- [ ] **[D]** Roster replace, with one member only the sender has and one only the receiver has. The popup shows
      "removed: …". After accepting, there's no Lua error on the sheet and alts are grouped correctly.
- [ ] **[D] M21** While "Track This Raid" is open on the receiver, send data. The share waits ("+1") and appears after you
      answer. "Resume last raid" still works.
- [ ] **[D]** If the sender leaves or logs off mid-transfer, the receiver's popup turns red after about 90 s, and × closes
      it right away.
- [ ] **[D]** A sender **not** in `#GRA:`: the receiver gets the "Ignored … not listed" line and no popup.

## 8. During a boss encounter (raid)

- [ ] **[D]** Send data during a boss encounter. You see "will be sent after the encounter", and it goes out after the
      kill or wipe.
- [ ] **[D]** Send a lot of logs and pull the boss mid-transfer. You see "sending stopped… starts again", and it re-sends
      after the encounter.
- [ ] **[E] M7** If possible, have an officer change the guild message of the day during an encounter. No Lua error, and
      the new text shows after the encounter. Outside combat, the message updates in the GRA header right away.
- [ ] **[A] H3** No GRA Lua errors at all during or after the encounter (the sheet and logs update right after
      join/leave/boss events).

## 8b. Sheet side scroll (unreleased)

- [ ] The sheet opens with the current week as the last columns; **This week** is greyed out.
- [ ] Shift + mouse wheel on the rows scrolls sideways one column per step; without Shift it still scrolls up and down.
- [ ] The mouse wheel on the header (dates, month band) and on the bar under the sheet scrolls sideways.
- [ ] Dragging the bar scrolls; spinning the wheel fast stays smooth and stops at both ends.
- [ ] The month band shows the right month and year over each group of columns (current month in gold), and a gold
      line runs from the band down to the last row where a month starts.
- [ ] Today's date header is green; the first raid day of each lockout week is red.
- [ ] Hover and double-click a cell after scrolling: the tooltip and the raid log are for the date shown above it.
- [ ] Pick a date in the date box: that day becomes the first column. Right-click the date box, or **This week**: back.
- [ ] Scroll back, then edit an attendance or click Refresh: the sheet stays at the same dates.
- [ ] Minimal mode hides the band, lines, bar and **This week**; turning it off brings them back.
- [ ] Large frame size (Appearance): band, bar and status line don't overlap.
- [ ] `/gra testlogs` shows the fake weeks; `/gra testlogs clear` removes them.

## 9. Open questions from REVIEW.md to note while testing

These feed `retail/FACTS.md` in wow-data. Note the answer and the date.

1. Does `UnitInRaid("Name")` (short name) find a group member from another realm? `/run print(UnitInRaid("<Name>"))`
2. `GetNormalizedRealmName()` on a realm with a hyphen: does it drop the hyphen?
3. `GetCVar("portal")` on your client (section 1).
4. Did you see "will be sent after the encounter" (section 8)? Then addon messages really are locked during raid encounters.
5. Any secret-value errors from raid roster names or `GUILD_MOTD`?
6. Do the season start dates in Config > Seasons match the real first reset days of Midnight S1/S2?

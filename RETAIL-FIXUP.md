# GuildRaidAttendance r97: retail fix-up

GuildRaidAttendance is by enderneko (KevinSK); the retail fix-up is by Mon3yb. This version is
released under the **MIT License** (see LICENSE.txt) with the explicit permission of the original author.

Base: tag `r97-release` (commit 6ee71d1, Jan 2021, Shadowlands 9.0.2). The later commits
(Oct 2022, "Update libs"/"Update widgets") already start an unfinished rewrite and do not load.

## What changed
- Removed: EPGP, DKP, loot recording ("Details/Loots" tab, Record Loot, Award/Credit/Penalize),
  loot distribution tool, float buttons, the version-check broadcast, `/gra loot`.
  `raidInfo.system` is always forced to "" (old EPGP/DKP data in SavedVariables is ignored, not deleted).
- Kept: raid tracking (join/leave times, bosses), attendance sheet, raid logs, attendance editor
  (status, join/leave time, note per member), archive, roster import/edit, alts, sending roster/logs
  to raid members, CSV export.
- Export: new **Notes** column (per member; overall export prefixes each note with its date; alt
  notes are tagged with the alt's name). Loots column removed. CSV fields are quoted when needed.
- Retail 12.1.7 API: `C_AddOns.GetAddOnMetadata`, `C_GuildInfo.GetMOTD/GetInfoText/SetNote`,
  `LocalizedClassList`, `GetPhysicalScreenSize` (LibPixelPerfect 3), LibGuildNotes 2 (no classic
  guild frame hooks), Font `SetFont` with flags, no `OnTooltipSetItem`, `SetJustifyV("MIDDLE")`,
  numeric `LE_PARTY_CATEGORY_HOME`, guild roster rank filter that doesn't rely on sort order,
  secret-value guards on raid roster names (Midnight).
- Libraries: LibStub, CallbackHandler-1.0, AceComm-3.0 (ChatThrottleLib v32), AceSerializer-3.0
  from Ace3 (Dec 2026); LibDataBroker-1.1; LibDBIcon-1.0 r55. LibItemUpgradeInfo dropped.
- Original bugs fixed on the way: AR 60/AR 90 header right-click sort, member details for alts,
  a few accidental globals.

## Update 2 (r97-retail.2)
- `/gra testadmin`: admin rights for this character without a `#GRA:` line in the guild info
  (saved per character in `GRA_Variables.testAdmin`). Test admins may import group members who are
  not in the guild. Turning it off needs a `/reload` to hide admin buttons.
- Config > Date Columns: a day is saved as soon as it is ticked; the arrow "apply" button is gone.
- Tooltips: Minimal Mode, one for the whole Date Columns area, one for the whole Attendance Rate
  Columns area (explains each column, including Sit Out).
- **Season** rate column (sheet, sortable; CSV "AR Season"). The game only exposes the current
  Mythic+ season ID (`C_MythicPlus.GetCurrentSeason`), so start dates live in
  `raidInfo.seasons[id] = "YYYYMMDD"` and are sent with the roster. A newly seen season starts on the
  newest built-in date (EU/US Midnight S1 + S2) that is in the past and after every recorded start,
  otherwise on the day it is first seen. Admins edit dates in Config > Misc > Seasons (DD.MM.YYYY).
- Help: "About" is now a **Credits** page (first in the list) saying GRA is outdated and no longer
  maintained, with credits, libraries and the license; no "get help/updates" links.

## Update 3 (r97-retail.3)
- Appearance: the original's unfinished, always-empty "Frame Size" dropdown is hidden; Frame Scale moved up.
- r97-retail.4: "Archived Logs (BETA)" button label shortened to "Archived Logs" (was cut off).
- r97-retail.5: Evoker added to the class order and roster editor roles (the editor stayed empty with an Evoker in the roster); class sorts tolerate unknown classes.
- r97-retail.6: role icons (sheet, roster editor, member counts) use Blizzard atlases `roleicon-tiny-*` instead of the 16px BLPs, which looked broken in the roster editor. Alt rows on the sheet are indented with a grey marker line and a dimmer role icon.
- r97-retail.7: popup edit box accept button used a "√" glyph the font lacks (showed as a green box); now the `common-icon-checkmark` atlas.
- r97-retail.8: `/gra testlogs` (admin) fills the configured raid days of the weeks the sheet shows with fake logs (`testData = true`; mixed present/late/early/bench/on leave/absent with notes, alts sometimes attend instead of mains) and moves the sheet start date back; `/gra testlogs clear` removes only those logs.
- r97-retail.9: **CSV attendance import** (Config > Roster > Import CSV, admin). Paste rows
  `Date, Name, Status, Note, Join, Leave, Docked, Bench` (header optional, any order, English/German header names;
  comma, semicolon or tab). Status: present/late/absent/leave/bench (+ German words). Dates `18.12.2026`,
  `2026-12-04`, `12/18/26` (slash = month/day like GRA's export). Names match roster full or short names.
  "Check" previews (rows, new/existing days, unknown names, errors); "Import" writes. New days get every roster
  member as absent first; existing days only change the listed members. Docked minutes without a join time
  become a later join, so the minute-based rate drops.
- r97-retail.10: received roster and raid log data (ask, progress and data messages) is ignored unless the sender is named in the guild info `#GRA:` line (`GRA:IsTrustedSender`, short-name match, case-insensitive). Test admin mode does not make you trusted for others. Members on other GRA builds do not have this check.
- r97-retail.11: `#GRA:` entries may carry a realm (`Kara-Blackhand` = only that realm, `Kara` = any realm; realm compared without spaces/dashes/apostrophes/case). Used for both admin detection and trusted senders; spaces after commas are fine now.
- r97-retail.12: Help list highlights the selected page (white text with a yellow ">").
- r97-retail.13: CSV import rejects non-numeric docked minutes (was silently ignored) and keeps quoted notes with line breaks as one row.
- r97-retail.14: fixes from the 2026-12 code review (REVIEW.md, fixes A–G). Local event dispatch instead of addon
  whispers to yourself; members present at tracking start count from the raid start, plus a "late grace" setting;
  cross-realm leave detection and normalised realm names; add-only import, safe rename, guild check with "mark as
  left"; selectable data sharing (protocol version, per-part accept, queued during chat lockdown); queued popups;
  CSV import merges and blocks on errors, export guards against formulas; region from GetCurrentRegion; no writes
  to Blizzard calendar tables; secret MOTD guard; frame pools and no per-frame layout measuring; Invite button removed.
- r97-retail.15: released under the MIT License with the original author's explicit permission. Credits,
  TOC metadata and the Help > Credits page updated; website and issue links point to this repository.
- 1.0.0: new version numbering, replacing the `r97-retail.N` scheme (1.0.0 is r97-retail.15 renumbered).
  Releases are built by the GitHub Actions packager workflow from pushed tags.
- 1.0.1: first release uploaded to CurseForge (project 1888890) by the packager workflow.
- Next: libraries are packager externals instead of copies in git; LibCompress (unmaintained, no
  public repository) replaced by LibDeflate, share protocol 2 (members on 1.0.1 or older get an
  update notice and must update); the TOC version comes from the tag (`@project-version@`);
  `/gra testlogs` and `/gra testadmin` are stripped from builds (`--@debug@`); only files the
  addon needs are packaged; `tools/test-install.sh` builds and installs a test copy.
- Unreleased: the sheet **scrolls sideways** instead of having a start date. It shows as many date columns as fit the
  window (same count as before) and scrolls from the lockout week of the oldest raid log to the end of the current
  week; it opens with the current week as the last one. Shift + mouse wheel on the rows, the mouse wheel on the
  header, or the bar under the sheet move it one column per step. A month band above the dates (current month in
  gold) and a gold line where a month starts show where you are; today's date is green. The date box jumps to a
  date, and **This week** (or right-click on the date box) goes back. Days with a raid log that are not raid days
  now get a column too. The season start no longer decides the first column. Costs about one row of height.
- Unreleased: all text uses one of the **game's own fonts**, picked from a dropdown on the Appearance page: the UI or
  chat font object (they follow UI addons such as Details or EllesmereUI, which replace the game's font objects;
  in game 2026-12-20 Details had set Expressway on GameFontNormal and Fancy16Font), or the game's font files
  Friz Quadrata, Arial Narrow, Morpheus, Skurri (Cyrillic files on ruRU, none on zhCN/zhTW/koKR), with a font
  size dropdown (-2 to +3). Changes apply at once. The bundled Calibri and SWF!T pixel fonts and the
  "Use Game Font" option are gone (download about 0.9 MB smaller).
- Unreleased: the main window is **resizable**: drag the grip in its bottom-right corner, right-click it to reset
  (`/gra resetscale` resets size too). The height is shared by all views (side panels follow it). On the attendance
  sheet the width sets the number of date columns (at least 4) and the window snaps to fit them when you let go;
  Raid Logs and Archived Logs keep their own width; the calendar and minimal mode keep a fixed width. Sizes are in
  unscaled units, so Frame Scale still scales the whole window. The date columns follow the width while dragging. A scale
  change that makes the window bigger than the screen resets its size and centres it.
- Unreleased: **sheet cells are lighter**. With a wide window (about 45 date columns x 32 members) the game
  stopped drawing the sheet's rows: they existed, were shown and placed right, but nothing was drawn (in game
  2026-12-20; hiding the cells after the 20th brought the grid back). Each date cell was a button with a 9-piece
  backdrop and a font string; now it is one colour texture, marks are made when first needed, and the grid lines
  are one texture per column (`UpdateColumnLines`) and per alt line. Rows are anchored to the left edge.
- Unreleased: two **styles**, chosen on the Appearance page (needs a reload): Modern (the flat look) and
  Blizzard (the game's metal frame border with rock background, red buttons, minimal checkboxes, dropdown buttons,
  close button and tooltip border; gold instead of green accents). `Widgets/Style.lua`: widgets register as they
  are built and the style is applied at ADDON_LOADED. Lists, rows and sheet cells stay flat in both. The Blizzard style's window background
  is chosen on the Appearance page (rock, stone, wood, bank, dark) with a darkening
  overlay (0-80%); both change at once.
- Unreleased: **Escape** closes the GRA windows. Unused media removed (refresh arrows, role icons, old logos,
  old minimap icon, six help screenshots of removed pages).
- Unreleased: the **Send** window has the Blizzard look, can be dragged (the spot is kept until a reload) and has
  bigger buttons. Its "Raid logs" row lists every raid log (newest first) to tick; the dates selected in Raid Logs
  are ticked, or else the newest 4.

## Testing
Mock-client load test (`harness/` in the project files folder): loads every file in TOC order
against the 12.1.7 API lists (Ketho BlizzardInterfaceResources `live`) and runs tracking, boss,
leave, notes, sheet, logs, config, export, comm and slash-command flows. Not yet tested in game.

## Side by side with RaidAttendance
No clashes: `/gra` vs `/ra`, `GRA_*` vs `RaidAttendanceDB` SavedVariables, different addon-message
prefixes and frame names. Both ask to track when you enter a raid.

# GuildRaidAttendance r97: private retail fix-up

GuildRaidAttendance is by enderneko (KevinSK). The original is **all rights reserved**
(see LICENSE.txt): this copy is modified for private use only. Do not rename it and do not
publish or share it without the author's explicit permission.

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

## Testing
Mock-client load test (`harness/` in the project files folder): loads every file in TOC order
against the 12.1.7 API lists (Ketho BlizzardInterfaceResources `live`) and runs tracking, boss,
leave, notes, sheet, logs, config, export, comm and slash-command flows. Not yet tested in game.

## Side by side with RaidAttendance
No clashes: `/gra` vs `/ra`, `GRA_*` vs `RaidAttendanceDB` SavedVariables, different addon-message
prefixes and frame names. Both ask to track when you enter a raid.

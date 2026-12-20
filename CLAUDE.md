# GuildRaidAttendance (retail)

Retail continuation of enderneko's GuildRaidAttendance: attendance tracking and CSV export,
MIT licensed. Details of every change since the original r97: RETAIL-FIXUP.md.

## Layout and what ships
- The packaged addon is built by the BigWigs packager from `.pkgmeta`. Everything a player
  needs is at the repository root: TOC, `embeds.xml`, Lua, `Frames/`, `Widgets/`, `Locales/`,
  `Media/`, `Libs/`, `LICENSE.txt`, `NOTICE.txt`.
- Dev-only files are on the `ignore` list in `.pkgmeta` and never ship: README.md,
  RETAIL-FIXUP.md, REVIEW.md, TESTING.md, DataStructure.txt, ChangeLog (the original author's
  history up to r91), CLAUDE.md, .todo, `tools/`, unused Media/Help images. Add new dev files
  to that list.
- Libraries are packager externals (`.pkgmeta`), not in git: LibStub, CallbackHandler-1.0,
  AceComm-3.0, AceSerializer-3.0, LibDataBroker-1.1, LibDBIcon-1.0, LibSmoothStatusBar-1.0,
  LibDeflate. Only `Libs/LibGuildNotes.lua` and `Libs/LibPixelPerfect.lua` are committed: they
  were modified for this addon (minor versions 2 and 3). `Libs/Ace3-LICENSE.txt` is kept for
  NOTICE.txt. A plain checkout has no libraries and does not load in game: build it.

## Build and test in game
- `tools/test-install.sh` runs the packager locally (dry run, same output as a release, CRLF)
  and installs it into the retail AddOns folder; the previous install is moved to
  `~/Dokumente/Claude/GuildRaidAttendance-backup-<date>-<version>/`. `--build-only` just builds
  into `.release/GuildRaidAttendance/`. Needs git, curl, zip, svn. Then `/reload` in game.
- A dev build's version is `git describe` (e.g. `1.0.1-3-gabc1234`); an unbuilt checkout reports
  `dev`. Lua syntax check: `luajit -bl file.lua`.

## Version, release, CurseForge
- `## Version: @project-version@` in the TOC is filled by the packager from the tag. Do not
  hardcode a version. A What's New page for a release is the locale key with the tag's name
  in `Locales/enUS.lua` (`["1.0.0"] = [[...]]`); without one the frame stays hidden.
- Release = annotated tag with the version (`1.0.2`, no `v`) pushed to GitHub. The Package
  workflow builds the zip, creates the GitHub release and uploads to CurseForge project 1888890
  (secret `CF_API_KEY`). Pushes to main and pull requests are dry runs that keep the zip as an
  artifact. The changelog is generated from the commits since the previous tag, so write commit
  messages for players.

## Debug code
- `/gra testlogs` and `/gra testadmin` and their helpers in Core.lua and Utils.lua sit between
  `--@debug@` and `--@end-debug@`: the packager comments them out in every build, including
  test builds from `tools/test-install.sh`. To use them in game, run the packager with
  `-d -z -l` and edit the build, or test with an unbuilt checkout plus libraries.

## Comm protocol
- Share payloads are AceSerializer + LibDeflate (`CompressDeflate` + `EncodeForWoWAddonChannel`),
  prefixed `<PROTOCOL>|<id>|`. Bump `PROTOCOL` in Comm.lua whenever the payload format changes;
  receivers on another protocol get an update notice instead of garbage.

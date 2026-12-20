#!/usr/bin/env bash
# Build GuildRaidAttendance exactly like a release (BigWigs packager, dry run) and install the
# result into the World of Warcraft AddOns folder for testing.
#
#   tools/test-install.sh               build, then install (the installed copy is moved to a backup first)
#   tools/test-install.sh --build-only  build into .release/GuildRaidAttendance only
#
# Environment overrides:
#   WOW_ADDONS_DIR   AddOns folder (default: the retail client under ~/Faugus/battlenet)
#   GRA_BACKUP_DIR   where the replaced install goes (default: ~/Dokumente/Claude)
#
# Needs bash, git, curl, zip and svn (the Ace3 externals are SVN). Works from the host and from
# the "claude" distrobox (sudo apt-get install subversion there if svn is missing).
set -euo pipefail

ADDON=GuildRaidAttendance
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
ADDONS_DIR=${WOW_ADDONS_DIR:-"$HOME/Faugus/battlenet/drive_c/Program Files (x86)/World of Warcraft/_retail_/Interface/AddOns"}
BACKUP_DIR=${GRA_BACKUP_DIR:-"$HOME/Dokumente/Claude"}
CACHE="$ROOT/tools/.cache"
RELEASE_SH="$CACHE/release.sh"
BUILD="$ROOT/.release/$ADDON"

die() { echo "error: $*" >&2; exit 1; }

build_only=0
case "${1:-}" in
    --build-only) build_only=1 ;;
    "") ;;
    *) die "unknown argument: $1 (use --build-only or nothing)" ;;
esac

missing=()
for t in git curl zip svn; do command -v "$t" >/dev/null 2>&1 || missing+=("$t"); done
[ ${#missing[@]} -eq 0 ] || die "missing tools: ${missing[*]}"

# release.sh from the BigWigs packager, refreshed when older than a week
mkdir -p "$CACHE"
if [ ! -s "$RELEASE_SH" ] || [ -n "$(find "$RELEASE_SH" -mtime +7 2>/dev/null)" ]; then
    echo "Fetching release.sh from BigWigsMods/packager..."
    curl -fsSL -o "$RELEASE_SH.tmp" https://raw.githubusercontent.com/BigWigsMods/packager/master/release.sh
    mv "$RELEASE_SH.tmp" "$RELEASE_SH"
fi

# -d no upload, -z no zip, -l no @localization@ (not used). Externals are checked out fresh;
# the package dir .release/GuildRaidAttendance is recreated.
echo "Packaging (dry run)..."
(cd "$ROOT" && bash "$RELEASE_SH" -d -z -l)
[ -f "$BUILD/$ADDON.toc" ] || die "no package at $BUILD"
version=$(sed -n 's/^## Version: *//p' "$BUILD/$ADDON.toc" | tr -d '\r')
echo "Built $ADDON $version -> $BUILD"

if [ "$build_only" = 1 ]; then
    exit 0
fi

[ -d "$ADDONS_DIR" ] || die "AddOns folder not found: $ADDONS_DIR (set WOW_ADDONS_DIR)"
target="$ADDONS_DIR/$ADDON"

if [ -e "$target" ]; then
    old_version=$(sed -n 's/^## Version: *//p' "$target/$ADDON.toc" 2>/dev/null | tr -d '\r')
    backup="$BACKUP_DIR/$ADDON-backup-$(date +%Y%m%d-%H%M%S)-${old_version:-unknown}"
    mkdir -p "$BACKUP_DIR"
    mv "$target" "$backup"
    echo "Moved the installed ${old_version:-unknown} to $backup"
fi

cp -R "$BUILD" "$target"
echo "Installed $ADDON $version to $target"
echo "In game: /reload (SavedVariables in WTF are untouched)."

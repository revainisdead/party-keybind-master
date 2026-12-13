#!/usr/bin/env bash
# Copy the addon into the local WoW install (WSL). Run after edits, then /reload in game.
#   WOW_FLAVOR=_retail_ scripts/deploy-local.sh   # override flavor (default _forever_)
set -euo pipefail
WOW_ROOT="${WOW_ROOT:-/mnt/c/Program Files (x86)/World of Warcraft}"
WOW_FLAVOR="${WOW_FLAVOR:-_forever_}"
SRC="$(cd "$(dirname "$0")/.." && pwd)/PartyTargetMaster"
DEST="$WOW_ROOT/$WOW_FLAVOR/Interface/AddOns/PartyTargetMaster"
[ -d "$WOW_ROOT/$WOW_FLAVOR" ] || { echo "No WoW flavor dir: $WOW_ROOT/$WOW_FLAVOR" >&2; exit 1; }
mkdir -p "$DEST"
rsync -a --delete --exclude='*:Zone.Identifier' "$SRC/" "$DEST/"
# Stamp the build so the settings window shows exactly which build is loaded
cd "$SRC/.."
BUILD="dev $(git rev-parse --short HEAD 2>/dev/null || echo nogit)$(git diff --quiet 2>/dev/null || echo +)  $(date '+%m-%d %H:%M')"
# Lua is re-read on /reload (the TOC may only be read at game start), so stamp the Lua file
find "$DEST" -name "*.lua" -exec sed -i "s/@dev-build@/$BUILD/" {} +
echo "Deployed $BUILD to $DEST — /reload in game."

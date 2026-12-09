#!/usr/bin/env bash
# Copy the addon into the local WoW install (WSL). Run after edits, then /reload in game.
#   WOW_FLAVOR=_retail_ scripts/deploy-local.sh   # override flavor (default _forever_)
set -euo pipefail
WOW_ROOT="${WOW_ROOT:-/mnt/c/Program Files (x86)/World of Warcraft}"
WOW_FLAVOR="${WOW_FLAVOR:-_forever_}"
SRC="$(cd "$(dirname "$0")/.." && pwd)/PartyKeybindMaster"
DEST="$WOW_ROOT/$WOW_FLAVOR/Interface/AddOns/PartyKeybindMaster"
[ -d "$WOW_ROOT/$WOW_FLAVOR" ] || { echo "No WoW flavor dir: $WOW_ROOT/$WOW_FLAVOR" >&2; exit 1; }
mkdir -p "$DEST"
rsync -a --delete --exclude='*:Zone.Identifier' "$SRC/" "$DEST/"
echo "Deployed to $DEST — /reload in game."

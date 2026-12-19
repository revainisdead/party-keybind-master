#!/usr/bin/env bash
# Copy the addon into the local WoW install (WSL). Run after edits, then /reload in game.
#   make deploy-forever / make deploy-retail run this (WOW_FLAVOR picks the install, default _forever_)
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
# Another client: if the TOC doesn't list its interface number yet (a new patch, or a client still being tried),
# add it to the DEPLOYED TOC only, so the game loads it instead of calling it "Incompatible". The repo's TOC lists
# a client only once it's official (docs/plans/multi-client.md).
# The number comes from the client's version in .build.info (12.1.7 -> 120107), or set WOW_INTERFACE yourself.
if [ "$WOW_FLAVOR" != "_forever_" ]; then
  if [ -z "${WOW_INTERFACE:-}" ] && [ "$WOW_FLAVOR" = "_retail_" ]; then
    VER=$(awk -F'|' 'NR>1 && $15=="wow" {print $13}' "$WOW_ROOT/.build.info" 2>/dev/null | head -1)
    [ -n "$VER" ] && WOW_INTERFACE=$(echo "$VER" | awk -F. '{printf "%d%02d%02d", $1, $2, $3}')
  fi
  if [ -n "${WOW_INTERFACE:-}" ] && grep -q "^## Interface:.*\b$WOW_INTERFACE\b" "$DEST/PartyTargetMaster.toc"; then
    echo "TOC already lists $WOW_INTERFACE"
  elif [ -n "${WOW_INTERFACE:-}" ]; then
    sed -i "s/^## Interface: \(.*\)$/## Interface: \1, $WOW_INTERFACE/" "$DEST/PartyTargetMaster.toc"
    echo "TOC (deployed copy only): $(grep '^## Interface:' "$DEST/PartyTargetMaster.toc")"
  else
    echo "Note: no interface number for $WOW_FLAVOR (set WOW_INTERFACE=...); the game may call it Incompatible." >&2
  fi
fi
echo "Deployed $BUILD to $DEST — /reload in game."

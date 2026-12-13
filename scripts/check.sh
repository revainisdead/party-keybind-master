#!/usr/bin/env bash
# Syntax-check + lint the addon inside Docker (Lua 5.1 + luacheck). Same result on any machine.
#   scripts/check.sh            # check everything
#   scripts/check.sh --rebuild  # force-rebuild the image
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IMAGE=pkm-lua:dev
if [[ "${1:-}" == "--rebuild" ]] || ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  docker build -q -t "$IMAGE" "$ROOT/docker" >/dev/null
fi
docker run --rm -v "$ROOT:/src:ro" -w /src "$IMAGE" sh -c '
  set -e
  for f in $(find PartyKeybindMaster -name "*.lua" | sort); do luac5.1 -p "$f" && echo "syntax ok  $f"; done
  luacheck --no-color -q PartyKeybindMaster
'

#!/usr/bin/env bash
# Unit tests (plain code, no game): tests/test_*.lua in Lua 5.1, inside the same Docker image as the lint.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IMAGE=ptm-lua:dev
docker image inspect "$IMAGE" >/dev/null 2>&1 || docker build -q -t "$IMAGE" "$ROOT/docker" >/dev/null
docker run --rm -v "$ROOT:/src:ro" -w /src "$IMAGE" lua5.1 tests/run.lua

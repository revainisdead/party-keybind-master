# Developing Party Target Master

For players: the [README](../README.md). An addon for **WoW Forever** (`_forever_` client, Interface 16001), also released for **Retail** (Interface
120107; `make dev-retail`). Other WoW versions don't load it yet.

| | |
|---|---|
| Addon folder | `PartyTargetMaster/` (this is what ships) |
| Game flavor  | `_forever_` client, `## Interface: 16001` |
| Saved vars   | `PTM_DB` |
| Slash cmd    | `/ptm` |

## Dev loop
First time on a machine: `make docker-check` (Docker, Compose, make, rsync, WoW folder).

```bash
make dev      # lint + unit tests in Docker, then copy the addon into WoW AddOns (_forever_)
              # then /reload in game
make test     # unit tests only
make deploy   # copy only
make check    # Lua 5.1 syntax + luacheck only
```

Toolchain lives in `docker/Dockerfile`; lint rules and the known WoW API names are in `.luacheckrc`.
Retail (testing): `make dev-retail`. Another install folder: `WOW_ROOT=... make dev`.

## Tests
`make test` runs everything in `tests/` (plain Lua 5.1, no game needed).

- **Main features:** [FEATURES.md](FEATURES.md) lists what the addon promises; `tests/test_features.lua` checks each line,
  with the whole addon running in a pretend game (`tests/world.lua`).
- **Details:** `tests/test_<app>.lua`, plain logic per app (settings, colors, layout math, aura lists).
- **Docs:** `tests/test_docs.lua` checks that the README and the CurseForge description say the same.

A release (push a tag) runs the same lint and tests first, and stops if one fails.

## The README and the CurseForge page
The README is `docs/curseforge-description.md` plus a short GitHub-only end (install, this page). Change the text in
both; the CurseForge page itself is pasted by hand (Markdown).

## Plans
- [docs/plans/addon.md](plans/addon.md) — finishing the addon to a 1.0
- [docs/plans/cc-alerts.md](plans/cc-alerts.md) — crowd-control alerts (idea; the crowd-control strip is built)
- [docs/plans/curseforge.md](plans/curseforge.md) — automated CurseForge releases (live: push a tag to release)
- [docs/instructions/curseforge-release.md](instructions/curseforge-release.md) — how to publish: account, project, API key, releasing
- [docs/plans/hot-forecast.md](plans/hot-forecast.md) — HoT forecast: striped "healing still to come" on the health bar
- [docs/plans/raid-frames.md](plans/raid-frames.md) — built-in raid frames (RAID mode), Grid2 optional
- [docs/plans/multi-client.md](plans/multi-client.md) — running on Retail, Classic, SoD, ... (detection done; test passes next)

`## Version: @project-version@` in the TOC is replaced by the release packager from the git tag.

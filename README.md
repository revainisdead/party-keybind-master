# Party Target Master

**Use a keybind to target your raid's individual party groups, then target that group's members your way: keybinds, clicks, or mouseover.**

Party Target Master turns any raid back into the 5-player party you already know how to heal, with raid frames that show health, incoming heals, HoTs, dispels and range at a glance.

![Raid frames with TEST RAID on: four groups, the pointer under the selected one, your target in a gold box](art/screenshots/raid-frames-test.png)

A World of Warcraft addon for **WoW Forever** (`_forever_` client, Interface 16001). Built and tested on
Forever only; other WoW versions don't load it yet.

## Install

Get it on [CurseForge](https://www.curseforge.com/wow/addons/partytargetmaster), or search for **PartyTargetMaster** in
the CurseForge app (World of Warcraft, Forever).

![Party Target Master 1.0.0 in the CurseForge app](art/screenshots/curseforge-1.0.0.png)

*December 15, 2026: version 1.0.0, the first full release.*

## How it works

- **Group keys** step through raid groups 1-8 (forward and back). The group you're on shows in a small
  box, or in the addon's own raid frames, or as a marker on Grid2. If you targeted party 2 with the
  target macros, switching groups targets party 2 of the new group (a smaller group: its last member).
- **Target macros** `/click PTM1` .. `/click PTM5` always target members 1-5 of the group you're on, so
  party-style binds work in any raid. Members count in the raid's own order, top to bottom as the frames show them.
  `/click PTM6` .. `PTM10` target their pets (turn on Pets in `/ptm` first; it's off by default).
- Or skip the keys: the rows are real unit buttons, so clicking, `@mouseover` macros and Clique work on them.
- **The group follows your target:** click someone in another group in the addon's raid frames (in combat too) and
  that group becomes the one you're on. Target them another way (a macro, focus) and it follows too, at
  the latest when the fight ends.
- The group keys have an on/off light in `/ptm` (off: your own binds on those keys work again).

Ideas for binds: your 1-5 keys for members 1-5, or Alt-1 to Alt-5 (or F1-F5) if 1-5 are taken.

## For healers

Health, heal forecast (heals being cast, then your HoTs), HoT icons (big defensives and tank cooldowns first,
gold-framed), a dispel box for the kinds you can cure, crowd control, threat, healer mana, a low-health glow, and
out-of-range or offline rows (gray and faded). Pick a preset
(Clean / Tank / Healer / Full) or the exact parts you want.

## Settings

`/ptm` opens the settings window. TEST RAID loads sample groups so every change shows right away, even solo.
The Arrow Designer picks how the target marker and the heal forecast look.

---

## Development

| | |
|---|---|
| Addon folder | `PartyTargetMaster/` (this is what ships) |
| Game flavor  | `_forever_` client, `## Interface: 16001` |
| Saved vars   | `PTM_DB` |
| Slash cmd    | `/ptm` |

### Dev loop
First time on a machine: `make docker-check` (Docker, Compose, make, rsync, WoW folder).

```bash
make dev      # lint + unit tests in Docker, then copy the addon into WoW AddOns (_forever_)
              # then /reload in game
make test     # unit tests only
make deploy   # copy only
make check    # Lua 5.1 syntax + luacheck only
```
Toolchain lives in `docker/Dockerfile`; lint rules and the known WoW API names are in `.luacheckrc`.
Override with `make dev WOW_FLAVOR=_retail_` (or `WOW_ROOT=...`) if needed.

### Plans
- [docs/PLAN-addon.md](docs/PLAN-addon.md) — finishing the addon to a 1.0
- [docs/PLAN-cc-alerts.md](docs/PLAN-cc-alerts.md) — crowd-control alerts (idea; the crowd-control strip is built)
- [docs/PLAN-curseforge.md](docs/PLAN-curseforge.md) — automated CurseForge releases (live: push a tag to release)
- [docs/instructions/curseforge-release.md](docs/instructions/curseforge-release.md) — how to publish: account, project, API key, releasing
- [docs/PLAN-hot-forecast.md](docs/PLAN-hot-forecast.md) — HoT forecast: striped "healing still to come" on the health bar
- [docs/PLAN-raid-frames.md](docs/PLAN-raid-frames.md) — built-in raid frames (RAID mode), Grid2 optional
- [docs/PLAN-multi-client.md](docs/PLAN-multi-client.md) — running on Retail, Classic, SoD, ... (detection done; test passes next)

`## Version: @project-version@` in the TOC is replaced by the release packager from the git tag.

## License

MIT, see [LICENSE](LICENSE).

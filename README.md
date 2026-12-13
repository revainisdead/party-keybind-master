## PARTY KEYBIND MASTER (PKM)

# Goal: Keybind party groups in raid.

**A World of Warcraft: Forever addon** (`_forever_` client, Interface 16001). Built and tested
for Forever only; other WoW versions are not supported.


> "Target group, then target party member."


#### Settings
- Cycle groups, forward and back keybind.
OR
- Keybind specific groups to your liking


Description Helper:
    "It is recommended to consider binding 1, 2, 3, 4, 5 keys"
    "to target party member 1 - 5. The idea of this addon is you can
    "use your left hand to target a party group, then use 1-5 or a
    "custom keybind to target party members."

    Keybinds to suggest:
    - 1: 
        /target party1  (pre-addon macro - only 1 group)
        /click PKM1     (macro that lets addon do its job)

    In game: /pkm -> "TARGET GROUP MEMBERS 1-5" -> CREATE TARGET MACROS,
    then drag tiles 1-5 onto your action bar and bind your 1-5 keys to them.


Tech Reminder:
- use "/mnt/c" for C drive on Windows Ubuntu WSL.


---

## Project

| | |
|---|---|
| Addon folder | `PartyKeybindMaster/` (this is what ships) |
| Game flavor  | `_forever_` client, `## Interface: 16001` |
| Saved vars   | `PKM_DB` |
| Slash cmd    | `/pkm` |

### Dev loop
First time on a machine: `make docker-check` (Docker, Compose, make, rsync, WoW folder).

```bash
make dev      # lint in Docker, then copy the addon into WoW AddOns (_forever_)
              # then /reload in game
make deploy   # copy only
make check    # Lua 5.1 syntax + luacheck only
```
Toolchain lives in `docker/Dockerfile`; lint rules and the known WoW API names are in `.luacheckrc`.
Override with `make dev WOW_FLAVOR=_retail_` (or `WOW_ROOT=...`) if needed.

### Plans
- [docs/PLAN-addon.md](docs/PLAN-addon.md) — finishing the addon to a 1.0
- [docs/PLAN-cc-alerts.md](docs/PLAN-cc-alerts.md) — next feature: crowd-control alerts on the box
- [docs/PLAN-curseforge.md](docs/PLAN-curseforge.md) — automated CurseForge releases (repo side ready)
- [docs/instructions/curseforge-release.md](docs/instructions/curseforge-release.md) — how to publish: account, project, API key, releasing
- [docs/PLAN-post-launch.md](docs/PLAN-post-launch.md) — after launch: donations (CurseForge only), download rewards, free content packs
- [docs/PLAN-hot-forecast.md](docs/PLAN-hot-forecast.md) — HoT forecast: striped "healing still to come" on the health bar
- [docs/PLAN-raid-frames.md](docs/PLAN-raid-frames.md) — built-in raid frames (RAID mode), Grid2 optional
- [docs/PLAN-multi-client.md](docs/PLAN-multi-client.md) — running on Retail, Classic, SoD, ... (detection done; test passes next)

`## Version: @project-version@` in the TOC is replaced by the release packager from the git tag.

## License

MIT, see [LICENSE](LICENSE).

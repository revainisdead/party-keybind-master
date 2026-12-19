# Party Target Master (PTM)

WoW Forever addon: one key cycles raid groups, target macros 1-5 (`/click PTM1`..`PTM5`) target that
group's members; our own party box / raid frames show what a healer needs. Addon folder:
`PartyTargetMaster/`. Settings: `/ptm`. Saved variables: `PTM_DB`.

## Commands

- `make dev`: lint (luacheck, Docker) + unit tests, then deploy into the local WoW (`_forever_`). `/reload` in game.
- `make test`: unit tests only. `make check`: lint only.
- `make dev-retail`: same, into Retail (testing only; adds Retail's interface number to the deployed TOC, never the repo's).
  `make dev-forever` = `make dev`. Prefer make targets over `VAR=... make` commands.
- Run shell pipelines with `set -o pipefail`. Use absolute paths (the working dir moves).
- A new or moved file in the TOC needs a full game restart, not just `/reload`.

## Workflow rules

- Commit and push after each change; commit messages end with the Co-Authored-By line.
- Pre-release: no migrations of saved settings (old keys are just dropped/reset).
- `CHANGELOG.md` gets a line for every user-visible change (under `[Unreleased]`).

## Code doctrine

### 1. Apps: one folder per job

Like Django apps: each folder under `PartyTargetMaster/` owns one responsibility, and code goes in
the app that owns that job. No grand scheme, just clear homes, so the addon can keep growing.

| App | Owns |
|---|---|
| `core/` | settings accessors, **every default (`ns.core.DEFAULTS`: change defaults there only)**, presets, colors, shared state (`ns.S`), saved positions |
| `styles/` | how the target marker and the heal forecast look: registries, style files, glow twins, the Designer window |
| `auras/` | spell lists, buff/debuff reading, dispel kinds, the game's aura containers, HoT amounts |
| `frames/` | what's on screen: secure buttons, rows, box, raid frames, pointer marker, main draw loop |
| `settings/` | the settings window (`/ptm`), and the Lab window (experimental settings, open to everyone in releases too; `docs/plans/redesign.md`) |
| `debug/` | the Debug menu, probes and the `/ptm` slash command (incl. `reset`) |
| `Events.lua` (root) | startup wiring: saved-variable defaults, events, minimap button, hiding the game's frames |

- **New code goes in the app that owns the job.** A new job gets a new folder, not a bigger file.
- Each file starts with `-- Party Target Master: <app> app / <what this file does>`.
- The TOC lists files by app; load order matters (an app may use only what loaded before it at
  load time; at run time everything is there).

### 2. Namespaces: each app's API on its own table

All files share the addon table `ns`. To keep it from becoming one big bag of names:

- **An app exposes its public API on its own table**: `ns.<app>` (lowercase), created by the app's
  first file. Example (done): the styles app, `ns.styles.Register / .list / .Current() / .Side() / .window`.
- Other apps call **only** that public table, never another app's locals or internals.
- The older flat names (`ns.HotsMode`, `ns.rows`, ...) are legacy. When you touch one, move it to its
  app's table (and update callers and tests) if it's cheap; don't add new flat names.
- Plain data or logic that has no game calls should be a function on the app table, so it can be
  unit tested.

### 3. Tests: they pin behavior so refactors can't change the addon

- `tests/` runs plain-code unit tests in Lua 5.1 (Docker). `tests/harness.lua` loads **every TOC
  file in order** with the game's API mocked, so a broken TOC path or load order fails too.
- Tests check our logic only (settings meaning, presets, colors, lists, parsing, layout math, who
  gets targeted), never how the game's UI looks.
- **`docs/FEATURES.md` lists the main features, each with an id and a test in `tests/test_features.lua`** (the whole
  addon runs in a pretend game, `tests/world.lua`). A new main feature gets a line there and a test. These stay as they are
  while features are added: one turning red means behavior changed, so fix the code, or ask before changing the promise.
- Before a refactor: make sure what you move is covered, then refactor until `make test` is green
  again with the **same assertions** (only names/paths in tests may change with an API move).
- New plain logic gets a test in the matching `tests/test_<app>.lua`.

### 4. Game rules that shape the code

- Health, auras and more can be **secret values**: never compare or do math on them; hand them
  to the game (status bars, aura containers, curves). Wrap risky reads in `pcall` / `Check`.
- Aura containers follow a unit only while `UnitIsVisible` (else they show everyone's auras).
- Secure frames (targeting, group headers) change only out of combat.
- Addon code stays readable (Blizzard policy): no obfuscation.

## UI doctrine

Full rules: `docs/DESIGN.md`. The ones that matter most:

1. **Keep the UI the same. Disable, don't remove.** Elements never appear or disappear based on
   a condition: when something doesn't apply, it stays in place, **grayed out and unclickable**,
   showing its off state (e.g. DISPELS YOU CARE ABOUT shows NONE, grayed, while the Dispel dot is off).
   Presets never add or remove UI.
   - Whole sections too: one that does nothing in the WHAT YOU SEE mode (e.g. most in GRID2) grays out in place
     (`ns.settings.WhyOff`), as does the color key. The settings window never changes size or moves by itself.
2. **Few modes, every choice visible at once.** Picture tiles, each change shows on screen immediately.
   No "every setting in the universe".
3. **Presets drive switches, visibly**; flip one yourself and the preset header says "custom".
   PRESETS hold on/off switches only; multi-choice settings live in OPTIONS.
4. Sections are grouped like with like (folding is off, kept behind `FOLDABLE`), each with its own color. The two columns end
   level (the DESIGNER section fills the slack).

## Public text rules

- Free addon, MIT. Donations: PayPal, on the CurseForge page only, **never in game**.
- Content / look packs, paid packs and pack licensing are internal plans only (`docs/plans/*.md`,
  `docs/ideas/`): never in the README, CurseForge text, changelog or in game. In game: "Arrow Designer", "styles".
- Don't name other addons used for comparison in docs or public text.
- `docs/` file names use hyphens (except `DESIGN.md`, `FEATURES.md`). Plans (internal, never in the release
  zip: `.pkgmeta` leaves out `docs/`) live in `docs/plans/`, named for what they plan, without a "PLAN" prefix.
- **Top Features List**: the bullet list under "Top features" at the top of `docs/curseforge-description.md` (and the
  README). New headline features go at its end.
- The README is `docs/curseforge-description.md` plus a GitHub-only end: change both (`tests/test_docs.lua` checks).
  Developer docs go in `docs/github-dev.md`.

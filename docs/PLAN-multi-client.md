# Plan: Run on every WoW client

**Status: step 1 done (detection + badge). Retail: in the TOC (120107) after a solo check; badge stays amber until a group / raid pass.**

## Goal

The same addon works on whatever WoW someone plays: Retail, WoW Forever, Classic Era,
Season of Discovery, Hardcore, Anniversary, and the progression Classics (TBC, Wrath, Cata, Mists).
The addon always shows which client it thinks it's on, and whether that client has been tested.

## Why it's mostly about *capabilities*, not names

The code shouldn't branch on "is this Retail?" Instead, it branches on what the client can do.
The client name is shown to the user and used in bug reports; the behaviour comes from the
capability checks that already exist:

| Capability | Check | Forever | Retail (Midnight) | Classic family |
|---|---|---|---|---|
| Secret values (aura/health hidden in combat) | `issecretvalue` | yes | yes | no |
| Blizzard aura containers | `CreateFrame("AuraContainer", ...)` at login | yes | yes | no |
| Manual aura scan in combat | `C_UnitAuras.GetAuraDataByIndex` / `UnitBuff` | blocked | blocked | works |
| Spell names | `C_Spell.GetSpellName` or `GetSpellInfo` | both | `C_Spell` | varies |

So the logic is: **containers if available, otherwise the manual scan.** That's already the
fallback path, and on Classic-family clients the manual scan isn't blocked, so it works in combat too.

## Detection (done)

`DetectGame()` in `Core.lua`, decided once at load:

1. `select(4, GetBuildInfo())` between 16000 and 19999 → **Forever** (same test Grid2 uses).
2. `WOW_PROJECT_ID == WOW_PROJECT_MAINLINE` → **Retail**.
3. `WOW_PROJECT_ID == WOW_PROJECT_CLASSIC` → read `C_Seasons.GetActiveSeason()`:
   SeasonOfDiscovery → **SoD**, Hardcore → **Hardcore**, Fresh / FreshHardcore → **Anniversary**,
   anything else → **Classic**.
4. TBC / Wrath / Cata / Mists Classic project IDs → **TBC**, **Wrath**, **Cata**, **Mists**.
5. Otherwise, **Unknown (build N)**.

Every `WOW_PROJECT_*` constant and `Enum.SeasonID` value is nil-guarded, since not all clients define them all.

**Shown:**
- A badge in the top-left corner of the `/ptm` window: green = tested on this client,
  amber = untested ("may have bugs, please report").
- Also on the `/ptm probe` first line, so pasted bug reports always say which client.

## Steps

1. ✅ Detect the client and show the badge (green = tested, amber = untested).
2. **Retail test pass** (`make dev-retail`, which adds Retail's interface number to the deployed copy's TOC only):
   box, group cycling, PTM1-5, macros, containers, the HoT list (retail spell IDs are already in `HOT_IDS`).
3. **Classic Era / SoD / Anniversary test pass** (`WOW_FLAVOR=_classic_era_`, or `_anniversary_`):
   confirm the manual scan path works in combat, `UnitBuff` fallback, `GetSpellInfo` names,
   and the settings window (template names differ on old clients).
4. **TOC per client.** When a client passes its test, add its interface number, either as one
   line, e.g. `## Interface: 16001, 120001, 11507`, or with per-client TOC files
   (`PartyTargetMaster_Mainline.toc`, `_Vanilla.toc`, ...). Don't add a client before it's been tested.
5. Mark the client as tested in `TESTED` (in the Lua) so its badge turns green.
6. **CurseForge**: the packager reads every TOC and tags the upload for those game versions
   (see `PLAN-curseforge.md`). Update its "Scope" section from "Forever only".
7. Spell lists: `HOT_IDS` and `PRIORITY_IDS` need **every rank's ID** for containers.
   Classic-family clients use the manual scan, which matches by **name**, so ranks don't matter there.

## Rules

- Branch on capability (`USE_CONTAINERS`, `issecretvalue`, API exists), never on the client name,
  except for spell data that really differs per client.
- Never claim support in the TOC or on CurseForge for a client that hasn't had a test pass.

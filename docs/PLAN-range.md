# Plan: Out-of-range rows

**Status: planned (Dec 14 2026).** Nothing built yet.

## Goal

A member you can't reach shows at a glance: their **whole row goes gray and faded**, so it's clear you
can't heal them right now. "In range" means **40 yards**: healing spells, most helpful spells and the
hunter's range on an ally all sit at about 40 yards.

## How the game tells us

| Check | Range | Notes |
|---|---|---|
| `UnitInRange(unit)` | ~40 yd | Made for exactly this: the default raid frames use it. Group members only (party/raid units). Returns `inRange, checkedRange`; `checkedRange` false = the game couldn't check (not in the group, or it's you). |
| `UnitIsVisible(unit)` | ~100 yd | Not visible = certainly out of range. We already use it for the aura containers. |
| `IsSpellInRange(spell, unit)` | the spell's own range | Fallback per class (e.g. Healing Touch, Flash Heal, Holy Light, Healing Wave). |
| `CheckInteractDistance` | 28 yd max | Too short, and limited in combat on newer clients. Not used. |

**Plan:** `UnitInRange` first. If it can't check (`checkedRange` false), fall back to your class's main heal with
`IsSpellInRange`. If that fails too: visible = in range, not visible = out. Yourself: always in range.
Pets: `UnitInRange` may not cover `raidpetN`, so pets use the fallback.

**Hidden values:** like health, the answer can be hidden from addons in combat. Lua must not test a hidden value,
so the row is faded by handing the value to the game (`SetAlphaFromBoolean`, `SetVertexColorFromBoolean`).
Clients without those use a plain `if`. Every read sits in `pcall` / `Check`, as with health.

**When it updates:** there is no "range changed" event on these clients, so we check on the timer we already run
(`ns.Timers`), about 5 times a second. That's 40 cheap calls, no frame rebuilds. Clients that have
`UNIT_IN_RANGE_UPDATE` can use the event as well.

## How it looks

Out of range, the **whole row** (box row, raid cell, pet slot):

- **Bar goes gray:** a gray layer over the health bar, so the class color is gone. Gray means "not now"; the
  normal class color means "healable".
- **Everything fades to about 45%:** name, HoT icons, dispel dot, threat strip, heal forecast. Still readable
  (you can see they're low and debuffed) but clearly set back.
- **Target marker and low-health glow stay full strength.** You still see who you've targeted, and that someone
  out of range is dying (move toward them).
- Dead members: unchanged (already empty bars).

Targeting is **not** blocked: the target macros and clicks still work on out-of-range members. Only the
look changes.

## Settings (following DESIGN.md)

- A **PRESETS switch "Range fade"**, on in Tank / Healer / Full and off in Clean. (On/off belongs in PRESETS.)
- The amount of fading is fixed: one good default, no slider (rule 10).
- **COLOR KEY:** "Gray faded row = out of range (40 yd)". The gray is a slot you can recolor like the others.
- **TEST RAID:** two sample members (one in group 1, one in group 3) and one sample pet are out of range, so it
  shows when you're solo.

## Where the code goes

| App | Change |
|---|---|
| `core/` | `Part("range")` in the presets, `COLOR_SLOTS.range`, TEST data: an "out of range" flag per member |
| `auras/` | nothing |
| `frames/Row.lua` | `row.rangeShade` (gray over the bar) + `Row:UpdateRange(unit)`: alpha on the row's content frame, sparing the marker and glow |
| `frames/Main.lua` | the timer calls `UpdateRange` on visible rows and raid cells |
| `settings/` | the switch, the key line |
| `tests/` | the fallback order (`UnitInRange` → spell → visible) as plain logic with mocks; presets; TEST data |

## Steps

1. Range state per unit (plain function on `ns.frames` or similar), with the fallback order. Unit tests.
2. Row look: gray layer + fade, safe with hidden values. TEST data so it shows solo.
3. Timer hookup for box, raid frames and pets.
4. PRESETS switch, color key line, CHANGELOG, README / CurseForge feature lists.
5. In game: walk away from a party member (and stand behind a pillar) to check 40 yd matches your heals.

## Open questions

- **Look:** gray bar plus fade (proposed), only fade (like the default raid frames), or only gray?
- **Setting:** a PRESETS switch (proposed), or always on with no setting?
- **Pets:** fade them too (proposed)?

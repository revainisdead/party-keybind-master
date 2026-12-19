# Plan: HoT forecast on the health bar

**Status: built.** Heals being cast first, then your HoTs still to tick, each with its own color and Designer style (HoTs striped by default).

## Probe results (WoW Forever, in combat)

- Own casts: `UNIT_SPELLCAST_SUCCEEDED` spell ID, cast GUID and target GUID are **readable**.
- Spell descriptions are **readable and already include healing power**
  (Regrowth r9: base 1003-1119, tooltip showed 1,176-1,300).
- `GetSpellBonusHealing()`: SECRET. Combat log: **no events** delivered to addons.
- Aura data: blocked (tainted). `UnitGetIncomingHeals` / calculator `GetIncomingHeals`: **SECRET**
  (nil when nothing is incoming), so display-only, which is all a status bar needs.

**Route A (in now):** draw `UnitGetIncomingHeals(unit)` straight into the forecast bar. No math,
includes other healers. Open question: does it include HoT ticks, or only casts in progress?
**Route B (if A doesn't include HoTs):** own-HoT tracking from cast events + description numbers.

## Idea

DoT addons draw a pattern on an enemy's health bar showing how much of their health the
running DoTs will still take off ("will my DoTs finish it?"). This is the healer's mirror image:

> On each row, a **striped green section after the current health** = the healing the HoTs
> already on that player will still do. If the stripes reach the end of the bar, **the HoTs alone
> will top them off**, so don't spend a cast there.

```
 [■ Tankbear██████████▒▒▒▒▒▒░░░░░░░]   ▒ = HoT healing still to come
 [■ Stabby ████████████████▒▒▒▒▒▒▒▒]   stripes reach the end = HoTs will fill them
```

## Is it possible? Short answer

**Yes for drawing it, partly for knowing the number:**

| | Classic Era / SoD / Anniversary | WoW Forever / Retail (secret values) |
|---|---|---|
| Draw the stripes after current health | yes | **yes**: a status bar accepts hidden health values; we never do math on them |
| **Your own** HoTs: healing still to come | yes | **probably**: we track our own casts and work out the amount ourselves (see below) |
| **Other healers'** HoTs | yes (aura data readable, or LibHealComm) | **unlikely in combat**: their aura amounts are hidden from addons |
| "Will it top them off" highlight | yes | only visually (the stripes hit the bar end); we can't compare the numbers |

So on Forever, the realistic version is **"your HoTs' remaining healing"**. That's still the
useful question for you as a healer ("do I need to cast more here?").

## How the number is worked out

For each HoT: **healing still to come = healing per tick × ticks left**.

- **Ticks left** comes from the time left ÷ tick interval (usually 3s). On Forever, the aura
  container knows the time left but won't tell us in combat, so we **track our own casts**
  instead: `UNIT_SPELLCAST_SUCCEEDED` for the player (our own spell events should be readable;
  step 0 checks this), with the start time and duration per target and per HoT. A refresh restarts it.
- **Healing per tick**, in order of preference:
  1. The aura's own effect value (`points` in aura data), if readable. Exact, and includes talents and gear.
  2. Otherwise, an estimate: the spell rank's base healing + healing power × coefficient
     (`GetSpellBonusHealing()`), plus talent multipliers. This is how LibHealComm has worked for years.
  3. Out of combat it can be calibrated by reading the real tick from the aura or combat log.
- **Regrowth / Lifebloom** (direct heal plus HoT): only the HoT part counts.
- **Wild Growth** (healing drops over time): use the per-tick schedule.

## Drawing it (secret-safe)

The same technique Blizzard's raid frames use for incoming heals:

1. A second status bar, `row.forecast`, on top of the health bar, using a striped texture
   (Blizzard's `Interface\RaidFrame\Shield-Overlay` hatch, tinted green, about 60% alpha).
2. Its **left edge is anchored to the right edge of the health fill** (`bar:GetStatusBarTexture()`),
   so it starts wherever current health ends, without us reading health.
3. Its range is `0 .. UnitHealthMax(unit)` (passed straight through, even if hidden) and its value
   is our forecast number, so the game turns the number into a width.
4. It's clipped to the health bar (`SetClipsChildren`), so overhealing just fills to the end and stops.

## Setting (DESIGN.md rules)

One sub-toggle in the Detail section, under BIG DEFENSIVES FIRST:

> **HoT FORECAST: ON** (picture: a bar with green stripes after the health)

On by default for Healer/Full, not shown in Clean. Healer = your HoTs; Full = everyone's, where
the client allows it (Classic family). No other knobs.

## Steps

0. **Probe** (extend `/ptm probe`): in combat on Forever, check whether these are readable:
   own `UNIT_SPELLCAST_SUCCEEDED` spell ID and target, `GetSpellBonusHealing()`, aura `points`
   on your own HoT, `UnitGetIncomingHeals`, and `UnitGetDetailedHealPrediction` /
   `CreateUnitHealPredictionCalculator`. The answers decide how much of this plan is possible on Forever.
1. Draw the forecast bar with fake numbers in TEST RAID (try the look and colors first).
2. Your own HoTs: cast tracking, tick math, and the spell table (base healing per rank + coefficient)
   for Rejuvenation, Regrowth, Renew, Wild Growth, Lifebloom and Earth Shield (Earth Shield is
   reactive, so leave it out).
3. Hook it to live rows, plus the setting tile and a color key line ("Green stripes: healing your HoTs
   will still do").
4. Classic-family clients: everyone's HoTs from readable aura data.
5. Compare against real ticks in the combat log out of combat; tune the coefficients.

## Risks / open questions

- If Forever hides **our own** cast events or spell power in combat, step 2 only works out of
  combat, which isn't useful. Step 0 tells us before we build anything.
- Estimates drift with talents, set bonuses and healing-received modifiers. Aura `points` (if
  readable) avoids all of that.
- Other healers' HoTs on Forever: probably not possible in combat. Their **presence** already shows
  as icons; only the amount is missing.
- The "top off" glow (making the row glow when the forecast covers missing health) needs a comparison
  we can't do on hidden values. The stripes reaching the end of the bar already show it.

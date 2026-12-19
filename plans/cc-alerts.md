# Plan: Crowd-control alerts on the box

**Status: idea.** The basic crowd-control strip (spell icon under the name, with a timer) is built; the alerts below are not.

## Goal

At a glance, a healer should see that a groupmate **can't act**: sheeped, feared, stunned,
slept, or mind-controlled. Right now the dispel dot says "there's Magic on them," but not
"they're out of the fight," and it says nothing at all about CC you can't dispel.

## What it looks like (one clear signal, consistent with DESIGN.md)

- **Red-framed CC icon in the dispel-dot spot**, at the left of the row, replacing the dot while CC is up.
  It's the same "framed icon = important" language as the gold priority buffs, but red = bad.
- **The name text turns light red** while CC is up, so the row reads as "out" even at small sizes.
- **If you can dispel it** (Polymorph or Fear are Magic for a priest/paladin), the red frame
  **pulses**. Pulsing means "you can fix this."
- **Mind control** gets its own treatment: the health bar turns dark purple. Mind-controlled
  players are hostile, so you shouldn't heal them, and you may need to CC them back.

## Setting

A sub-toggle in the Detail section, right under **Highlight priority buffs**, in the same style:

> **HIGHLIGHT CROWD CONTROL: ON** (picture: a row with a red-framed icon on the left)

It's on by default and only shown when Detail isn't Clean. No per-category toggles (stun vs fear vs
sleep); that's exactly the "every setting in the universe" trap. If a category turns out to be
noise in practice, fix the list instead of adding a switch.

## The list (our own, matched by spell name like PRIORITY_IDS)

We write this ourselves from spell data (Wowhead Classic, in-game testing). We don't copy
LoseControl-family tables: they're GPL-3 and PvP-tuned.

| Category | Examples (player) | Examples (raid/dungeon bosses) |
|---|---|---|
| Incapacitate | Polymorph, Sap, Gouge, Hibernate, Freezing Trap, Seduction | — |
| Fear | Fear, Psychic Scream, Intimidating Shout, Howl of Terror, Scare Beast | Bellowing Roar (Onyxia), Panic (Magmadar), Nefarian's fear |
| Stun | Hammer of Justice, Cheap Shot, Kidney Shot, Bash, War Stomp, Charge/Intercept Stun | Boss knock/stuns as found |
| Sleep | — | Sleep effects from trash and bosses as found |
| Mind control | Mind Control | Dominate Mind (Lucifron), Vaelastrasz/Razorgore effects, C'Thun, ... |

Start with the player CC (a known, finite list), then add boss abilities as we meet them in
raids. Each entry is one line with a comment, like the priority list.

## How it works

1. `Scan` already walks HARMFUL auras for dispel types; in the same loop, match the aura name
   against `ccNames` (built lazily from IDs, like `priorityNames`). Keep the **first** CC found,
   plus its icon and dispel type.
2. Mind control: also check `UnitIsCharmed(unit)` (or `UnitCanAttack("player", unit)`) as a
   catch-all, so unlisted MC still shows.
3. `Draw`: if CC is present and the setting is on, show the CC icon in place of the dispel dot,
   tint the name, and pulse if `CLASS_DISPELS[myClass][dispelType]`.
4. Pulsing uses an `AnimationGroup` on the frame texture. That's cosmetic only: it touches nothing
   secure, so it's safe in combat.
5. **TestData**: add a 7th field for CC, e.g. `{ "Polymorph", "Magic" }`, and give a couple of fake
   players a sheep or a fear so TEST mode shows it.
6. Color key: a new line, "Red frame: can't act (CC)", plus "pulsing = you can dispel it".

## Steps

1. Toggle + test data + drawing, using fake CC only (all visible in TEST mode).
2. Player CC list (~25 spells) + live scan.
3. MC catch-all via `UnitIsCharmed`.
4. Boss CC entries, added as encountered (Molten Core → Onyxia → BWL → ...).
5. In-game checklist: a sheep on a party member shows the red icon; as a priest it pulses; Fear Ward,
   immune or expired CC clears within 0.2s; there are no errors when the aura data is hidden (`issecretvalue`).

## Open questions

- Should **you** being CC'd also show? (The box is about the group; probably yes, it's free.)
- PvP: battlegrounds would benefit too; the player CC list already covers it.
- Should the CC icon show its remaining time (a cooldown swipe)? It's nice to have; skip it for v1.

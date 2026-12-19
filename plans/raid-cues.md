# Plan: Raid-frame visual cues, our own flavor

**Status: mostly built (Dec 13 2026; the target arrow defaults to the right side).** Goal: the cues you're used to from Blizzard's raid frames,
drawn our way, so testing feels familiar. The design gets refined after in-game testing.

## 1. Target: green arrow instead of the green box

- The 2px green outline around the selected member goes away.
- A small green arrow sits just **left** of the row, pointing right at it.
- Same texture as the gold group pointer (Raid.lua), desaturated and tinted with the color key's
  target color, so it's still changeable in the COLOR KEY.
- Known conflict, sorted out later: in RAID with groups side by side, the arrow overlaps the
  neighbouring group's right edge; the gold POINTER STYLE arrow is also an arrow.

## 2. Inner boxes: dispel and threat

Inside the health bar, a thin colored box, like Blizzard's raid frames:

| Cue | Box | Extra |
|---|---|---|
| Curse | purple | small square in each corner |
| Magic | blue | small square in each corner |
| Disease | brown-orange | small square in each corner |
| Poison | green | small square in each corner |
| Threat: it's on them (100%+ / tanking) | red | none |

- Dispel box: 1px, one pixel in from the bar edge, plus 3x3 squares in the four corners. Uses the
  same dispel kinds you picked in DISPEL and the color key colors. The dispel dot stays.
- Threat box: 1px on the bar edge (outside the dispel box, so both can show at once). Only with
  the Threat strip switch on.
- Live: the game's own aura container draws the dispel box (hidden auras stay hidden; the game
  colors it), same way the dot works now. TEST RAID / fallback: drawn by us.

## 3. Crowd control on = slightly taller rows

- With the Crowd control switch on, rows grow from 20 to 24 px (health bar 16 to 20), so the CC
  strip has room under the name. The icon stays where it is for now (bottom-left under the name);
  moving it (e.g. bottom-right square) is a later design step.
- GRID cells unchanged for now.

## 4. Health number (new setting)

- New switch in PRESETS: **Health: off / % / number**, click to cycle. Off in Clean, Tank, Healer;
  `%` in Full.
- Small, light gray text at the right end of the health bar. Subtle on purpose.
- Health is hidden from addons: the number is handed to the game to print, never read by us
  (`%` from UnitHealthPercent, the number abbreviated like 12.3k). If the client refuses, the
  text simply stays empty; Debug can show why.
- Known overlap: with many HoT icons on a narrow box the number can sit under the last icon.
  To be placed better once we see it.

## Order

1. Write this plan. 2. Arrow. 3. Boxes (drawn, then containers). 4. Taller rows. 5. Health text.
6. Color key + changelog, lint, deploy, commit.

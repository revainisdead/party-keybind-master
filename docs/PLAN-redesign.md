# Plan: Possible redesign (target box, group arrow, threat strip only)

**Status: built (Dec 14 2026).** Tried in the Lab, then moved to **TARGET ARROW** in the main window:
two linked rows (each column is one choice, so the pointer and the box always go to different targets):

| | column 1 (default) | column 2 |
|---|---|---|
| Target party | POINTER | BOX |
| Target member | BOX | POINTER |

Default (Dec 14): column 1, party POINTER + member BOX, Side BOTTOM. Column 2 is saved as `PTM_DB.look = "current"`.

## Why

- The **threat strip** on the left of each row works and is prime real estate: it should be the one
  place for threat. The red box on the bar's edge at 100% threat doubles it up.
- That edge box is the clearest "this row" frame we have, so it should mark **your target**.
- The selected **group** then needs something that isn't a box: an arrow pointing at it.

## The swap

| | Current | Possible redesign |
|---|---|---|
| Threat | left strip only (the red edge box was removed in both looks, Dec 14) | left strip only |
| Your target | Designer marker (arrow) beside the row | **gold box on the row's edge** (where the threat box was) |
| Selected group (RAID) | gold box around the group, or arrow (POINTER STYLE) | **the Designer's pointer under the group, pointing up** (under its pets, if any); "around" styles wrap the group |

The dispel box steps one pixel in while the gold target box holds the edge, as it did for the threat box.

## Built (step 1)

- `ns.Redesign()` (core), the Lab window (`settings/Lab.lua`), Row edge box in gold for the target,
  no red threat box, the Designer marker hidden, the raid frames' up-arrow under the selected group.

- The pointer is the Designer's: style, color (color key "target"), Motion and glow twins follow it to
  whichever target has it. The shape kit moved to the styles app (`ns.styles.NewMarker` / `ns.styles.Shape`)
  with four sides: left / right of a row, below / above a group (turned to point up / down). TARGET ARROW >
  Side shows LEFT / RIGHT or TOP / BOTTOM for whoever has the pointer. The Designer preview always shows it.

## Next, if it stays

1. **Box mode:** the box shows one group, so no group arrow there; the gold target box works the same.
2. **Grid2 pointer:** unchanged for now (it marks Grid2's frames, not ours).
3. **Several rows of groups:** the arrow sits in the gap above the next row; check it doesn't cover it.
4. If it wins: move the switch into the main window (or make the redesign the only look) and drop the
   unused parts (POINTER STYLE for RAID, the target marker sides), then update DESIGN.md and the docs.

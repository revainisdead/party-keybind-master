# Plan: Possible redesign (target box, group arrow, threat strip only)

**Status: trying it out (Dec 14 2026).** Switch in the **Lab** window (button left of Debug in `/ptm`):
LOOK = Current / Possible redesign. Saved as `PTM_DB.look = "redesign"`; Current is the default.

## Why

- The **threat strip** on the left of each row works and is prime real estate: it should be the one
  place for threat. The red box on the bar's edge at 100% threat doubles it up.
- That edge box is the clearest "this row" frame we have, so it should mark **your target**.
- The selected **group** then needs something that isn't a box: an arrow pointing at it.

## The swap

| | Current | Possible redesign |
|---|---|---|
| Threat | left strip + red edge box at 100% | **left strip only** |
| Your target | Designer marker (arrow) beside the row | **gold box on the row's edge** (where the threat box was) |
| Selected group (RAID) | gold box around the group, or arrow (POINTER STYLE) | **no box; gold arrow under the group, pointing up** (under its pets, if any) |

The dispel box steps one pixel in while the gold target box holds the edge, as it did for the threat box.

## Built (step 1)

- `ns.Redesign()` (core), the Lab window (`settings/Lab.lua`), Row edge box in gold for the target,
  no red threat box, the Designer marker hidden, the raid frames' up-arrow under the selected group.

## Next, if it stays

1. **Arrow styles for the group arrow:** draw it with the Designer's marker styles (the shape kit in
   `Row:ShapeTarget`), turned to point up, instead of the fixed gold texture. The Designer's TARGET MARKER
   section then styles the group arrow.
2. **Box mode:** the box shows one group, so no group arrow there; the gold target box works the same.
3. **Grid2 pointer:** unchanged for now (it marks Grid2's frames, not ours).
4. **Several rows of groups:** the arrow sits in the gap above the next row; check it doesn't cover it.
5. If it wins: move the switch into the main window (or make the redesign the only look) and drop the
   unused parts (POINTER STYLE for RAID, the target marker sides), then update DESIGN.md and the docs.

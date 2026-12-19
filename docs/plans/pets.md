# Plan: Pets at the bottom of the group

**Status: phases 1 (box, Dec 13 2026) and 2 (RAID mode, Dec 14 2026) built; RAID mode waits for an in-game check.** Needed for the frames to be feature complete: raid-style
frames show each member's pet (green bar) at the bottom of the group.

## The rule

- Pets sit **under the 5 members**, packed in member order with no gaps: if only the warlock in spot 2
  has a pet, that pet is spot 6. Two pets (spots 2 and 4): spots 6 and 7.
- Green health bars (COLOR KEY slot "pet"); otherwise drawn like members (HoTs, dispel, CC, low health).
- Target macros follow the same order: `/click PTM6` .. `/click PTM10` target the pet in spot 6..10.
- **PRESETS switch "Pets"**: on in FULL only; off in CLEAN, TANK and HEALER (the default), Dec 14 2026.

## Combat (the hard part)

Pets are summoned and die mid-fight, and secure frames can't be shown or moved by addon code in combat.
What the game does allow:
- **Unit watch** (`RegisterUnitWatch`): a pet row shows/hides itself when its unit exists, in combat too.
- **Secure snippets** can re-anchor secure frames in combat. Each pet row's OnShow/OnHide runs a "pack"
  snippet (on the group-cycle button) that stacks the shown pet rows under member 5 and points
  PTM6-10 at them in that order. Cycling groups sets the pet units, then packs.
- The box background (a texture, not secure) follows the lowest shown pet row.

## Phases

1. **Box** (now): 5 pet rows under the member rows, PTM6-10, the Pets switch, sample pets in TEST.
2. **RAID mode**: a `SecureGroupPetHeaderTemplate` per group under its 5 cells; groups in the next row
   move down to make room (layout out of combat; pets packed by the header itself in combat).
3. **Target macros**: optional "create pet macros 6-10" in HOW IT WORKS.

## Pet units

Member unit -> pet unit: `player` -> `pet`, `partyN` -> `partypetN`, `raidN` -> `raidpetN`
(`ns.PetUnit`, unit-tested).

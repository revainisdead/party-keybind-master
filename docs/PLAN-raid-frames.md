# Plan: Built-in raid frames (Grid2 optional)

**Status: v1 built (RAID tile). Grid2 integration stays as it is.**

## Goal

Two ways to use the addon:

1. **With Grid2** (unchanged): our box and/or a marker on Grid2's frames (WHAT YOU SEE → BOX / BOTH / GRID2).
2. **Standalone** (new, WHAT YOU SEE → **RAID**): the addon draws the **whole raid** itself, so it
   works without Grid2. The selected group gets a **gold** box or arrow. Gold, because green already
   means "your target" in this addon.

## What RAID mode shows

- One cell per raid member, groups 1-8, with the **same look as the box rows**: class-colored
  health, threat strip, dispel square, HoT icons with timers or swipe, heal forecast, and a green
  outline on your target. Every Detail / Dispel setting applies to the box and the raid frames alike.
- In a party (not a raid), group 1 shows you and your party. Solo, it shows just you.
- **Selected group:** a gold box around it, or a gold arrow beside it (POINTER STYLE: BOX / ARROW).
- **GROUPS PER ROW** 1-8 (was VERTICAL / HORIZONTAL): groups right to left, group 1 top-right.
- SIZE & PLACE: the size -/+, the width -/+ and MOVE apply to whichever is shown, the box or the raid frames.
- TEST RAID draws the fake raid in the raid frames too.
- **You are member 1 of your own group** (box, PKM1-5 and raid frames), like in a party. Your group's
  header switches to a name list (`sortMethod = NAMELIST`) with you first, out of combat. With Grid2
  on screen the raid's index order is kept, so the keys match Grid2's rows.

## How it works

- **Secure group headers** (`SecureGroupHeaderTemplate`), one per group (`groupFilter = "1".."8"`),
  each spawning `SecureUnitButtonTemplate` cells. This is Blizzard's own way: roster changes
  re-sort the cells even in combat, and clicks, `@mouseover` macros and Clique work on every cell.
- Cells are **pre-created at login** (5 per header), so nothing needs creating mid-fight.
- Each cell is a **`Row` object** (`Row.lua`), the same class the box rows use: `Row.New`, `row:Layout()`, its
  aura containers from `row:Build()`, and drawn by `row:Draw()`. One code path, so a fix to the box fixes the raid frames.
- Header positions, cell sizes and show/hide only change **out of combat** (they're protected).
- TEST mode: the headers can't show fake units, so a non-secure preview grid (built the same way)
  draws `PKM_TestGroups` instead.

## Steps

1. ✅ Refactor: the `Row` class (`New`, `Layout`, `Build` / `Bind`, `Draw`; the box uses it; no visual change).
2. ✅ Headers + cells + RAID tile + RAID LAYOUT section, gold selected-group marker (box/arrow).
3. ✅ TEST preview grid; MOVE for the raid frames; SIZE / WIDTH apply.
4. Hide Blizzard's own raid frames while RAID mode is on (optional toggle; Grid2 does this).
5. Range fade (out of range = 50% alpha), dead / offline / ghost states.
6. Pets? (Probably not: healer-focused.)
7. Sort options (by role / class)? Only if asked for; DESIGN.md says no knobs without need.

## Not doing

Copying Grid2's indicator system. This stays a few modes with visible effects (DESIGN.md).

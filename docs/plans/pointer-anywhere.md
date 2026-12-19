# Plan: Pointer only, on any raid frames (no frames of our own)

**Status: idea / plan only (Dec 13 2026). Nothing built yet.**

## The idea

Some players love their raid frames (Grid2, Blizzard's raid frames, ElvUI, VuhDo...). They should still
get the addon's core trick, **one key steps through groups, 1-5 target that group's members**, without
our party box or raid frames on screen. The addon then only:

1. binds the keys (switch group, target 1-5), which already works without any frames, and
2. **points at the selected group on whatever frames they use** (gold box or arrow), so they always
   see which group 1-5 hits.

## Where we are

- WHAT YOU SEE already has **GRID2** (pointer only) and **BOTH** (box + pointer). The pointer
  (Marker.lua) finds frames only through `Grid2Frame.activatedFrames`, so it works with Grid2 only.
- Target keys PTM1-5 don't care about frames at all: they target the cycle's group members by unit.

## What to build

### 1. A frame finder with adapters

`ns.FindGroupFrames(units)` returns the on-screen frames showing those units. One small adapter per
frame addon, tried in order, first hit wins:

| Frames | How to find them |
|---|---|
| Grid2 | `Grid2Frame.activatedFrames` (what we do now) |
| Blizzard raid frames | `CompactRaidFrameContainer` children / `CompactRaidGroupN`, each frame has `.unit` |
| Blizzard party frames | `CompactPartyFrame` members (`.unit`) or `PartyMemberFrameN` |
| ElvUI, VuhDo, others | generic: secure unit buttons with a `unit` attribute (scanned out of combat, cached) |

Generic scan runs out of combat only (on roster change / settings change), cached frame list reused in combat.

### 2. WHAT YOU SEE: one "POINTER" mode instead of "GRID2"

- Rename the GRID2 tile to **POINTER ONLY** ("your own raid frames + our pointer"). It says which
  frames it found: "Pointing at: Grid2" / "Blizzard raid frames" / "none found".
- BOTH stays (our box plus the pointer on their frames).

### 3. The order problem (important)

Target key 3 must hit the **3rd frame they see** in the group, or the trick breaks. Our box sorts
members; other frames sort their own way (by role, by name, by index).
- Out of combat: read the found frames' screen positions, sort top-to-bottom (or left-to-right),
  and set PTM1-5 to that order (same NAMELIST idea we use for our own raid frames).
- In combat the order can't change (secure), but frames don't reorder in combat either, except
  when someone joins/leaves. Then: re-sort right after combat, show a small "order off" hint until then.

### 4. Pointer look

- Group box / arrow as now (gold). Optional later: also the green **target** arrow next to the
  targeted member's frame on their frames (same finder).
- The green target arrow vs gold pointer arrow conflict gets sorted out first (separate decision).

## Risks / open questions

- Blizzard raid frames with "Keep groups together" off: there's no group block, so we mark the 5
  member frames individually (box around their combined area may cover other players).
- Addons that rebuild frames in combat: the cached list goes stale until combat ends.
- How far to go with the generic scan (performance, false hits like nameplates).
- Which frame addons do WoW Forever players actually use? Start with Grid2 + Blizzard, add others
  on request.

## Order of work (when we do it)

1. Finder with the Grid2 + Blizzard adapters; Marker uses it.
2. Rename GRID2 to POINTER ONLY, show "pointing at: ...".
3. Order matching (PTM1-5 follow the visible order).
4. Generic adapter, then others on request.
